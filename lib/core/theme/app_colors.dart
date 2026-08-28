import 'package:flutter/material.dart';

/// The app's raw palette. Widgets should read colours from `Theme.of(context)`
/// or from [AppPalette] rather than referencing these constants directly, so
/// that light and dark mode stay consistent.
class AppColors {
  const AppColors._();

  // Brand
  static const Color brand = Color(0xFF4F6DF5);
  static const Color brandDark = Color(0xFF8AA0FF);
  static const Color teal = Color(0xFF12B3A8);
  static const Color tealDark = Color(0xFF4FD1C5);
  static const Color coral = Color(0xFFFF7A59);
  static const Color coralDark = Color(0xFFFF9C82);

  // Feedback
  static const Color success = Color(0xFF16A34A);
  static const Color successDark = Color(0xFF4ADE80);
  static const Color warning = Color(0xFFD97706);
  static const Color warningDark = Color(0xFFFBBF24);
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerDark = Color(0xFFF87171);

  // Light neutrals
  static const Color lightBackground = Color(0xFFF6F7FC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceMuted = Color(0xFFEDF0F9);
  static const Color lightOutline = Color(0xFFD9DEEC);
  static const Color lightTextPrimary = Color(0xFF10131F);
  static const Color lightTextSecondary = Color(0xFF5B6178);

  // Dark neutrals
  static const Color darkBackground = Color(0xFF0E1016);
  static const Color darkSurface = Color(0xFF171A23);
  static const Color darkSurfaceMuted = Color(0xFF222634);
  static const Color darkOutline = Color(0xFF333849);
  static const Color darkTextPrimary = Color(0xFFF2F4FA);
  static const Color darkTextSecondary = Color(0xFFA2A9C0);
}

/// Semantic colours that Material's [ColorScheme] has no slot for.
///
/// Registered as a [ThemeExtension] so widgets can read `context.palette`
/// and automatically get the right value for the active brightness.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.success,
    required this.warning,
    required this.textPrimary,
    required this.textSecondary,
    required this.surfaceMuted,
    required this.accent,
    required this.onAccent,
  });

  final Color success;
  final Color warning;
  final Color textPrimary;
  final Color textSecondary;
  final Color surfaceMuted;

  /// Used for the "Situations" area, which should feel warm and inviting
  /// rather than reusing the primary brand blue everywhere.
  final Color accent;
  final Color onAccent;

  static const AppPalette light = AppPalette(
    success: AppColors.success,
    warning: AppColors.warning,
    textPrimary: AppColors.lightTextPrimary,
    textSecondary: AppColors.lightTextSecondary,
    surfaceMuted: AppColors.lightSurfaceMuted,
    accent: AppColors.coral,
    onAccent: Colors.white,
  );

  static const AppPalette dark = AppPalette(
    success: AppColors.successDark,
    warning: AppColors.warningDark,
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    surfaceMuted: AppColors.darkSurfaceMuted,
    accent: AppColors.coralDark,
    onAccent: Color(0xFF3A1206),
  );

  @override
  AppPalette copyWith({
    Color? success,
    Color? warning,
    Color? textPrimary,
    Color? textSecondary,
    Color? surfaceMuted,
    Color? accent,
    Color? onAccent,
  }) {
    return AppPalette(
      success: success ?? this.success,
      warning: warning ?? this.warning,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
    );
  }
}
