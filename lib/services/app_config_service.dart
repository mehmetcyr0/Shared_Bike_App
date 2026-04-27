import '../config/supabase_config.dart';

/// Veritabanindaki app_settings degerlerini okur ve cache'ler.
/// Fiyat ve bakiye limitleri bu servis uzerinden alinir.
class AppConfigService {
  static final AppConfigService _instance = AppConfigService._internal();
  factory AppConfigService() => _instance;
  AppConfigService._internal();

  double? _pricePerMinute;
  double? _minTopUp;
  double? _maxTopUp;
  double? _minRentalBalance;
  String? _topupRecipientName;
  String? _topupBankName;
  String? _topupIban;
  DateTime? _lastFetch;
  static const _cacheDuration = Duration(minutes: 5);

  bool get _isCacheValid =>
      _lastFetch != null &&
      DateTime.now().difference(_lastFetch!) < _cacheDuration;

  /// Veritabanindan ayarlari cek (cache gecerliyse cache'den don)
  Future<AppSettings> getSettings({bool forceRefresh = false}) async {
    if (!forceRefresh && _isCacheValid && _pricePerMinute != null) {
      return AppSettings(
        pricePerMinute: _pricePerMinute!,
        minTopUp: _minTopUp!,
        maxTopUp: _maxTopUp!,
        minRentalBalance: _minRentalBalance!,
        topupRecipientName: _topupRecipientName,
        topupBankName: _topupBankName,
        topupIban: _topupIban,
      );
    }

    try {
      if (!SupabaseConfig.isConfigured) {
        return _fallback();
      }
      final response = await SupabaseConfig.client.rpc('get_app_settings');
      final map = response as Map<String, dynamic>?;
      if (map == null) return _fallback();

      _pricePerMinute = (map['price_per_minute'] as num?)?.toDouble() ?? 1.50;
      _minTopUp = (map['min_topup'] as num?)?.toDouble() ?? 10.0;
      _maxTopUp = (map['max_topup'] as num?)?.toDouble() ?? 500.0;
      _minRentalBalance =
          (map['min_rental_balance'] as num?)?.toDouble() ?? 5.0;
      _topupRecipientName = map['topup_recipient_name'] as String?;
      _topupBankName = map['topup_bank_name'] as String?;
      _topupIban = map['topup_iban'] as String?;
      _lastFetch = DateTime.now();

      return AppSettings(
        pricePerMinute: _pricePerMinute!,
        minTopUp: _minTopUp!,
        maxTopUp: _maxTopUp!,
        minRentalBalance: _minRentalBalance!,
        topupRecipientName: _topupRecipientName,
        topupBankName: _topupBankName,
        topupIban: _topupIban,
      );
    } catch (_) {
      return _fallback();
    }
  }

  AppSettings _fallback() {
    return AppSettings(
      pricePerMinute: SupabaseConfig.pricePerMinute,
      minTopUp: SupabaseConfig.minTopUp,
      maxTopUp: SupabaseConfig.maxTopUp,
      minRentalBalance: SupabaseConfig.minRentalBalance,
      topupRecipientName: SupabaseConfig.topupRecipientName,
      topupBankName: SupabaseConfig.topupBankName,
      topupIban: SupabaseConfig.topupIban,
    );
  }

  /// Cache'i temizle (ayarlar degistiginde cagrilabilir)
  void clearCache() {
    _pricePerMinute = null;
    _minTopUp = null;
    _maxTopUp = null;
    _minRentalBalance = null;
    _topupRecipientName = null;
    _topupBankName = null;
    _topupIban = null;
    _lastFetch = null;
  }
}

/// Uygulama ayarlari modeli
class AppSettings {
  const AppSettings({
    required this.pricePerMinute,
    required this.minTopUp,
    required this.maxTopUp,
    required this.minRentalBalance,
    this.topupRecipientName,
    this.topupBankName,
    this.topupIban,
  });

  final double pricePerMinute;
  final double minTopUp;
  final double maxTopUp;
  final double minRentalBalance;
  final String? topupRecipientName;
  final String? topupBankName;
  final String? topupIban;
}
