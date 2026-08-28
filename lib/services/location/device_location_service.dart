import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:geocoding/geocoding.dart' as geocoding;
import 'package:geolocator/geolocator.dart';

import 'location_service.dart';

/// Reads the device's country using the platform location services.
///
/// Every call is best-effort: a phone with location switched off, no fix
/// indoors, or no reverse-geocoding provider are all ordinary situations, and
/// each one returns null rather than throwing. The caller degrades to the
/// locale's country, and failing that, does nothing at all.
class DeviceLocationService implements LocationService {
  /// A coarse fix is plenty to name a country, and asking for less accuracy
  /// means a faster answer and far less battery.
  static const LocationAccuracy _accuracy = LocationAccuracy.low;

  /// Waiting longer than this at launch is not worth it — the app is usable
  /// without ever knowing where it is.
  static const Duration _fixTimeout = Duration(seconds: 12);
  static const Duration _geocodeTimeout = Duration(seconds: 8);

  @override
  Future<LocationAccess> access() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return LocationAccess.blocked;
      }
      return _map(await Geolocator.checkPermission());
    } catch (_) {
      return LocationAccess.blocked;
    }
  }

  @override
  Future<LocationAccess> requestAccess() async {
    try {
      final LocationAccess current = await access();
      if (current != LocationAccess.askable) return current;
      return _map(await Geolocator.requestPermission());
    } catch (_) {
      return LocationAccess.blocked;
    }
  }

  @override
  Future<String?> currentCountryCode() async {
    if (await access() != LocationAccess.granted) return null;

    final Position? position = await _position();
    if (position == null) return null;

    try {
      final List<geocoding.Placemark> places = await geocoding
          .placemarkFromCoordinates(position.latitude, position.longitude)
          .timeout(_geocodeTimeout);

      for (final geocoding.Placemark place in places) {
        final String? code = place.isoCountryCode;
        if (code != null && code.trim().length == 2) {
          return code.trim().toUpperCase();
        }
      }
    } catch (_) {
      // Reverse geocoding needs a network round trip on both platforms, so it
      // is the part most likely to fail — and the least important.
    }
    return null;
  }

  @override
  String? localeCountryCode() {
    final String? code = PlatformDispatcher.instance.locale.countryCode;
    if (code == null || code.length != 2) return null;
    return code.toUpperCase();
  }

  /// The last known fix if there is one, otherwise a fresh coarse fix.
  ///
  /// Preferring the cached position matters: countries do not change between
  /// app launches, and it turns a twelve-second wait into an instant answer.
  Future<Position?> _position() async {
    try {
      final Position? last = await Geolocator.getLastKnownPosition();
      if (last != null) return last;
    } catch (_) {
      // Android throws here if the permission was revoked mid-flight.
    }

    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: _accuracy,
          timeLimit: _fixTimeout,
        ),
      );
    } on TimeoutException {
      return null;
    } catch (_) {
      return null;
    }
  }

  LocationAccess _map(LocationPermission permission) {
    switch (permission) {
      case LocationPermission.always:
      case LocationPermission.whileInUse:
        return LocationAccess.granted;
      case LocationPermission.denied:
        return LocationAccess.askable;
      case LocationPermission.deniedForever:
      case LocationPermission.unableToDetermine:
        return LocationAccess.blocked;
    }
  }
}
