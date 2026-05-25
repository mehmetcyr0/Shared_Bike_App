import 'package:flutter/foundation.dart';

import '../config/supabase_config.dart';

/// Istasyon fiziksel kilidi (ESP32 step motor).
///
/// Burada **bisiklet veya slot kimligi yok**: kiralama baslangicinda ac, ayni istasyonda
/// iade + bitiste kapat talepleri uretilir. Ileride coklu park / NFC planlaniyor.
///
/// Backend: Supabase `station_queue_unlock` / `station_queue_lock` (ESP klasöründeki SQL).
class StationLockService {
  StationLockService._();
  static final StationLockService instance = StationLockService._();
  factory StationLockService() => instance;

  /// Kiralama başladığında çagrilir: ESP32'nin ankettiği kuyrukta bu istasyon için acılma istegi olusturur.
  Future<void> queueUnlockForStation(String stationId) async {
    try {
      await SupabaseConfig.client.rpc(
        'station_queue_unlock',
        params: {'p_station_id': stationId},
      );
      debugPrint('[StationLock] station_queue_unlock tamam: istasyon=$stationId');
    } catch (e, st) {
      debugPrint(
        '[StationLock] station_queue_unlock HATA (ESP acilmaz): $e\n'
        'SQL migration calisti mi? stations.id ESP STATION_ID ile ayni mi?\n$st',
      );
      rethrow;
    }
  }

  /// Kiralama ayni istasyonda bittiginde: kilidi kapatma istegi (ESP motor ters yon).
  Future<void> queueLockForStation(String stationId) async {
    try {
      await SupabaseConfig.client.rpc(
        'station_queue_lock',
        params: {'p_station_id': stationId},
      );
      debugPrint('[StationLock] station_queue_lock tamam: istasyon=$stationId');
    } catch (e, st) {
      debugPrint(
        '[StationLock] station_queue_lock HATA (ESP kapanmaz): $e\n'
        'SQL migration (pending_lock + station_queue_lock) uygulandi mi?\n$st',
      );
      rethrow;
    }
  }
}
