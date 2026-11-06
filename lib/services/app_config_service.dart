import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../config/supabase_config.dart';

/// Veritabanindaki app_settings degerlerini okur ve cache'ler.
/// Fiyat, bakiye limitleri ve IBAN odeme bilgileri: RPC `get_app_settings`.
/// IBAN odeme alanlari TopUpScreen'de gosterilir; bkz. lib/screens/wallet/README.md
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
    if (forceRefresh) {
      clearCache();
    }

    if (!forceRefresh && _isCacheValid && _pricePerMinute != null) {
      return _buildSettings();
    }

    if (!SupabaseConfig.isConfigured) {
      return _fallback();
    }

    // 1) RPC (tercih edilen)
    try {
      final response = await SupabaseConfig.client.rpc('get_app_settings');
      final map = _parseMap(response);
      if (map != null) {
        return _applyAndReturn(map, source: 'rpc');
      }
    } catch (e, st) {
      debugPrint('[AppConfig] get_app_settings RPC: $e\n$st');
    }

    // 2) Tablo (RPC eski/eksik deploy ise — admin ile ayni siralama)
    try {
      final row = await SupabaseConfig.client
          .from('app_settings')
          .select()
          .order('updated_at', ascending: false)
          .limit(1)
          .maybeSingle();
      if (row != null) {
        return _applyAndReturn(Map<String, dynamic>.from(row), source: 'table');
      }
    } catch (e, st) {
      debugPrint('[AppConfig] app_settings SELECT: $e\n$st');
    }

    return _fallback();
  }

  static Map<String, dynamic>? _parseMap(dynamic response) {
    if (response == null) return null;
    if (response is Map) {
      return Map<String, dynamic>.from(response);
    }
    if (response is String) {
      final decoded = jsonDecode(response);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    }
    return null;
  }

  static String? _nonEmptyString(dynamic value) {
    if (value == null) return null;
    final s = value.toString().trim();
    return s.isEmpty ? null : s;
  }

  AppSettings _applyAndReturn(Map<String, dynamic> map, {required String source}) {
    _pricePerMinute = (map['price_per_minute'] as num?)?.toDouble() ?? 1.50;
    _minTopUp = (map['min_topup'] as num?)?.toDouble() ?? 10.0;
    _maxTopUp = (map['max_topup'] as num?)?.toDouble() ?? 500.0;
    _minRentalBalance =
        (map['min_rental_balance'] as num?)?.toDouble() ?? 5.0;
    _topupRecipientName = _nonEmptyString(map['topup_recipient_name']);
    _topupBankName = _nonEmptyString(map['topup_bank_name']);
    _topupIban = _nonEmptyString(map['topup_iban']);
    _lastFetch = DateTime.now();

    if (kDebugMode && _topupIban == null) {
      debugPrint('[AppConfig] IBAN alanlari bos ($source) — SupabaseConfig yedegi kullanilabilir');
    }

    return _buildSettings();
  }

  AppSettings _buildSettings() {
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

  AppSettings _fallback() {
    debugPrint('[AppConfig] Yerel SupabaseConfig yedek degerleri kullaniliyor');
    return AppSettings(
      pricePerMinute: SupabaseConfig.pricePerMinute,
      minTopUp: SupabaseConfig.minTopUp,
      maxTopUp: SupabaseConfig.maxTopUp,
      minRentalBalance: SupabaseConfig.minRentalBalance,
      topupRecipientName: SupabaseConfig.topupRecipientName,
      topupBankName: SupabaseConfig.topupBankName,
      topupIban: SupabaseConfig.topupIban,
      isFromFallback: true,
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
    this.isFromFallback = false,
  });

  final double pricePerMinute;
  final double minTopUp;
  final double maxTopUp;
  final double minRentalBalance;
  final String? topupRecipientName;
  final String? topupBankName;
  final String? topupIban;
  final bool isFromFallback;

  String get displayRecipient =>
      topupRecipientName ?? SupabaseConfig.topupRecipientName;

  String get displayBank => topupBankName ?? SupabaseConfig.topupBankName;

  String get displayIban => topupIban ?? SupabaseConfig.topupIban;
}
