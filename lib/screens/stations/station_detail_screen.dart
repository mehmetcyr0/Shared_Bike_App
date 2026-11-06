import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../models/station_model.dart';
import '../../models/bike_model.dart';
import '../../services/station_service.dart';
import '../../services/auth_service.dart';
import '../../services/rental_service.dart';
import '../rental/active_rental_screen.dart';

class StationDetailScreen extends StatefulWidget {
  final StationModel station;

  const StationDetailScreen({super.key, required this.station});

  @override
  State<StationDetailScreen> createState() => _StationDetailScreenState();
}

class _StationDetailScreenState extends State<StationDetailScreen> {
  List<BikeModel> _bikes = [];
  bool _isLoading = true;
  String? _bikesLoadError;
  late StationModel _station;

  @override
  void initState() {
    super.initState();
    _station = widget.station;
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _bikesLoadError = null;
    });

    final stationService = StationService();

    // Istasyon: RLS yuzunden `stations` tablosu reddedilebilir; servis RPC'ye duser.
    // Yine de hata olursa mevcut [widget.station] ile devam et.
    StationModel? updatedStation;
    try {
      updatedStation = await stationService.getStation(widget.station.id, forceRefresh: true);
    } catch (_) {
      updatedStation = null;
    }

    List<BikeModel> bikes = [];
    Object? bikeErr;
    try {
      bikes = await stationService.getBikesAtStation(widget.station.id);
    } catch (e) {
      bikeErr = e;
    }

    if (!mounted) return;
    setState(() {
      if (updatedStation != null) _station = updatedStation;
      _bikes = bikes;
      _bikesLoadError = bikeErr != null
          ? bikeErr.toString().replaceFirst('Exception: ', '')
          : null;
      _isLoading = false;
    });
  }

  Future<void> _startRental(BikeModel bike) async {
    final userId = AuthService().authenticatedUserId;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Oturum açık değil — lütfen çıkış yapıp tekrar giriş yapın'),
          backgroundColor: AppTheme.errorRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // Zaten aktif kiralama var mi kontrol et
    final activeRental = await RentalService().getActiveRental(userId);
    if (activeRental != null && mounted) {
      _showActiveRentalDialog();
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Kiralama Başlat'),
        content: Text(
          '${bike.qrCode} kodlu bisikleti kiralamak istiyor musunuz?\n\n'
          'Ücretlendirme: 1.50 TL/dk',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(100, 42),
            ),
            child: const Text('Kirala'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await RentalService().startRental(
        userId: userId,
        bikeId: bike.id,
        stationId: widget.station.id,
        stationName: widget.station.name,
        bikeQrCode: bike.qrCode,
      );

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const ActiveRentalScreen()),
      );
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString();
      if (msg.contains('Zaten aktif') || msg.contains('aktif bir kiralamaniz')) {
        _showActiveRentalDialog();
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            msg
                .replaceFirst('Exception: ', '')
                .replaceAll('PostgrestException(message: ', '')
                .replaceAll(')', ''),
          ),
          backgroundColor: AppTheme.errorRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showActiveRentalDialog() {
    final user = AuthService().currentUser;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Aktif Kiralama Var'),
        content: const Text(
          'Zaten devam eden bir kiralamanız var. Aktif kiralamaya gidebilir veya eski kaydı iptal edip yeni kiralamaya başlayabilirsiniz.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Vazgeç'),
          ),
          if (user != null)
            TextButton(
              onPressed: () async {
                Navigator.pop(ctx);
                try {
                  final count = await RentalService().cancelUserActiveRentals(user.id);
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(count > 0
                          ? 'Eski kiralama iptal edildi. Tekrar deneyebilirsiniz.'
                          : 'İptal edilecek aktif kiralama bulunamadı.'),
                      backgroundColor: AppTheme.primaryGreen,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(e.toString().replaceFirst('Exception: ', '')),
                      backgroundColor: AppTheme.errorRed,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
              child: const Text('Eski kiralamayı iptal et'),
            ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const ActiveRentalScreen()),
              );
            },
            child: const Text('Aktif Kiralamaya Git'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final station = _station;

    return Scaffold(
      backgroundColor: AppTheme.backgroundGrey,
      appBar: AppBar(
        title: Text(station.name),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        color: AppTheme.primaryGreen,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Istasyon bilgi karti
            Container(
              width: double.infinity,
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade100),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.location_on,
                          color: AppTheme.primaryGreen,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              station.name,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            if (station.address != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  station.address!,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Istatistikler
                  Row(
                    children: [
                      _buildStatBox(
                        '${station.availableBikes}',
                        'Müsait',
                        Icons.directions_bike,
                        AppTheme.primaryGreen,
                      ),
                      const SizedBox(width: 12),
                      _buildStatBox(
                        '${station.emptySlots}',
                        'Boş Slot',
                        Icons.local_parking,
                        AppTheme.infoBlueDark,
                      ),
                      const SizedBox(width: 12),
                      _buildStatBox(
                        '${station.totalSlots}',
                        'Toplam',
                        Icons.grid_view_rounded,
                        AppTheme.accentAmber,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // IoT Durumu
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: station.isOnline
                          ? AppTheme.successGreen.withValues(alpha: 0.06)
                          : AppTheme.errorRed.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: station.isOnline
                            ? AppTheme.successGreen.withValues(alpha: 0.2)
                            : AppTheme.errorRed.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          station.isOnline ? Icons.wifi : Icons.wifi_off,
                          size: 18,
                          color: station.isOnline
                              ? AppTheme.successGreen
                              : AppTheme.errorRed,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'IoT Durumu: ${station.isOnline ? "Online" : "Offline"}',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: station.isOnline
                                      ? AppTheme.successGreen
                                      : AppTheme.errorRed,
                                ),
                              ),
                              Text(
                                'Cihaz: ${station.iotDeviceId}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Bisikletler basligi (+ slot cakismasi uyarisi)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Müsait Bisikletler (${_bikes.length})',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            ),

            if (_bikesLoadError != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Material(
                  color: AppTheme.errorRed.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.error_outline, color: AppTheme.errorRed, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _bikesLoadError!,
                            style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else if (!_isLoading &&
                _bikes.isEmpty &&
                station.availableBikes > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Material(
                  color: AppTheme.accentAmber.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  child: const Padding(
                    padding: EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline, color: AppTheme.accentAmber, size: 20),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'İstasyon sayısı müsait bisiklet gösteriyor, '
                            'liste boş geliyorsa veritabanında bisiklet–istasyon eşlemesi veya uygulama izinleri (RLS) kontrol edilmeli.',
                            style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // Bisiklet listesi
            if (_isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_bikes.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(40),
                  child: Column(
                    children: [
                      Icon(Icons.no_transfer, size: 48, color: Colors.grey.shade300),
                      const SizedBox(height: 12),
                      const Text(
                        'Bu istasyonda müsait bisiklet yok',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                itemCount: _bikes.length,
                itemBuilder: (context, index) {
                  return _buildBikeTile(_bikes[index]);
                },
              ),
          ],
        ),
        ),
      ),
    );
  }


  String _bikeSlotLine(BikeModel bike) {
    final n = bike.slotNumber;
    if (n == null) return 'Slot atanmamis';
    final same = _bikes.where((b) => b.slotNumber == n).length;
    if (same > 1) {
      return 'Slot #$n · $same bisiklet (cakisma — veritabaninda duzeltin)';
    }
    return 'Slot #$n';
  }

  Widget _buildStatBox(
      String value, String label, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: color.withValues(alpha: 0.7),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBikeTile(BikeModel bike) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppTheme.primaryGreen.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.pedal_bike,
              color: AppTheme.primaryGreen,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  bike.qrCode,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _bikeSlotLine(bike),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: bike.isRentable ? () => _startRental(bike) : null,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(80, 38),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: const Text('Kirala'),
          ),
        ],
      ),
    );
  }
}
