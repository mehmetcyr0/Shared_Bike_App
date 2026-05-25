import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../theme/app_theme.dart';

/// Aktif sürüş haritası: rota çizgisi + yön oku (Strava benzeri).
class RideMapLiveData {
  const RideMapLiveData({
    required this.routePoints,
    this.userLocation,
    this.bearingDegrees,
  });

  final List<LatLng> routePoints;
  final LatLng? userLocation;
  final double? bearingDegrees;

  static const empty = RideMapLiveData(routePoints: []);
}

class ActiveRideMapView extends StatelessWidget {
  const ActiveRideMapView({
    super.key,
    required this.mapController,
    required this.liveData,
    required this.interactive,
    this.height,
    this.polylineStrokeWidth = 5,
  });

  final MapController mapController;
  final RideMapLiveData liveData;
  final bool interactive;
  final double? height;
  final double polylineStrokeWidth;

  static const _fallbackCenter = LatLng(38.743, 41.506);

  @override
  Widget build(BuildContext context) {
    final route = liveData.routePoints;
    final user = liveData.userLocation ??
        (route.isNotEmpty ? route.last : null);
    final center = user ?? _fallbackCenter;

    final map = FlutterMap(
      mapController: mapController,
      options: MapOptions(
        initialCenter: center,
        initialZoom: 15,
        interactionOptions: InteractionOptions(
          flags: interactive
              ? InteractiveFlag.all
              : InteractiveFlag.none,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.binelim.app',
        ),
        if (route.length >= 2)
          PolylineLayer(
            polylines: [
              Polyline(
                points: route,
                color: AppTheme.primaryGreen,
                strokeWidth: polylineStrokeWidth,
              ),
            ],
          ),
        if (user != null)
          MarkerLayer(
            markers: [
              Marker(
                point: user,
                width: 44,
                height: 44,
                alignment: Alignment.center,
                child: _UserCourseMarker(
                  bearingDegrees: liveData.bearingDegrees,
                ),
              ),
            ],
          ),
      ],
    );

    if (height != null) {
      return SizedBox(height: height, child: map);
    }
    return map;
  }
}

/// Yön bilgisine göre dönen ok (yoksa kuzeye bakar).
class _UserCourseMarker extends StatelessWidget {
  const _UserCourseMarker({this.bearingDegrees});

  final double? bearingDegrees;

  @override
  Widget build(BuildContext context) {
    final rad = bearingDegrees != null
        ? bearingDegrees! * math.pi / 180
        : 0.0;

    return Transform.rotate(
      angle: rad,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: const Icon(
          Icons.navigation_rounded,
          color: AppTheme.primaryGreen,
          size: 26,
        ),
      ),
    );
  }
}
