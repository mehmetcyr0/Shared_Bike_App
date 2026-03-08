import 'dart:async';
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../services/rental_service.dart';
import '../../services/station_service.dart';
import '../../services/auth_service.dart';
import '../../models/station_model.dart';
import '../../services/app_config_service.dart';

class ActiveRentalScreen extends StatefulWidget {
  const ActiveRentalScreen({super.key});

  @override
  State<ActiveRentalScreen> createState() => _ActiveRentalScreenState();
}

class _ActiveRentalScreenState extends State<ActiveRentalScreen> {
  Timer? _timer;
  Duration _elapsed = Duration.zero;
  double _currentCost = 0;
  double _pricePerMinute = 1.50;
  bool _isEnding = false;
  bool _loadingRental = true;
  List<StationModel> _stations = [];

  @override
  void initState() {
    super.initState();
    _ensureActiveRentalThenStartTimer();
    _loadPriceAsync();
    _loadStations();
  }

  /// Aktif kiralamayi bellege al (yoksa API'den getir), sonra sayaci baslat
  Future<void> _ensureActiveRentalThenStartTimer() async {
    var rental = RentalService().activeRental;
    if (rental != null) {
      if (mounted) setState(() => _loadingRental = false);
      _initElapsedAndStartTimer();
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
    if (rental != null) _initElapsedAndStartTimer();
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

  Future<void> _loadStations() async {
    final stations = await StationService().getAllStations();
    setState(() => _stations = stations);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _endRental() async {
    // Istasyon sec
    final selectedStation = await _showStationPicker();
    if (selectedStation == null || !mounted) return;

    // Onayla
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Kiralama Bitir'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Bitiş istasyonu: ${selectedStation.name}'),
            const SizedBox(height: 8),
            Text('Süre: ${_formatDuration(_elapsed)}'),
            Text('Ücret: ${_currentCost.toStringAsFixed(2)} TL'),
            const SizedBox(height: 12),
            const Text(
              'Bu tutar bakiyenizden düşülecektir.',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(minimumSize: const Size(100, 42)),
            child: const Text('Bitir'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isEnding = true);

    try {
      final rental = await RentalService().endRental(
        stationEndId: selectedStation.id,
        stationEndName: selectedStation.name,
      );

      // Artik bakiyeden dusme ve islem kaydi RentalService.endRental() 
      // icindeki execute_deduction RPC'si ile veritabani tarafindan yapiliyor.

      if (!mounted) return;

      // Basarili sonuc
      await _showCompletionDialog(rental.totalPrice ?? _currentCost);

      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      setState(() => _isEnding = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppTheme.errorRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<StationModel?> _showStationPicker() async {
    return showModalBottomSheet<StationModel>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        height: MediaQuery.of(ctx).size.height * 0.6,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Bitiş İstasyonu Seç',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _stations.length,
                itemBuilder: (context, index) {
                  final station = _stations[index];
                  return ListTile(
                    onTap: () => Navigator.pop(ctx, station),
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.location_on,
                        color: AppTheme.primaryGreen,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      station.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${station.emptySlots} boş slot',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: station.emptySlots > 0
                        ? const Icon(
                            Icons.check_circle,
                            color: AppTheme.successGreen,
                            size: 20,
                          )
                        : const Icon(
                            Icons.cancel,
                            color: AppTheme.errorRed,
                            size: 20,
                          ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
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
              '${_formatDuration(_elapsed)} sürdü',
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
        title: const Text('Aktif Kiralama'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Sure sayaci
            Container(
              padding: const EdgeInsets.symmetric(vertical: 32),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.primaryGreen, AppTheme.primaryGreenLight],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryGreen.withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  const Text(
                    'Sürüş Süresi',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white70,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _formatDuration(_elapsed),
                    style: const TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: 2,
                      fontFamily: 'monospace',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${_currentCost.toStringAsFixed(2)} TL',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Kiralama bilgileri
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade100),
              ),
              child: Column(
                children: [
                  _buildDetailRow(
                    Icons.pedal_bike,
                    'Bisiklet',
                    rental.bikeQrCode ?? rental.bikeId,
                  ),
                  const Divider(height: 24),
                  _buildDetailRow(
                    Icons.location_on,
                    'Başlangıç',
                    rental.stationStartName ?? rental.stationStartId,
                  ),
                  const Divider(height: 24),
                  _buildDetailRow(
                    Icons.access_time,
                    'Başlama Zamanı',
                    '${rental.startTime.hour.toString().padLeft(2, '0')}:'
                        '${rental.startTime.minute.toString().padLeft(2, '0')}',
                  ),
                  const Divider(height: 24),
                  _buildDetailRow(
                    Icons.monetization_on_outlined,
                    'Ücretlendirme',
                    '${_pricePerMinute.toStringAsFixed(2)} TL / dk',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Bitir butonu
            ElevatedButton(
              onPressed: _isEnding ? null : _endRental,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.errorRed,
                minimumSize: const Size(double.infinity, 56),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _isEnding
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.stop_circle_outlined, size: 22),
                        SizedBox(width: 8),
                        Text(
                          'Kiralama Bitir',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppTheme.primaryGreen.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: AppTheme.primaryGreen),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppTheme.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}
