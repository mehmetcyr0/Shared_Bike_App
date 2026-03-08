import '../models/station_model.dart';
import '../models/bike_model.dart';
import '../config/supabase_config.dart';

/// Istasyon ve bisiklet servisi - Gercek Supabase RPC implementasyonu
class StationService {
  static final StationService _instance = StationService._internal();
  factory StationService() => _instance;
  StationService._internal();

  List<StationModel> _cachedStations = [];
  DateTime? _lastFetch;
  static const _cacheDuration = Duration(minutes: 2);

  /// Tum istasyonlari getir (bisiklet sayilari ile)
  Future<List<StationModel>> getAllStations({bool forceRefresh = false}) async {
    // Cache kontrolu
    if (!forceRefresh &&
        _cachedStations.isNotEmpty &&
        _lastFetch != null &&
        DateTime.now().difference(_lastFetch!) < _cacheDuration) {
      return _cachedStations;
    }

    try {
      final response = await SupabaseConfig.client.rpc('get_stations_with_bikes');

      if (response == null) {
        return [];
      }

      final List<dynamic> data = response as List<dynamic>;
      _cachedStations = data.map((json) {
        final map = json as Map<String, dynamic>;
        return StationModel(
          id: map['id'] as String,
          name: map['name'] as String,
          address: map['address'] as String? ?? '',
          latitude: (map['latitude'] as num).toDouble(),
          longitude: (map['longitude'] as num).toDouble(),
          totalSlots: (map['total_slots'] as num?)?.toInt() ?? 10,
          iotDeviceId: map['iot_device_id'] as String? ?? '',
          iotStatus: map['iot_status'] as String? ?? 'offline',
          lastHeartbeat: map['last_heartbeat'] != null
              ? DateTime.parse(map['last_heartbeat'] as String)
              : null,
          availableBikes: (map['available_bikes'] as num?)?.toInt() ?? 0,
        );
      }).toList();

      _lastFetch = DateTime.now();
      return _cachedStations;
    } catch (e) {
      throw Exception('İstasyonlar yüklenirken hata oluştu: ${e.toString()}');
    }
  }

  /// Tek istasyon getir
  Future<StationModel?> getStation(String stationId) async {
    try {
      // Oncelikle cache'den bak
      final cached = _cachedStations.where((s) => s.id == stationId).firstOrNull;
      if (cached != null) return cached;

      // Cache'de yoksa veritabanindan cek
      final response = await SupabaseConfig.client
          .from('stations')
          .select()
          .eq('id', stationId)
          .maybeSingle();

      if (response == null) return null;

      final station = StationModel.fromJson(response);

      // Bisiklet sayisini hesapla
      final bikeCount = await SupabaseConfig.client
          .from('bikes')
          .select('id')
          .eq('station_id', stationId)
          .eq('is_active', true)
          .eq('is_reserved', false);

      station.availableBikes = (bikeCount as List).length;

      return station;
    } catch (e) {
      throw Exception('İstasyon bilgisi alınamadı: ${e.toString()}');
    }
  }

  /// Istasyondaki bisikletleri getir
  Future<List<BikeModel>> getBikesAtStation(String stationId) async {
    try {
      final response = await SupabaseConfig.client.rpc(
        'get_bikes_at_station',
        params: {'p_station_id': stationId},
      );

      if (response == null) {
        return [];
      }

      final List<dynamic> data = response as List<dynamic>;
      return data.map((json) => BikeModel.fromJson(json as Map<String, dynamic>)).toList();
    } catch (e) {
      throw Exception('Bisikletler yüklenirken hata oluştu: ${e.toString()}');
    }
  }

  /// QR kodundan bisiklet bul
  Future<BikeModel?> findBikeByQr(String qrCode) async {
    if (qrCode.isEmpty) return null;

    try {
      final response = await SupabaseConfig.client.rpc(
        'find_bike_by_qr',
        params: {'p_qr_code': qrCode.trim().toUpperCase()},
      );

      if (response == null) return null;

      return BikeModel.fromJson(response as Map<String, dynamic>);
    } catch (e) {
      throw Exception('Bisiklet aranırken hata oluştu: ${e.toString()}');
    }
  }

  /// Yakin istasyonlari bul (mesafeye gore)
  Future<List<StationModel>> getNearbyStations(
    double latitude,
    double longitude, {
    double radiusKm = 5.0,
  }) async {
    final stations = await getAllStations();

    // Basit mesafe hesaplama (Haversine yerine yaklasik)
    return stations.where((station) {
      final latDiff = (station.latitude - latitude).abs();
      final lonDiff = (station.longitude - longitude).abs();
      // Yaklasik 1 derece = 111 km
      final distanceKm = ((latDiff * latDiff + lonDiff * lonDiff) * 111 * 111);
      return distanceKm <= radiusKm * radiusKm;
    }).toList()
      ..sort((a, b) {
        final distA = _calculateDistance(latitude, longitude, a.latitude, a.longitude);
        final distB = _calculateDistance(latitude, longitude, b.latitude, b.longitude);
        return distA.compareTo(distB);
      });
  }

  /// Musait bisikleti olan istasyonlari getir
  Future<List<StationModel>> getStationsWithAvailableBikes() async {
    final stations = await getAllStations();
    return stations.where((s) => s.availableBikes > 0 && s.isOnline).toList();
  }

  /// Bos slotu olan istasyonlari getir
  Future<List<StationModel>> getStationsWithEmptySlots() async {
    final stations = await getAllStations();
    return stations.where((s) => s.emptySlots > 0 && s.isOnline).toList();
  }

  /// Cache'i temizle
  void clearCache() {
    _cachedStations = [];
    _lastFetch = null;
  }

  /// Basit mesafe hesaplama
  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    final latDiff = lat2 - lat1;
    final lonDiff = lon2 - lon1;
    return (latDiff * latDiff + lonDiff * lonDiff);
  }
}
