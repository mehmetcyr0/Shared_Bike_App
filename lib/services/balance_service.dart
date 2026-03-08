import '../models/transaction_model.dart';
import '../config/supabase_config.dart';
import 'app_config_service.dart';

/// Bakiye servisi - Gercek Supabase RPC implementasyonu
class BalanceService {
  static final BalanceService _instance = BalanceService._internal();
  factory BalanceService() => _instance;
  BalanceService._internal();

  double? _cachedBalance;
  String? _cachedUserId;
  DateTime? _lastBalanceFetch;
  static const _balanceCacheDuration = Duration(seconds: 30);

  /// Bakiye getir - RPC kullanir (RLS acik olsa da calisir)
  Future<double> getBalance(String userId, {bool forceRefresh = false}) async {
    final cacheValid = _cachedUserId == userId &&
        _cachedBalance != null &&
        _lastBalanceFetch != null &&
        DateTime.now().difference(_lastBalanceFetch!) < _balanceCacheDuration;
    if (!forceRefresh && cacheValid) {
      return _cachedBalance!;
    }

    try {
      final response = await SupabaseConfig.client.rpc(
        'get_user_balance',
        params: {'p_user_id': userId},
      );
      final balance = (response as num?)?.toDouble() ?? 0.0;
      _cachedBalance = balance;
      _cachedUserId = userId;
      _lastBalanceFetch = DateTime.now();
      return balance;
    } catch (e) {
      throw Exception('Bakiye alınamadı: ${e.toString()}');
    }
  }

  /// Bakiye yukle (min/max veritabanindaki app_settings'den)
  Future<double> topUp(String userId, double amount) async {
    if (amount <= 0) {
      throw Exception('Gecersiz tutar');
    }

    final settings = await AppConfigService().getSettings();
    if (amount < settings.minTopUp) {
      throw Exception('Minimum ${settings.minTopUp.toStringAsFixed(0)} TL yuklenebilir');
    }
    if (amount > settings.maxTopUp) {
      throw Exception('Maksimum ${settings.maxTopUp.toStringAsFixed(0)} TL yuklenebilir');
    }

    try {
      // Bakiye guncelle
      final newBalance = await SupabaseConfig.client.rpc('execute_topup', params: {
        'p_user_id': userId,
        'p_amount': amount,
      });

      // Transaction kaydetme islemi artik veritabani RPC (add_balance) icinde yapiliyor.

      final balance = (newBalance as num).toDouble();
      _cachedBalance = balance;
      _cachedUserId = userId;
      _lastBalanceFetch = DateTime.now();
      return balance;
    } catch (e) {
      throw Exception('Bakiye yuklenemedi: ${e.toString()}');
    }
  }

  /// Bakiyeden ode
  Future<double> charge(String userId, double amount, String? rentalId) async {
    try {
      // Mevcut bakiye kontrolu
      final currentBalance = await getBalance(userId, forceRefresh: true);
      if (currentBalance < amount) {
        throw Exception('Yetersiz bakiye');
      }

      // Bakiyeden dus
      final newBalance = await SupabaseConfig.client.rpc('execute_deduction', params: {
        'p_user_id': userId,
        'p_amount': amount,
      });

      // Transaction kaydetme islemi artik veritabani RPC (deduct_balance) icinde yapiliyor.

      final balance = (newBalance as num).toDouble();
      _cachedBalance = balance;
      _cachedUserId = userId;
      _lastBalanceFetch = DateTime.now();
      return balance;
    } catch (e) {
      if (e.toString().contains('Yetersiz bakiye')) {
        rethrow;
      }
      throw Exception('Odeme yapilamadi: ${e.toString()}');
    }
  }

  /// Islem gecmisini getir - RPC kullanir (RLS acik olsa da calisir)
  Future<List<TransactionModel>> getTransactions(String userId) async {
    try {
      final response = await SupabaseConfig.client.rpc(
        'get_transactions',
        params: {'p_user_id': userId},
      );
      if (response == null) return [];
      final list = response is List ? response : <dynamic>[];
      return list
          .map((e) => TransactionModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      throw Exception('Islem gecmisi yuklenemedi: ${e.toString()}');
    }
  }

  /// Son N islemi getir - RPC ile tum listeyi alip limit uyguluyoruz
  Future<List<TransactionModel>> getRecentTransactions(
    String userId, {
    int limit = 10,
  }) async {
    try {
      final all = await getTransactions(userId);
      return all.take(limit).toList();
    } catch (_) {
      return [];
    }
  }

  /// Toplam harcama (belirli bir donemde)
  Future<double> getTotalSpending(
    String userId, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      var query = SupabaseConfig.client
          .from('transactions')
          .select('amount')
          .eq('user_id', userId)
          .eq('type', 'payment');

      if (startDate != null) {
        query = query.gte('created_at', startDate.toIso8601String());
      }
      if (endDate != null) {
        query = query.lte('created_at', endDate.toIso8601String());
      }

      final response = await query;

      double total = 0;
      for (final item in (response as List)) {
        total += (item['amount'] as num).toDouble();
      }

      return total;
    } catch (e) {
      return 0;
    }
  }

  /// Cache'i temizle
  void clearCache() {
    _cachedBalance = null;
    _cachedUserId = null;
    _lastBalanceFetch = null;
  }
}
