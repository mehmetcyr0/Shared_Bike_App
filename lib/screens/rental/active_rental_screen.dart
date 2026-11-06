import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../theme/app_theme.dart';
import '../../widgets/active_ride_map_view.dart';
import '../../services/rental_service.dart';
import '../../services/ride_tracking_service.dart';
import '../../services/location_permission_service.dart';
import '../../services/auth_service.dart';
import '../../models/rental_model.dart';
import '../../services/app_config_service.dart';
import '../../utils/geo_utils.dart';
import 'active_rental_full_map_screen.dart';

class ActiveRentalScreen extends StatefulWidget {
  const ActiveRentalScreen({super.key});

  @override
  State<ActiveRentalScreen> createState() => _ActiveRentalScreenState();
}

class _ActiveRentalScreenState extends State<ActiveRentalScreen> {
  final MapController _mapController = MapController();
  Timer? _timer;
  Duration _elapsed = Duration.zero;
  double _currentCost = 0;
  double _pricePerMinute = 1.50;
  bool _loadingRental = true;
  List<LatLng> _routePoints = [];
  double _distanceM = 0;
  LatLng? _userLocation;
  double? _bearingDeg;
  String? _trackHint;
  final ValueNotifier<RideMapLiveData> _rideMapLive =
      ValueNotifier(RideMapLiveData.empty);

  @override
  void initState() {
    super.initState();
    _ensureActiveRentalThenStartTimer();
    _loadPriceAsync();
    _bindRideTracking();
  }

  void _bindRideTracking() {
    RideTrackingService().onUpdate = (distanceM, route, bearing, live) {
      if (!mounted) return;
      final routeGrew = route.length > _routePoints.length;
      setState(() {
        _distanceM = distanceM;
        _routePoints = List.from(route);
        _userLocation = live;
        _bearingDeg = bearing;
      });
      _rideMapLive.value = RideMapLiveData(
        routePoints: List.from(route),
        userLocation: live,
        bearingDegrees: bearing,
      );
      if (routeGrew) {
        _fitMapToRoute();
      }
    };
  }

  Future<void> _startRideTracking(String rentalId) async {
    final access =
        await LocationPermissionService().ensureForTracking();
    if (access != LocationAccessResult.granted) {
      if (!mounted) return;
      setState(() {
        _trackHint = access == LocationAccessResult.serviceDisabled
            ? 'Konum kapalı — mesafe kaydı yapılamıyor.'
            : 'Konum izni yok — mesafe kaydı yapılamıyor.';
      });
      return;
    }
    final started = await RideTrackingService().start(rentalId: rentalId);
    if (!mounted) return;
    if (!started) {
      setState(() => _trackHint = 'Sürüş takibi başlatılamadı.');
    } else {
      setState(() => _trackHint = null);
    }
  }

