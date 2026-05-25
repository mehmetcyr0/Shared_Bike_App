import 'package:geolocator/geolocator.dart';

enum LocationAccessResult {
  granted,
  denied,
  deniedForever,
  serviceDisabled,
}

/// Harita ve surus takibi icin ortak konum izni akisi.
class LocationPermissionService {
  static final LocationPermissionService _instance =
      LocationPermissionService._internal();
  factory LocationPermissionService() => _instance;
  LocationPermissionService._internal();

  Future<LocationAccessResult> ensureForTracking({bool request = true}) async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) return LocationAccessResult.serviceDisabled;

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied && request) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      return LocationAccessResult.deniedForever;
    }
    if (permission == LocationPermission.denied) {
      return LocationAccessResult.denied;
    }
    return LocationAccessResult.granted;
  }
}
