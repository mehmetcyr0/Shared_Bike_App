import 'dart:convert';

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

    Object? rpcErr;
    try {
      _cachedStations = await _fetchStationsFromRpc();
      _lastFetch = DateTime.now();
      return _cachedStations;
    } catch (e) {
      rpcErr = e;
    }

    try {
      _cachedStations = await _fetchStationsFromTable();
      _lastFetch = DateTime.now();
      return _cachedStations;
    } catch (tableErr) {
      throw Exception(
        'İstasyonlar yüklenirken hata oluştu: $rpcErr | yedek: $tableErr',
      );
    }
  }

  Future<List<StationModel>> _fetchStationsFromRpc() async {
    final response = await SupabaseConfig.client.rpc('get_stations_with_bikes');
    if (response == null) return [];

    final List<dynamic> data;
    if (response is List) {
      data = response;
    } else if (response is String) {
      final decoded = jsonDecode(response);
      data = decoded is List ? decoded : <dynamic>[];
    } else {
      data = <dynamic>[];
    }

    return data
        .map((json) => _stationFromMap(Map<String, dynamic>.from(json as Map)))
        .toList();
  }

  Future<List<StationModel>> _fetchStationsFromTable() async {
    final response = await SupabaseConfig.client
        .from('stations')
        .select()
        .order('name', ascending: true);

    final rows = response as List<dynamic>;
    return rows
        .map((e) => _stationFromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  StationModel _stationFromMap(Map<String, dynamic> map) {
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
          ? DateTime.tryParse(map['last_heartbeat'].toString())
          : null,
      availableBikes: (map['available_bikes'] as num?)?.toInt() ?? 0,
    );
  }

  /// Tek istasyon getir.
  ///
  /// Not: `stations` tablosuna dogrudan SELECT bazi projelerde RLS ile kapalidir
  /// (`permission denied for table stations`). Bu durumda [getAllStations] uzerinden
  /// `get_stations_with_bikes` RPC ile ayni veri alinir.
  Future<StationModel?> getStation(String stationId, {bool forceRefresh = false}) async {
    if (!forceRefresh) {
      final cached = _cachedStations.where((s) => s.id == stationId).toList();
      if (cached.isNotEmpty) return cached.first;
    }

    try {
      final response = await SupabaseConfig.client
          .from('stations')
          .select()
          .eq('id', stationId)
          .maybeSingle();

      if (response != null) {
        return StationModel.fromJson(Map<String, dynamic>.from(response));
      }
    } catch (_) {
      // RLS: authenticated/anon rolune stations SELECT kapali olabilir
    }

    try {
      final all = await getAllStations(forceRefresh: forceRefresh);
      final match = all.where((s) => s.id == stationId).toList();
      return match.isNotEmpty ? match.first : null;
    } catch (e) {
      throw Exception('İstasyon bilgisi alınamadı: ${e.toString()}');
    }
  }

  /// Istasyondaki bisikletleri getir
  Future<List<BikeModel>> getBikesAtStation(String stationId) async {
    List<BikeModel> mapRowsWithContext(List<dynamic> rows) {
      final out = <BikeModel>[];
      for (final raw in rows) {
        try {
          final map = Map<String, dynamic>.from(raw as Map);
          final bike = BikeModel.fromJson(map).withStationContext(stationId);
          if (bike.isRentable) out.add(bike);
        } catch (_) {
          // Tek satir hatali olsa digerlerini goster
        }
      }
      return out;
    }

    /// Tablo sütun adlari projede/Supabase'de farkli olabiliyor; sirayla dene.
    Future<List<BikeModel>> fetchFromTable() async {
      const columns = <String>[
        'station_id',
        'current_station_id',
        'parked_station_id',
        'dock_station_id',
      ];

      for (final col in columns) {
        try {
          dynamic tableResponse;
          try {
            tableResponse = await SupabaseConfig.client
                .from('bikes')
                .select()
                .eq(col, stationId)
                .eq('is_active', true)
                .order('slot_number', ascending: true);
          } catch (_) {
            // slot_number yoksa siralama olmadan dene
            tableResponse = await SupabaseConfig.client
                .from('bikes')
                .select()
                .eq(col, stationId)
                .eq('is_active', true);
          }

          final rows = tableResponse as List<dynamic>;
          if (rows.isNotEmpty) {
            return mapRowsWithContext(rows);
          }
        } catch (_) {
          // Bu sütun yok veya RLS; sonrakine gec
        }
      }

      // is_active filtresi farkli isimde olabilir veya tum satirlar pasif sayiliyor olabilir
      for (final col in columns) {
        try {
          final tableResponse = await SupabaseConfig.client
              .from('bikes')
              .select()
              .eq(col, stationId);
          final rows = tableResponse as List<dynamic>;
          if (rows.isNotEmpty) {
            return mapRowsWithContext(rows);
          }
        } catch (_) {}
      }

      return [];
    }

    try {
      final response = await SupabaseConfig.client.rpc(
        'get_bikes_at_station',
        params: {'p_station_id': stationId},
      );

      if (response == null) {
        return fetchFromTable();
      }

      final List<dynamic> data;
      if (response is List) {
        data = response;
      } else if (response is String) {
        final decoded = jsonDecode(response);
        data = decoded is List ? decoded : <dynamic>[];
      } else {
        data = <dynamic>[];
      }

      return mapRowsWithContext(data);
    } catch (e) {
      try {
        return await fetchFromTable();
      } catch (_) {
        throw Exception('Bisikletler yüklenirken hata oluştu: ${e.toString()}');
      }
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

      return BikeModel.fromJson(Map<String, dynamic>.from(response as Map));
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
