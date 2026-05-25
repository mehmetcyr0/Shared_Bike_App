import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../theme/app_theme.dart';
import '../../widgets/active_ride_map_view.dart';

/// Aktif kiralama sırasında haritayı tam ekran gösterir (Strava benzeri).
class ActiveRentalFullMapScreen extends StatefulWidget {
  const ActiveRentalFullMapScreen({
    super.key,
    required this.live,
  });

  final ValueNotifier<RideMapLiveData> live;

  @override
  State<ActiveRentalFullMapScreen> createState() =>
      _ActiveRentalFullMapScreenState();
}

class _ActiveRentalFullMapScreenState extends State<ActiveRentalFullMapScreen> {
  final MapController _mapController = MapController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fitOrCenter());
  }

  @override
  void dispose() {
    super.dispose();
  }

  void _fitOrCenter() {
    final v = widget.live.value;
    final route = v.routePoints;
    if (route.length >= 2) {
      var minLat = route.first.latitude;
      var maxLat = minLat;
      var minLng = route.first.longitude;
      var maxLng = minLng;
      for (final p in route) {
        if (p.latitude < minLat) minLat = p.latitude;
        if (p.latitude > maxLat) maxLat = p.latitude;
        if (p.longitude < minLng) minLng = p.longitude;
        if (p.longitude > maxLng) maxLng = p.longitude;
      }
      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: LatLngBounds(
            LatLng(minLat, minLng),
            LatLng(maxLat, maxLng),
          ),
          padding: const EdgeInsets.all(56),
        ),
      );
    } else if (v.userLocation != null) {
      _mapController.move(v.userLocation!, 16);
    }
  }

  void _recenterOnUser() {
    final u = widget.live.value.userLocation;
    if (u != null) {
      _mapController.move(u, 17);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sürüş haritası'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ValueListenableBuilder<RideMapLiveData>(
        valueListenable: widget.live,
        builder: (_, data, __) {
          return ActiveRideMapView(
            mapController: _mapController,
            liveData: data,
            interactive: true,
            polylineStrokeWidth: 6,
          );
        },
      ),
      floatingActionButton: FloatingActionButton.small(
        onPressed: _recenterOnUser,
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.white,
        child: const Icon(Icons.my_location),
      ),
    );
  }
}
