import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../../theme/app_theme.dart';
import '../../models/station_model.dart';
import '../../services/station_service.dart';
import '../stations/station_detail_screen.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();
  List<StationModel> _stations = [];
  bool _isLoading = true;
  String? _loadError;
  StationModel? _selectedStation;
  LatLng? _userLocation;
  bool _locationLoading = false;

  static const _musCenter = LatLng(38.7430, 41.5060);

  @override
  void initState() {
    super.initState();
    _loadStations();
    // Konum iznini ilk kareden sonra iste (dialog icin activity context gerekir)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _getCurrentLocation();
    });
  }

  Future<void> _getCurrentLocation() async {
    if (_locationLoading) return;
    setState(() => _locationLoading = true);

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(() => _locationLoading = false);
          _showLocationSnackBar('Konumu göstermek için cihazda konum servisini açın.');
        }
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() => _locationLoading = false);
          _showLocationSnackBar('Konum izni reddedildi. Ayarlardan izin verebilirsiniz.');
        }
        return;
      }
      if (permission == LocationPermission.denied) {
        if (mounted) {
          setState(() => _locationLoading = false);
          _showLocationSnackBar('Haritada konumunuzu göstermek için konum izni gerekli.');
        }
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      final latLng = LatLng(position.latitude, position.longitude);
      if (!mounted) return;
      setState(() {
        _userLocation = latLng;
        _locationLoading = false;
      });
      _mapController.move(latLng, 15.0);
    } catch (e) {
      if (mounted) {
        setState(() => _locationLoading = false);
        _showLocationSnackBar('Konum alınamadı. Tekrar deneyin veya konum iznini kontrol edin.');
      }
    }
  }

  void _showLocationSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.accentAmber,
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'Tekrar dene',
          textColor: Colors.white,
          onPressed: _getCurrentLocation,
        ),
      ),
    );
  }

  /// Istasyonlari API'den ceker. forceRefresh: true ile cache atlanir (yenile butonu icin).
  Future<void> _loadStations({bool forceRefresh = false}) async {
    if (forceRefresh && mounted) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    }
    try {
      final stations = await StationService().getAllStations(forceRefresh: forceRefresh);
      if (!mounted) return;
      setState(() {
        _stations = stations;
        _isLoading = false;
        _loadError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = e.toString().replaceFirst('Exception: ', '');
      });
      _showLocationSnackBar('İstasyonlar yüklenemedi. Tekrar deneyin.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Harita
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _musCenter,
              initialZoom: 13.0,
              onTap: (_, __) {
                setState(() => _selectedStation = null);
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.binelim.app',
              ),
              // Istasyon marker'lari
              MarkerLayer(
                markers:
                    _stations.map((station) => _buildMarker(station)).toList(),
              ),
              // Konumumuz
              if (_userLocation != null)
                MarkerLayer(
                  markers: [_buildUserLocationMarker()],
                ),
            ],
          ),

          // Ust bilgi bari
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 8,
                left: 16,
                right: 16,
                bottom: 12,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: 0.95),
                    Colors.white.withValues(alpha: 0.0),
                  ],
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          'lib/assets/logo/logo.png',
                          width: 40,
                          height: 40,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Binelim',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  // Konumum butonu
                  _buildMapButton(
                    icon: Icons.my_location,
                    onTap: () {
                      if (_userLocation != null) {
                        _mapController.move(_userLocation!, 15.0);
                      } else {
                        _getCurrentLocation();
                      }
                    },
                  ),
                  const SizedBox(width: 8),
                  // Yenile
                  _buildMapButton(
                    icon: Icons.refresh,
                    onTap: () => _loadStations(forceRefresh: true),
                  ),
                ],
              ),
            ),
          ),

          // Loading / hata
          if (_isLoading) const Center(child: CircularProgressIndicator()),
          if (!_isLoading && _loadError != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: _selectedStation != null ? 120 : 24,
              child: Material(
                elevation: 2,
                borderRadius: BorderRadius.circular(12),
                color: AppTheme.errorRed.withValues(alpha: 0.95),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _loadError ?? 'İstasyonlar yüklenemedi',
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      ),
                      TextButton(
                        onPressed: () => _loadStations(forceRefresh: true),
                        child: const Text('Yenile', style: TextStyle(color: Colors.white)),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Secili istasyon kart
          if (_selectedStation != null)
            Positioned(
              bottom: 16,
              left: 16,
              right: 16,
              child: _buildStationCard(_selectedStation!),
            ),
        ],
      ),
    );
  }

  Widget _buildMapButton(
      {required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, size: 20, color: AppTheme.textPrimary),
      ),
    );
  }

  Marker _buildUserLocationMarker() {
    return Marker(
      point: _userLocation!,
      width: 40,
      height: 40,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.infoBlueDark.withValues(alpha: 0.2),
          shape: BoxShape.circle,
          border: Border.all(
            color: AppTheme.infoBlueDark,
            width: 3,
          ),
          boxShadow: [
            BoxShadow(
              color: AppTheme.infoBlueDark.withValues(alpha: 0.4),
              blurRadius: 10,
              spreadRadius: 2,
            ),
          ],
        ),
        child: const Icon(
          Icons.person_pin_circle,
          color: AppTheme.infoBlueDark,
          size: 28,
        ),
      ),
    );
  }

  Marker _buildMarker(StationModel station) {
    final isSelected = _selectedStation?.id == station.id;
    final isOnline = station.isOnline;

    return Marker(
      point: LatLng(station.latitude, station.longitude),
      width: isSelected ? 56 : 48,
      height: isSelected ? 56 : 48,
      child: GestureDetector(
        onTap: () {
          setState(() => _selectedStation = station);
          _mapController.move(
            LatLng(station.latitude, station.longitude),
            14.5,
          );
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: isSelected
                ? AppTheme.primaryGreen
                : (isOnline ? Colors.white : Colors.grey.shade300),
            shape: BoxShape.circle,
            border: Border.all(
              color: isSelected
                  ? AppTheme.primaryGreenDark
                  : (isOnline ? AppTheme.primaryGreen : Colors.grey),
              width: isSelected ? 3 : 2,
            ),
            boxShadow: [
              BoxShadow(
                color: (isSelected ? AppTheme.primaryGreen : Colors.black)
                    .withValues(alpha: 0.2),
                blurRadius: isSelected ? 12 : 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.directions_bike_rounded,
                size: isSelected ? 20 : 16,
                color: isSelected
                    ? Colors.white
                    : (isOnline ? AppTheme.primaryGreen : Colors.grey),
              ),
              Text(
                '${station.availableBikes}',
                style: TextStyle(
                  fontSize: isSelected ? 11 : 10,
                  fontWeight: FontWeight.w700,
                  color: isSelected
                      ? Colors.white
                      : (isOnline ? AppTheme.primaryGreen : Colors.grey),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStationCard(StationModel station) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => StationDetailScreen(station: station),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.location_on,
                    color: AppTheme.primaryGreen,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        station.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        station.address ?? '',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                // Durum badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: station.isOnline
                        ? AppTheme.successGreen.withValues(alpha: 0.1)
                        : AppTheme.errorRed.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: station.isOnline
                              ? AppTheme.successGreen
                              : AppTheme.errorRed,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        station.isOnline ? 'Online' : 'Offline',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: station.isOnline
                              ? AppTheme.successGreen
                              : AppTheme.errorRed,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildInfoChip(
                  Icons.directions_bike,
                  '${station.availableBikes} Bisiklet',
                  AppTheme.primaryGreen,
                ),
                const SizedBox(width: 12),
                _buildInfoChip(
                  Icons.local_parking,
                  '${station.emptySlots} Boş Slot',
                  AppTheme.infoBlueDark,
                ),
                const Spacer(),
                const Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: AppTheme.textHint,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
