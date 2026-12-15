import 'package:distritour_shared/core/services/api.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:async';

class LocationPoint {
  const LocationPoint({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;
}

/// Profile of the signed-in account, fetched once per session.
///
/// A screen refresh used to ask `/api/auth/me/` four times (requests, stops,
/// tour, profile): the cache keys on the token so it clears itself at logout
/// and after a refresh.
Map<dynamic, dynamic>? _profilCache;
String? _profilJeton;

Future<Map<dynamic, dynamic>> profilCourant({bool force = false}) async {
  if (!force && _profilCache != null && _profilJeton == Api.token) {
    return _profilCache!;
  }
  final profil = await Api.profil();
  _profilCache = profil;
  _profilJeton = Api.token;
  return profil;
}

void viderProfilCache() {
  _profilCache = null;
  _profilJeton = null;
}

/// Position to send to the API: the device when it can, the profile otherwise.
Future<LocationPoint> positionCourante() async {
  final profil = await profilCourant();
  return locationForApi(
    fallbackLatitude: (profil['lat'] as num?)?.toDouble(),
    fallbackLongitude: (profil['lng'] as num?)?.toDouble(),
  );
}

Future<LocationPoint> locationForApi({
  double? fallbackLatitude,
  double? fallbackLongitude,
}) async {
  LocationPoint? profileLocation;
  if (fallbackLatitude != null && fallbackLongitude != null) {
    profileLocation = LocationPoint(
      latitude: fallbackLatitude,
      longitude: fallbackLongitude,
    );
  }

  LocationPoint fallbackOrThrow() {
    if (profileLocation != null) return profileLocation;
    throw ApiException(
      0,
      'Activez la localisation ou renseignez votre position dans votre profil.',
    );
  }

  if (!await Geolocator.isLocationServiceEnabled()) return fallbackOrThrow();

  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    return fallbackOrThrow();
  }

  try {
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
    return LocationPoint(
      latitude: position.latitude,
      longitude: position.longitude,
    );
  } on LocationServiceDisabledException {
    return fallbackOrThrow();
  } on TimeoutException {
    return fallbackOrThrow();
  }
}
