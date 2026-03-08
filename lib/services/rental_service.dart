import '../models/rental_model.dart';
import '../config/supabase_config.dart';

/// Kiralama servisi - Gercek Supabase RPC implementasyonu
class RentalService {
  static final RentalService _instance = RentalService._internal();
  factory RentalService() => _instance;
  RentalService._internal();

  RentalModel? _activeRental;

  RentalModel? get activeRental => _activeRental;

  /// Kiralama baslat - RPC kullanir (RLS engeli olmadan)
  Future<RentalModel> startRental({
    required String userId,
    required String bikeId,
    required String stationId,
    String? stationName,
    String? bikeQrCode,
  }) async {
    try {
      final response = await SupabaseConfig.client.rpc(
        'start_rental',
        params: {
          'p_user_id': userId,
          'p_bike_id': bikeId,
          'p_station_id': stationId,
        },
      );
      final r = response as Map<String, dynamic>;
      _activeRental = _rentalFromRpcJson(r, stationName: stationName, bikeQrCode: bikeQrCode);
      return _activeRental!;
    } catch (e) {
      if (e.toString().contains('Zaten aktif') ||
          e.toString().contains('bakiye') ||
          e.toString().contains('Bisiklet')) {
        rethrow;
      }
      throw Exception('Kiralama başlatılamadı: ${e.toString()}');
    }
  }

  static RentalModel _rentalFromRpcJson(
    Map<String, dynamic> r, {
    String? stationName,
    String? stationEndName,
    String? bikeQrCode,
  }) {
    return RentalModel(
      id: r['id'] as String,
      userId: r['user_id'] as String,
      bikeId: r['bike_id'] as String,
      stationStartId: r['station_start_id'] as String,
      stationEndId: r['station_end_id'] as String?,
      startTime: DateTime.parse(r['start_time'] as String),
      endTime: r['end_time'] != null ? DateTime.parse(r['end_time'] as String) : null,
      status: r['status'] as String? ?? 'active',
      totalPrice: r['total_price'] != null ? (r['total_price'] as num).toDouble() : null,
      stationStartName: r['station_start_name'] as String? ?? stationName,
      stationEndName: r['station_end_name'] as String? ?? stationEndName,
      bikeQrCode: r['bike_qr_code'] as String? ?? bikeQrCode,
    );
  }

  /// Kiralama bitir - RPC kullanir (RLS engeli olmadan)
  Future<RentalModel> endRental({
    required String stationEndId,
    String? stationEndName,
    int? slotNumber,
  }) async {
    if (_activeRental == null) {
      throw Exception('Aktif kiralama bulunamadı');
    }

    try {
      final result = await SupabaseConfig.client.rpc(
        'end_rental',
        params: {
          'p_rental_id': _activeRental!.id,
          'p_station_end_id': stationEndId,
          'p_slot_number': slotNumber ?? 1,
        },
      );
      final r = result as Map<String, dynamic>;
      final totalPrice = (r['total_price'] as num?)?.toDouble() ?? 0.0;

      await SupabaseConfig.client.rpc('execute_deduction', params: {
        'p_user_id': _activeRental!.userId,
        'p_amount': totalPrice,
        'p_rental_id': _activeRental!.id,
      });

      final completedRental = _rentalFromRpcJson(
        r,
        stationEndName: stationEndName,
        bikeQrCode: _activeRental!.bikeQrCode,
      );
      _activeRental = null;
      return completedRental;
    } catch (e) {
      throw Exception('Kiralama bitirilemedi: ${e.toString()}');
    }
  }

  /// Aktif kiralama getir - RPC kullanir (RLS engeli olmadan)
  Future<RentalModel?> getActiveRental(String userId) async {
    try {
      if (_activeRental != null && _activeRental!.userId == userId) {
        return _activeRental;
      }

      final response = await SupabaseConfig.client.rpc(
        'get_active_rental',
        params: {'p_user_id': userId},
      );
      if (response == null) {
        _activeRental = null;
        return null;
      }
      final r = response as Map<String, dynamic>;
      _activeRental = _rentalFromRpcJson(r);
      return _activeRental;
    } catch (_) {
      _activeRental = null;
      return null;
    }
  }

  /// Kiralama gecmisini getir - RPC kullanir (RLS engeli olmadan)
  Future<List<RentalModel>> getRentalHistory(String userId) async {
    try {
      final response = await SupabaseConfig.client.rpc(
        'get_rental_history',
        params: {'p_user_id': userId},
      );
      if (response == null) return [];
      final list = response is List ? response : <dynamic>[];
      return list
          .map((e) => _rentalFromRpcJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      throw Exception('Kiralama geçmişi yüklenemedi: ${e.toString()}');
    }
  }

  /// Aktif kiralamayi iptal et - RPC kullanir (RLS engeli olmadan)
  Future<void> cancelActiveRental() async {
    if (_activeRental == null) return;

    try {
      await SupabaseConfig.client.rpc(
        'cancel_rental',
        params: {'p_rental_id': _activeRental!.id},
      );
      _activeRental = null;
    } catch (e) {
      throw Exception('Kiralama iptal edilemedi: ${e.toString()}');
    }
  }

  /// Kullaniciya ait tum aktif kiralamalari iptal et (eski/orphan kayitlar icin)
  Future<int> cancelUserActiveRentals(String userId) async {
    try {
      final count = await SupabaseConfig.client.rpc(
        'cancel_user_active_rentals',
        params: {'p_user_id': userId},
      );
      _activeRental = null;
      return (count as num?)?.toInt() ?? 0;
    } catch (e) {
      throw Exception('Aktif kiralamalar iptal edilemedi: ${e.toString()}');
    }
  }

  /// Memory'deki aktif kiralamayi temizle
  void clearActiveRental() {
    _activeRental = null;
  }
}
