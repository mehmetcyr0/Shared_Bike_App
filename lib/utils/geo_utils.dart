import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

/// GPS nokta filtreleme ve mesafe (Strava benzeri kurallar).
class GeoUtils {
  static const double maxAccuracyM = 50;
  static const double minSegmentM = 5;
  static const double maxSpeedKmh = 60;

  static double haversineMeters(LatLng a, LatLng b) {
    const earthRadiusM = 6371000.0;
    final dLat = _toRad(b.latitude - a.latitude);
    final dLng = _toRad(b.longitude - a.longitude);
    final lat1 = _toRad(a.latitude);
    final lat2 = _toRad(b.latitude);
    final h = math.pow(math.sin(dLat / 2), 2) +
        math.cos(lat1) * math.cos(lat2) * math.pow(math.sin(dLng / 2), 2);
    return earthRadiusM * 2 * math.asin(math.sqrt(h));
  }

  static double _toRad(double deg) => deg * math.pi / 180;

  static bool shouldAcceptPoint({
    required double accuracyM,
    double? speedMps,
  }) {
    if (accuracyM > maxAccuracyM) return false;
    if (speedMps != null && speedMps * 3.6 > maxSpeedKmh) return false;
    return true;
  }

  /// Filtrelenmis noktalardan toplam mesafe (metre).
  static double totalDistanceMeters(List<LatLng> points) {
    if (points.length < 2) return 0;
    var total = 0.0;
    LatLng? prev;
    for (final p in points) {
      if (prev != null) {
        final seg = haversineMeters(prev, p);
        if (seg >= minSegmentM) {
          total += seg;
          prev = p;
        }
      } else {
        prev = p;
      }
    }
    return total;
  }

  static String formatDistanceKm(double meters) {
    if (meters < 1000) {
      return '${meters.round()} m';
    }
    return '${(meters / 1000).toStringAsFixed(2)} km';
  }
}
