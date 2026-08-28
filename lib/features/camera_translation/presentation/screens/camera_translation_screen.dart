import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../../core/providers/service_providers.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../routing/app_router.dart';
import '../../../../services/ocr/ocr_service.dart';
import '../../../../services/translation/translation_service.dart';
import '../../../translation/presentation/state/language_controller.dart';
import '../../../translation/presentation/state/translation_controller.dart';
import '../../../translation/presentation/widgets/failure_banner.dart';
import '../../../translation/presentation/widgets/language_selector_bar.dart';
import '../../../translation/presentation/widgets/translation_result_card.dart';

/// What the screen is currently doing.
enum _CameraStage { starting, ready, working, result }

/// Point the camera at text, take a photo, read it and translate it.
///
/// V1 deliberately does still-image capture rather than a live AR overlay: a
/// photo that reliably reads a menu beats a shaky overlay that sometimes does.
class CameraTranslationScreen extends ConsumerStatefulWidget {
  const CameraTranslationScreen({super.key});

  @override
  ConsumerState<CameraTranslationScreen> createState() =>
      _CameraTranslationScreenState();
}

class _CameraTranslationScreenState
    extends ConsumerState<CameraTranslationScreen>
    with WidgetsBindingObserver {
  CameraController? _controller;
  _CameraStage _stage = _CameraStage.starting;
  AppFailure? _failure;

  String _detectedText = '';
  TranslationResult? _result;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initialiseCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // The camera holds the hardware open; failing to dispose it blocks other
    // apps and drains the battery.
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final CameraController? controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;

    if (state == AppLifecycleState.inactive) {
      controller.dispose();
      _controller = null;
    } else if (state == AppLifecycleState.resumed &&
        _stage != _CameraStage.result) {
      _initialiseCamera();
    }
  }

  Future<void> _initialiseCamera() async {
    setState(() {
      _stage = _CameraStage.starting;
      _failure = null;
    });

    try {
      final List<CameraDescription> cameras = await availableCameras();
      if (cameras.isEmpty) {
        _setFailure(
          const AppFailure(
            kind: AppFailureKind.cameraUnavailable,
            message: "This device doesn't have a camera to use.",
          ),
        );
        return;
      }

      final CameraDescription camera = cameras.firstWhere(
        (CameraDescription c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final CameraController controller = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await controller.initialize();

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _controller = controller;
        _stage = _CameraStage.ready;
      });
    } on CameraException catch (error) {
      _setFailure(_mapCameraException(error));
    } catch (error) {
      _setFailure(
        ErrorMapper.map(
          error,
          fallback: "The camera couldn't be opened. Please try again.",
        ),
      );
    }
  }

  /// Camera permission denial arrives as a code rather than a message, so it is
  /// translated here into something a person can act on.
  AppFailure _mapCameraException(CameraException error) {
    final String code = error.code.toLowerCase();
    if (code.contains('permission') || code.contains('denied')) {
      return const AppFailure(
        kind: AppFailureKind.permissionDenied,
        message: 'Camera access is needed to translate what you see. '
            'You can turn it on in Settings.',
        actionLabel: 'Open settings',
      );
    }
    return AppFailure(
      kind: AppFailureKind.cameraUnavailable,
      message: "The camera couldn't be opened. Please try again.",
      cause: error,
    );
  }

  void _setFailure(AppFailure failure) {
    if (!mounted) return;
    setState(() {
      _failure = failure;
      _stage = _CameraStage.ready;
    });
  }

  Future<void> _captureAndTranslate() async {
    final CameraController? controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (_stage == _CameraStage.working) return;

    // Everything from the container is resolved before the first await, so
    // leaving the screen mid-capture cancels quietly instead of throwing
    // "Cannot use ref after the widget was disposed".
    final LanguagePair pair = ref.read(languageProvider);
    final OcrService ocrService = ref.read(ocrServiceProvider);
    final TranslationService translator = ref.read(translationServiceProvider);

    setState(() {
      _stage = _CameraStage.working;
      _failure = null;
    });

    try {
      final XFile photo = await controller.takePicture();

      final OcrResult ocr = await ocrService.recognizeText(
        photo.path,
        expectedLanguage: pair.effectiveSource,
      );

      if (ocr.isEmpty) {
        _setFailure(
          const AppFailure(
            kind: AppFailureKind.noTextFound,
            message: "I couldn't find any text in that photo. Try getting "
                'closer, or holding the phone steady in better light.',
          ),
        );
        return;
      }

      // Paragraph breaks make a menu or sign far easier to read back than one
      // long run-on string.
      final String text = ocr.blocks.isEmpty
          ? ocr.fullText
          : ocr.blocks.join('\n\n');

      final TranslationResult result = await translator.translate(
        text: text,
        source: pair.source,
        target: pair.target,
      );

      if (!mounted) return;
      setState(() {
        _detectedText = text;
        _result = result;
        _stage = _CameraStage.result;
      });
    } catch (error) {
      _setFailure(ErrorMapper.map(error));
    }
  }

  void _retake() {
    setState(() {
      _stage = _CameraStage.ready;
      _result = null;
      _detectedText = '';
      _failure = null;
    });
  }

  Future<void> _editInTranslate() async {
    final String text = _detectedText;
    final GoRouter router = GoRouter.of(context);
    await ref.read(translationProvider.notifier).translateText(text);
    if (!mounted) return;
    router.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Camera'),
        actions: <Widget>[
          if (_stage == _CameraStage.result)
            TextButton(onPressed: _retake, child: const Text('Retake')),
        ],
      ),
      body: SafeArea(
        child: _stage == _CameraStage.result
            ? _buildResult()
            : _buildCapture(),
      ),
    );
  }

  Widget _buildCapture() {
    final CameraController? controller = _controller;
    final bool previewReady =
        controller != null && controller.value.isInitialized;

    return Column(
      children: <Widget>[
        const Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            AppSpacing.sm,
            AppSpacing.screenPadding,
            AppSpacing.md,
          ),
          child: LanguageSelectorBar(allowAutoDetect: false),
        ),

        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenPadding,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              child: previewReady
                  ? Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        CameraPreview(controller),
                        if (_stage == _CameraStage.working)
                          ColoredBox(
                            color: Colors.black.withValues(alpha: 0.45),
                            child: const Center(
                              child: CircularProgressIndicator(
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    )
                  : ColoredBox(
                      color: context.palette.surfaceMuted,
                      child: Center(
                        child: _failure != null
                            ? null
                            : const CircularProgressIndicator(),
                      ),
                    ),
            ),
          ),
        ),

        Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: Column(
            children: <Widget>[
              if (_failure != null) ...<Widget>[
                FailureBanner(
                  failure: _failure!,
                  onAction: _failure!.kind == AppFailureKind.cameraUnavailable
                      ? _initialiseCamera
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              Text(
                'Point at a sign, menu or label, then take a photo.',
                style: context.texts.bodySmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.md),
              FilledButton.icon(
                onPressed: previewReady && _stage != _CameraStage.working
                    ? _captureAndTranslate
                    : null,
                icon: const Icon(Icons.camera_alt_rounded),
                label: Text(
                  _stage == _CameraStage.working
                      ? 'Reading…'
                      : 'Capture and translate',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildResult() {
    final TranslationResult? result = _result;
    if (result == null) return const SizedBox.shrink();

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        AppSpacing.lg,
        AppSpacing.screenPadding,
        AppSpacing.xxxl,
      ),
      children: <Widget>[
        Text('What I found', style: context.texts.titleSmall),
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: context.palette.surfaceMuted,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Text(
            _detectedText,
            style: context.texts.bodyMedium,
            textDirection: result.sourceLanguage.textDirection,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        TranslationResultCard(
          translatedText: result.translatedText,
          targetLanguage: result.targetLanguage,
        ),
        const SizedBox(height: AppSpacing.xl),
        OutlinedButton.icon(
          onPressed: _editInTranslate,
          icon: const Icon(Icons.edit_outlined, size: 20),
          label: const Text('Edit this text'),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextButton.icon(
          onPressed: _retake,
          icon: const Icon(Icons.camera_alt_outlined, size: 20),
          label: const Text('Take another photo'),
        ),
      ],
    );
  }
}
