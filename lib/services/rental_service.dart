import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/rental_model.dart';
import '../config/supabase_config.dart';
import 'auth_service.dart';
import 'ride_tracking_service.dart';
import 'station_lock_service.dart';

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

      try {
        await RideTrackingService().start(rentalId: _activeRental!.id);
      } catch (e) {
        debugPrint('[RentalService] Surus takibi baslatilamadi: $e');
      }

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
      distanceMeters: r['distance_meters'] != null
          ? (r['distance_meters'] as num).toDouble()
          : null,
      trackStatus: r['track_status'] as String? ?? 'none',
      routePolyline: r['route_polyline'] as String?,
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
      final stationStartId = _activeRental!.stationStartId;
      final rentalId = _activeRental!.id;
      final userId = _activeRental!.userId;
      final bikeQr = _activeRental!.bikeQrCode;

      final trackedDistance = RideTrackingService().distanceMeters;
      try {
        await RideTrackingService().finalizeAndClear();
      } catch (e) {
        debugPrint('[RentalService] Surus takibi sonlandirilamadi: $e');
      }

      final result = await SupabaseConfig.client.rpc(
        'end_rental',
        params: {
          'p_rental_id': rentalId,
          'p_station_end_id': stationEndId,
          'p_slot_number': slotNumber ?? 1,
        },
      );
      final r = result as Map<String, dynamic>;
      final totalPrice = (r['total_price'] as num?)?.toDouble() ?? 0.0;

      await SupabaseConfig.client.rpc('execute_deduction', params: {
        'p_user_id': userId,
        'p_amount': totalPrice,
        'p_rental_id': rentalId,
      });

      var completedRental = _rentalFromRpcJson(
        r,
        stationEndName: stationEndName,
        bikeQrCode: bikeQr,
      );
      if ((completedRental.distanceMeters ?? 0) <= 0 && trackedDistance > 0) {
        completedRental = completedRental.copyWith(
          distanceMeters: trackedDistance,
          trackStatus: 'completed',
        );
      }
      _activeRental = null;

      if (stationStartId == stationEndId) {
        try {
          await StationLockService().queueLockForStation(stationEndId);
        } catch (e, st) {
          debugPrint(
            '[RentalService] Kiralama tamam; ayni istasyonda kilit kuyrugu basarisiz: $e\n$st',
          );
        }
      }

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
      if (_activeRental != null) {
        try {
          await RideTrackingService().resumeIfNeeded(_activeRental!.id);
        } catch (e) {
          debugPrint('[RentalService] Surus takibi devam ettirilemedi: $e');
        }
      }
      return _activeRental;
    } catch (_) {
      _activeRental = null;
      return null;
    }
  }

  /// Uygulama acilisi / giris sonrasi: sunucudan aktif kiralamayi bellege al.
  /// Aksi halde [activeRental] yalnizca bellekte kalir; uygulama kapatilinca kaybolur.
  Future<void> hydrateActiveRentalFromServer() async {
    final user = AuthService().currentUser;
    if (user == null) return;
    if (!SupabaseConfig.isConfigured) return;
    try {
      await getActiveRental(user.id);
    } catch (e, st) {
      debugPrint('[RentalService] hydrateActiveRentalFromServer: $e\n$st');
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
      try {
        await RideTrackingService().finalizeAndClear();
      } catch (_) {}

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

  // ─────────────────────────────────────────────
  // NFC ile otomatik kiralama bitisi dinleyici
  // ─────────────────────────────────────────────

  Timer? _completionPollTimer;
  void Function(RentalModel completedRental)? onRentalCompleted;

  /// Aktif kiralamanin sunucu tarafindan bitirilmesini dinle (NFC iade).
  /// Her [interval] suren periyodik poll ile kontrol eder.
  void startListeningForCompletion({Duration interval = const Duration(seconds: 5)}) {
    stopListeningForCompletion();
    _completionPollTimer = Timer.periodic(interval, (_) => _checkCompletion());
  }

  void stopListeningForCompletion() {
    _completionPollTimer?.cancel();
    _completionPollTimer = null;
  }

  Future<void> _checkCompletion() async {
    if (_activeRental == null) {
      stopListeningForCompletion();
      return;
    }

    try {
      final rentalId = _activeRental!.id;
      final response = await SupabaseConfig.client
          .from('rentals')
          .select()
          .eq('id', rentalId)
          .single();

      final status = response['status'] as String?;
      if (status == 'completed') {
        final completed = _rentalFromRpcJson(response);
        _activeRental = null;
        stopListeningForCompletion();

        try {
          await RideTrackingService().finalizeAndClear();
        } catch (_) {}

        onRentalCompleted?.call(completed);
      }
    } catch (e) {
      debugPrint('[RentalService] completionPoll: $e');
    }
  }
}
