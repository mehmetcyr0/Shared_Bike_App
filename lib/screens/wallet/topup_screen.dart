import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme/app_theme.dart';
import '../../services/app_config_service.dart';
import '../../config/supabase_config.dart';
import '../../services/topup_request_service.dart';

String _genRef() {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final ms = DateTime.now().millisecondsSinceEpoch;
  var x = ms;
  final buf = StringBuffer('BNL-');
  for (var i = 0; i < 6; i++) {
    x = (x * 1103515245 + 12345) & 0x7fffffff;
    buf.write(chars[x % chars.length]);
  }
  return buf.toString();
}

class TopUpScreen extends StatefulWidget {
  const TopUpScreen({super.key});

  @override
  State<TopUpScreen> createState() => _TopUpScreenState();
}

class _TopUpScreenState extends State<TopUpScreen> {
  double? _selectedAmount;
  bool _isLoading = false;
  final _customController = TextEditingController();
  final _bankController = TextEditingController();
  final _noteController = TextEditingController();
  double _minTopUp = 10;
  double _maxTopUp = 500;
  List<double> _quickAmounts = [25, 50, 100, 150, 200, 500];
  late final String _referenceCode = _genRef();
  AppSettings? _settings;
  bool _settingsLoading = true;

  @override
  void initState() {
    super.initState();
    _loadLimits();
  }

  Future<void> _loadLimits() async {
    setState(() => _settingsLoading = true);
    try {
      final settings =
          await AppConfigService().getSettings(forceRefresh: true);
      if (!mounted) return;
      setState(() {
        _settings = settings;
        _minTopUp = settings.minTopUp;
        _maxTopUp = settings.maxTopUp;
        _quickAmounts =
            _buildQuickAmounts(settings.minTopUp, settings.maxTopUp);
        _settingsLoading = false;
      });
    } catch (e, st) {
      debugPrint('TopUp _loadLimits: $e\n$st');
      if (!mounted) return;
      setState(() => _settingsLoading = false);
    }
  }

  static List<double> _buildQuickAmounts(double min, double max) {
    const candidates = [25.0, 50.0, 100.0, 150.0, 200.0, 500.0];
    final list =
        candidates.where((a) => a >= min && a <= max).toList(growable: false);
    if (list.isEmpty) return [min, max];
    return list;
  }

  @override
  void dispose() {
    _customController.dispose();
    _bankController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _handleTopUp() async {
    final amount = _selectedAmount ??
        double.tryParse(_customController.text.replaceAll(',', '.'));

    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Gecerli bir tutar giriniz'),
          backgroundColor: AppTheme.errorRed,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final authUser = SupabaseConfig.client.auth.currentUser;
      if (authUser == null) {
        throw Exception('Oturum gerekli. Lütfen tekrar giriş yapın.');
      }

      await TopupRequestService().createRequest(
        userId: authUser.id,
        amount: amount,
        referenceCode: _referenceCode,
        bankName: _bankController.text,
        note: _noteController.text,
      );

      if (!mounted) return;

      // Basarili dialog
      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppTheme.successGreen.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle,
                  size: 40,
                  color: AppTheme.successGreen,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Talep Oluşturuldu',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${amount.toStringAsFixed(2)} TL',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.successGreen,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Ödemeyi IBAN’a yaptıktan sonra, açıklama kısmına referansı yazın.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.backgroundGrey,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _referenceCode,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        await Clipboard.setData(
                            ClipboardData(text: _referenceCode));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Referans kopyalandı'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      },
                      child: const Text('Kopyala'),
                    ),
                  ],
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

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      setState(() => _isLoading = false);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundGrey,
      appBar: AppBar(
        title: const Text('Bakiye Yükle'),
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
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'IBAN ile Ödeme',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_settingsLoading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    )
                  else ...[
                    _kv(
                      'Alıcı',
                      _settings?.displayRecipient ??
                          SupabaseConfig.topupRecipientName,
                    ),
                    _kv(
                      'Banka',
                      _settings?.displayBank ?? SupabaseConfig.topupBankName,
                    ),
                    _kv(
                      'IBAN',
                      _settings?.displayIban ?? SupabaseConfig.topupIban,
                      copy: true,
                    ),
                  ],
                  _kv('Referans', _referenceCode, copy: true),
                  const SizedBox(height: 6),
                  const Text(
                    'Ödemeyi yaptıktan sonra aşağıdan talep oluşturun. Talep admin onayı ile bakiyenize yansır.',
                    style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Tutar Secin',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Min. ${_minTopUp.toStringAsFixed(0)} TL - Maks. ${_maxTopUp.toStringAsFixed(0)} TL',
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 16),

            // Hizli tutarlar
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                childAspectRatio: 2.2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: _quickAmounts.length,
              itemBuilder: (context, index) {
                final amount = _quickAmounts[index];
                final isSelected = _selectedAmount == amount;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedAmount = amount;
                      _customController.clear();
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      color: isSelected ? AppTheme.primaryGreen : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected
                            ? AppTheme.primaryGreen
                            : Colors.grey.shade200,
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        '${amount.toInt()} TL',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: isSelected ? Colors.white : AppTheme.textPrimary,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),

            // Ozel tutar
            const Text(
              'veya ozel tutar girin',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _customController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              onChanged: (v) {
                if (v.isNotEmpty) {
                  setState(() => _selectedAmount = null);
                }
              },
              decoration: const InputDecoration(
                hintText: 'Tutar (TL)',
                prefixIcon: Icon(Icons.monetization_on_outlined, size: 20),
                suffixText: 'TL',
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Talep Bilgileri',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _bankController,
              decoration: const InputDecoration(
                hintText: 'Banka adı (opsiyonel)',
                prefixIcon: Icon(Icons.account_balance_outlined, size: 20),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Not / işlem açıklaması (opsiyonel)',
                prefixIcon: Icon(Icons.notes_outlined, size: 20),
              ),
            ),
            const SizedBox(height: 22),

            // Yukle butonu
            ElevatedButton(
              onPressed: _isLoading ? null : _handleTopUp,
              child: _isLoading
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Text(
                      _selectedAmount != null
                          ? '${_selectedAmount!.toInt()} TL Talep Oluştur'
                          : 'Talep Oluştur',
                      style: const TextStyle(fontSize: 16),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kv(String k, String v, {bool copy = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 74,
            child: Text(
              k,
              style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SelectableText(
              v,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
          if (copy)
            IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 34, height: 34),
              icon: const Icon(Icons.copy, size: 18),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: v));
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('$k kopyalandı'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