  void _fitMapToRoute() {
    if (!mounted) return;
    final user = _userLocation;
    if (_routePoints.isEmpty && user == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_routePoints.length == 1 && user == null) {
        _mapController.move(_routePoints.first, 15);
        return;
      }
      if (_routePoints.isEmpty && user != null) {
        _mapController.move(user, 16);
        return;
      }
      var minLat = _routePoints.first.latitude;
      var maxLat = minLat;
      var minLng = _routePoints.first.longitude;
      var maxLng = minLng;
      for (final p in _routePoints) {
        if (p.latitude < minLat) minLat = p.latitude;
        if (p.latitude > maxLat) maxLat = p.latitude;
        if (p.longitude < minLng) minLng = p.longitude;
        if (p.longitude > maxLng) maxLng = p.longitude;
      }
      if (user != null) {
        if (user.latitude < minLat) minLat = user.latitude;
        if (user.latitude > maxLat) maxLat = user.latitude;
        if (user.longitude < minLng) minLng = user.longitude;
        if (user.longitude > maxLng) maxLng = user.longitude;
      }
      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: LatLngBounds(LatLng(minLat, minLng), LatLng(maxLat, maxLng)),
          padding: const EdgeInsets.all(32),
        ),
      );
    });
  }

  /// Aktif kiralamayi bellege al (yoksa API'den getir), sonra sayaci baslat
  Future<void> _ensureActiveRentalThenStartTimer() async {
    var rental = RentalService().activeRental;
    if (rental != null) {
      if (mounted) setState(() => _loadingRental = false);
      _initElapsedAndStartTimer();
      _startCompletionListener();
      await _startRideTracking(rental.id);
      return;
    }
    final user = AuthService().currentUser;
    if (user == null) {
      if (mounted) setState(() => _loadingRental = false);
      return;
    }
    rental = await RentalService().getActiveRental(user.id);
    if (!mounted) return;
    setState(() => _loadingRental = false);
    if (rental != null) {
      _initElapsedAndStartTimer();
      _startCompletionListener();
      await _startRideTracking(rental.id);
    }
  }

  void _startCompletionListener() {
    RentalService().onRentalCompleted = (completed) {
      if (!mounted) return;
      _timer?.cancel();
      RideTrackingService().onUpdate = null;
      _showCompletionDialog(completed.totalPrice ?? _currentCost).then((_) {
        if (mounted) Navigator.of(context).pop();
      });
    };
    RentalService().startListeningForCompletion();
  }

  /// Ilk sure ve ucreti hesapla, timer'i hemen baslat (gercek zamanli guncelleme)
  void _initElapsedAndStartTimer() {
    final rental = RentalService().activeRental;
    if (rental == null) return;

    final now = DateTime.now();
    _elapsed = now.difference(rental.startTime);
    _currentCost = _elapsed.inMinutes * _pricePerMinute;
    if (_currentCost < _pricePerMinute) _currentCost = _pricePerMinute;
    if (mounted) setState(() {});

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final r = RentalService().activeRental;
      if (r == null) {
        _timer?.cancel();
        return;
      }
      if (!mounted) return;
      final n = DateTime.now();
      setState(() {
        _elapsed = n.difference(r.startTime);
        _currentCost = _elapsed.inMinutes * _pricePerMinute;
        if (_currentCost < _pricePerMinute) _currentCost = _pricePerMinute;
      });
    });
  }

  /// Fiyat ayarini arka planda yukle, gelince guncelle
  Future<void> _loadPriceAsync() async {
    final settings = await AppConfigService().getSettings();
    if (!mounted) return;
    setState(() {
      _pricePerMinute = settings.pricePerMinute;
      _currentCost = _elapsed.inMinutes * _pricePerMinute;
      if (_currentCost < _pricePerMinute) _currentCost = _pricePerMinute;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    RideTrackingService().onUpdate = null;
    RentalService().onRentalCompleted = null;
    RentalService().stopListeningForCompletion();
    _rideMapLive.dispose();
    super.dispose();
  }


  Future<void> _showCompletionDialog(double price) async {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppTheme.successGreen.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle,
                size: 48,
                color: AppTheme.successGreen,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Sürüş Tamamlandı!',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${_formatDuration(_elapsed)} · ${GeoUtils.formatDistanceKm(_distanceM)}',
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: AppTheme.primaryGreen.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${price.toStringAsFixed(2)} TL',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primaryGreen,
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Tamam'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDuration(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final rental = RentalService().activeRental;

    if (_loadingRental) {
      return Scaffold(
        appBar: AppBar(title: const Text('Kiralama')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (rental == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Kiralama')),
        body: const Center(child: Text('Aktif kiralama bulunamadı')),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundGrey,
      appBar: AppBar(
        toolbarHeight: 48,
        title: const Text(
          'Aktif Kiralama',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final mapH = (constraints.maxHeight * 0.28).clamp(140.0, 180.0);
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_trackHint != null) ...[
                    Text(
                      _trackHint!,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.accentAmber,
                      ),
                    ),
                    const SizedBox(height: 6),
                  ],
                  _buildRideMap(mapH),
                  const SizedBox(height: 10),
                  _buildStatsStrip(),
                  const SizedBox(height: 10),
                  _buildRentalInfoCard(rental),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppTheme.primaryGreen.withValues(alpha: 0.2),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.info_outline, size: 18, color: AppTheme.primaryGreen),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Bisikleti herhangi bir istasyona bırakarak kiralamanızı sonlandırın.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  void _openFullRideMap() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ActiveRentalFullMapScreen(live: _rideMapLive),
      ),
    );
  }

  Widget _buildStatsStrip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryGreen, AppTheme.primaryGreenLight],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: _statCell(
              'Süre',
              _formatDuration(_elapsed),
              fontSize: 20,
            ),
          ),
          _statDivider(),
          Expanded(
            child: _statCell(
              'Mesafe',
              GeoUtils.formatDistanceKm(_distanceM),
              fontSize: 15,
            ),
          ),
          _statDivider(),
          Expanded(
            child: _statCell(
              'Ücret',
              '${_currentCost.toStringAsFixed(2)} TL',
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statDivider() {
    return Container(
      width: 1,
      height: 36,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      color: Colors.white.withValues(alpha: 0.25),
    );
  }

  Widget _statCell(String label, String value, {required double fontSize}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Colors.white.withValues(alpha: 0.75),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            maxLines: 1,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              fontFamily: label == 'Süre' ? 'monospace' : null,
              letterSpacing: label == 'Süre' ? 0.5 : 0,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRentalInfoCard(RentalModel rental) {
    final startTime =
        '${rental.startTime.hour.toString().padLeft(2, '0')}:'
        '${rental.startTime.minute.toString().padLeft(2, '0')}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          _buildDetailRow(
            Icons.pedal_bike,
            'Bisiklet',
            rental.bikeQrCode ?? rental.bikeId,
          ),
          _infoDivider(),
          _buildDetailRow(
            Icons.location_on,
            'Başlangıç',
            rental.stationStartName ?? rental.stationStartId,
          ),
          _infoDivider(),
          _buildDetailRow(Icons.access_time, 'Saat', startTime),
          _infoDivider(),
          _buildDetailRow(
            Icons.monetization_on_outlined,
            'Tarife',
            '${_pricePerMinute.toStringAsFixed(2)} TL/dk',
          ),
        ],
      ),
    );
  }

  Widget _infoDivider() => Divider(height: 1, color: Colors.grey.shade100);

  Widget _buildRideMap(double height) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AbsorbPointer(
              child: ActiveRideMapView(
                mapController: _mapController,
                liveData: RideMapLiveData(
                  routePoints: _routePoints,
                  userLocation: _userLocation,
                  bearingDegrees: _bearingDeg,
                ),
                interactive: false,
                height: height,
              ),
            ),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _openFullRideMap,
                splashColor: AppTheme.primaryGreen.withValues(alpha: 0.12),
                child: const SizedBox.expand(),
              ),
            ),
            Positioned(
              top: 6,
              right: 6,
              child: Material(
                elevation: 1,
                borderRadius: BorderRadius.circular(8),
                color: Colors.white.withValues(alpha: 0.95),
                child: InkWell(
                  onTap: _openFullRideMap,
                  borderRadius: BorderRadius.circular(8),
                  child: const Padding(
                    padding: EdgeInsets.all(6),
                    child: Icon(
                      Icons.fullscreen,
                      color: AppTheme.primaryGreen,
                      size: 18,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: AppTheme.primaryGreen.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 15, color: AppTheme.primaryGreen),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
