import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../theme/app_theme.dart';
import '../../services/station_service.dart';
import '../../services/auth_service.dart';
import '../../services/rental_service.dart';
import '../../services/app_config_service.dart';
import 'active_rental_screen.dart';

class QrScanScreen extends StatefulWidget {
  const QrScanScreen({super.key});

  @override
  State<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends State<QrScanScreen> {
  final _qrController = TextEditingController();
  bool _isSearching = false;
  bool _isRenting = false;
  String? _errorMessage;
  MobileScannerController? _scannerController;
  String? _lastScannedCode;
  DateTime? _lastScannedAt;
  static const _scanCooldown = Duration(seconds: 3);

  @override
  void initState() {
    super.initState();
    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
      torchEnabled: false,
    );
  }

  @override
  void dispose() {
    _scannerController?.dispose();
    _qrController.dispose();
    super.dispose();
  }

  /// Manuel buton veya kamera taramasindan gelen QR ile bisiklet ara
  Future<void> _searchBike() async {
    final qr = _qrController.text.trim();
    if (qr.isEmpty) {
      setState(() => _errorMessage = 'QR kodu giriniz');
      return;
    }
    await _searchBikeByQr(qr);
  }

  /// QR metni ile bisiklet bul ve onay ekranini ac
  Future<void> _searchBikeByQr(String qr) async {
    final code = qr.trim();
    if (code.isEmpty) return;

    setState(() {
      _isSearching = true;
      _errorMessage = null;
    });

    try {
      final bike = await StationService().findBikeByQr(code);

      if (bike == null) {
        if (mounted) {
          setState(() {
            _errorMessage = 'Bisiklet bulunamadı';
            _isSearching = false;
          });
        }
        return;
      }

      if (!bike.isAvailable) {
        if (mounted) {
          setState(() {
            _errorMessage = 'Bu bisiklet şu an müsait değil';
            _isSearching = false;
          });
        }
        return;
      }

      if (mounted) setState(() => _isSearching = false);

      if (!mounted) return;
      _showRentalConfirmation(bike.id, bike.qrCode, bike.stationId!);
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Bir hata oluştu. Tekrar deneyin.';
          _isSearching = false;
        });
      }
    }
  }

  void _onQrDetect(BarcodeCapture capture) {
    if (_isSearching || _isRenting) return;
    final barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final barcode = barcodes.first;
    final value = barcode.rawValue ?? barcode.displayValue ?? '';
    final code = value.trim();
    if (code.isEmpty) return;

    // Ayni kodu kisa surede tekrar taratmayi onle
    final now = DateTime.now();
    if (_lastScannedCode == code &&
        _lastScannedAt != null &&
        now.difference(_lastScannedAt!) < _scanCooldown) {
      return;
    }
    _lastScannedCode = code;
    _lastScannedAt = now;

    _searchBikeByQr(code);
  }

  void _showRentalConfirmation(
      String bikeId, String qrCode, String stationId) async {
    final station = await StationService().getStation(stationId);
    final settings = await AppConfigService().getSettings();

    if (!mounted) return;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.pedal_bike,
                size: 36,
                color: AppTheme.primaryGreen,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Bisiklet Bulundu',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 20),
            _buildInfoRow('Bisiklet Kodu', qrCode),
            _buildInfoRow('İstasyon', station?.name ?? 'Bilinmiyor'),
            _buildInfoRow('Ücret',
                '${settings.pricePerMinute.toStringAsFixed(2)} TL / dakika'),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Vazgeç'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Kirala'),
                  ),
                ),
              ],
            ),
            SizedBox(height: MediaQuery.of(ctx).padding.bottom + 8),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    _startRental(bikeId, qrCode, stationId, station?.name);
  }

  Future<void> _startRental(String bikeId, String qrCode, String stationId,
      String? stationName) async {
    final user = AuthService().currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Oturum açık değil'),
          backgroundColor: AppTheme.errorRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final activeRental = await RentalService().getActiveRental(user.id);
    if (activeRental != null && mounted) {
      setState(() => _isRenting = false);
      _showActiveRentalDialog();
      return;
    }

    setState(() => _isRenting = true);

    try {
      await RentalService().startRental(
        userId: user.id,
        bikeId: bikeId,
        stationId: stationId,
        stationName: stationName,
        bikeQrCode: qrCode,
      );

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const ActiveRentalScreen()),
      );
    } catch (e) {
      setState(() => _isRenting = false);
      if (!mounted) return;
      final msg = e.toString();
      if (msg.contains('Zaten aktif') ||
          msg.contains('aktif bir kiralamaniz')) {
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
                  final count =
                      await RentalService().cancelUserActiveRentals(user.id);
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
                      content:
                          Text(e.toString().replaceFirst('Exception: ', '')),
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

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              color: AppTheme.textSecondary,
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundGrey,
      appBar: AppBar(
        title: const Text('Bisiklet Tara'),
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
            // QR Kamera alani
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: SizedBox(
                height: 280,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    MobileScanner(
                      controller: _scannerController,
                      onDetect: _onQrDetect,
                      errorBuilder: (context, error, child) {
                        return Container(
                          color: Colors.grey.shade900,
                          alignment: Alignment.center,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.camera_alt_outlined,
                                size: 48,
                                color: Colors.white.withValues(alpha: 0.5),
                              ),
                              const SizedBox(height: 12),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 24),
                                child: Text(
                                  error.errorDetails?.message ??
                                      'Kamera açılamadı',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.8),
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'QR kodunu asagidan manuel girebilirsiniz.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white54,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                      placeholderBuilder: (context, child) {
                        return Container(
                          color: Colors.grey.shade900,
                          alignment: Alignment.center,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(
                                width: 32,
                                height: 32,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white54,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Kamera aciliyor...',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    // Tarama cercevesi
                    Center(
                      child: Container(
                        width: 220,
                        height: 220,
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: AppTheme.primaryGreenLight
                                .withValues(alpha: 0.8),
                            width: 2,
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                    if (_isSearching)
                      Container(
                        color: Colors.black45,
                        alignment: Alignment.center,
                        child: const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 36,
                              height: 36,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 12),
                            Text(
                              'Bisiklet aranıyor...',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Manuel giris
            const Text(
              'veya QR kodunu manuel girin',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _qrController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      hintText: 'Örnek: BNL-001-001',
                      prefixIcon: const Icon(Icons.qr_code, size: 20),
                      errorText: _errorMessage,
                    ),
                    onSubmitted: (_) => _searchBike(),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    onPressed:
                        (_isSearching || _isRenting) ? null : _searchBike,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(52, 52),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                    ),
                    child: _isSearching
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Icon(Icons.search, size: 22),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),

            // Demo bilgi
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.infoBlueDark.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppTheme.infoBlueDark.withValues(alpha: 0.15),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    size: 20,
                    color: AppTheme.infoBlueDark,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Kiralama Nasıl Çalışır?',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.infoBlueDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Bulundugunuz istasyondaki bisikletin QR kodunu tarayarak veya manuel girerek kiralayabilirsiniz.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.infoBlueDark.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            if (_isRenting)
              const Padding(
                padding: EdgeInsets.only(top: 24),
                child: Center(
                  child: Column(
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 12),
                      Text(
                        'Kiralama başlatılıyor...',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
