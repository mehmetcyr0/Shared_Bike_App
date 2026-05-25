import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../models/rental_model.dart';
import '../../services/ride_tracking_service.dart';
import '../../theme/app_theme.dart';
class RentalRouteDetailScreen extends StatefulWidget {
  final RentalModel rental;

  const RentalRouteDetailScreen({super.key, required this.rental});

  @override
  State<RentalRouteDetailScreen> createState() => _RentalRouteDetailScreenState();
}

class _RentalRouteDetailScreenState extends State<RentalRouteDetailScreen> {
  final MapController _mapController = MapController();
  List<LatLng> _points = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadRoute();
  }

  Future<void> _loadRoute() async {
    final track = await RideTrackingService.fetchTrack(widget.rental.id);
    if (!mounted) return;
    setState(() {
      if (track != null) {
        _points = RideTrackingService.pointsFromTrackJson(track);
      }
      _loading = false;
    });
    if (_points.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _fitBounds());
    }
  }

  void _fitBounds() {
    if (_points.isEmpty) return;
    var minLat = _points.first.latitude;
    var maxLat = minLat;
    var minLng = _points.first.longitude;
    var maxLng = minLng;
    for (final p in _points) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }
    final bounds = LatLngBounds(
      LatLng(minLat, minLng),
      LatLng(maxLat, maxLng),
    );
    _mapController.fitCamera(
      CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(48)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rental = widget.rental;

    return Scaffold(
      appBar: AppBar(title: const Text('Sürüş Rotası')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: _points.isEmpty
                      ? const Center(
                          child: Text(
                            'Rota kaydı bulunamadı',
                            style: TextStyle(color: AppTheme.textSecondary),
                          ),
                        )
                      : FlutterMap(
                          mapController: _mapController,
                          options: MapOptions(
                            initialCenter: _points.first,
                            initialZoom: 14,
                          ),
                          children: [
                            TileLayer(
                              urlTemplate:
                                  'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.binelim.app',
                            ),
                            if (_points.length >= 2)
                              PolylineLayer(
                                polylines: [
                                  Polyline(
                                    points: _points,
                                    color: AppTheme.primaryGreen,
                                    strokeWidth: 5,
                                  ),
                                ],
                              ),
                            MarkerLayer(
                              markers: [
                                Marker(
                                  point: _points.first,
                                  width: 28,
                                  height: 28,
                                  child: const Icon(
                                    Icons.trip_origin,
                                    color: AppTheme.primaryGreen,
                                    size: 28,
                                  ),
                                ),
                                if (_points.length > 1)
                                  Marker(
                                    point: _points.last,
                                    width: 28,
                                    height: 28,
                                    child: const Icon(
                                      Icons.location_on,
                                      color: AppTheme.errorRed,
                                      size: 28,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  color: Colors.white,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rental.bikeQrCode ?? 'Bisiklet',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _statChip(
                            Icons.timer_outlined,
                            rental.durationFormatted,
                          ),
                          const SizedBox(width: 12),
                          _statChip(
                            Icons.straighten,
                            rental.distanceFormatted,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _statChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.primaryGreen.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppTheme.primaryGreen),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppTheme.primaryGreen,
            ),
          ),
        ],
      ),
    );
  }
}
