import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/supabase_config.dart';
import '../models/track_point_model.dart';
import '../utils/geo_utils.dart';
import '../utils/polyline_codec.dart';
import 'location_permission_service.dart';

const _distanceCalc = Distance();

/// Kiralama sirasinda telefon GPS ile rota ve mesafe takibi.
class RideTrackingService {
  static final RideTrackingService _instance = RideTrackingService._internal();
  factory RideTrackingService() => _instance;
  RideTrackingService._internal();

  static const _prefRentalId = 'ride_track_rental_id';
  static const _prefNextSeq = 'ride_track_next_seq';
  static const _prefPending = 'ride_track_pending_json';

  StreamSubscription<Position>? _sub;
  String? _rentalId;
  int _nextSeq = 0;
  final List<LatLng> _routePoints = [];
  final List<TrackPointModel> _pending = [];
  double _distanceM = 0;
  /// Son polyline / mesafe kaydına eklenen nokta (segment esigi icin).
  LatLng? _lastRecorded;
  /// Ardışık ham GPS ornekleri arasinda harita yonu (heading yokken).
  LatLng? _lastLiveSample;
  double? _lastBearingDeg;
  Timer? _flushTimer;

  String? get rentalId => _rentalId;
  double? get lastBearingDegrees => _lastBearingDeg;
  List<LatLng> get routePoints => List.unmodifiable(_routePoints);
  double get distanceMeters => _distanceM;
  bool get isTracking => _sub != null && _rentalId != null;

  /// [liveUser] her zaman dogruluk filtresinden gecen son GPS; rota
  /// noktalari daha seyrek (GeoUtils.minSegmentM) tutulabilir.
  void Function(
    double distanceM,
    List<LatLng> route,
    double? bearingDeg,
    LatLng liveUser,
  )? onUpdate;

  Future<bool> start({
    required String rentalId,
    String? userId,
  }) async {
    if (_rentalId == rentalId && isTracking) return true;

    final access = await LocationPermissionService().ensureForTracking();
    if (access != LocationAccessResult.granted) {
      debugPrint('[RideTracking] Konum izni yok: $access');
      return false;
    }

    final isResume = _rentalId == rentalId;
    if (!isResume) {
      await stop(flush: true);
      _rentalId = rentalId;
      _nextSeq = 0;
      _routePoints.clear();
      _pending.clear();
      _distanceM = 0;
      _lastRecorded = null;
      _lastLiveSample = null;
      _lastBearingDeg = null;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefRentalId, rentalId);
      await prefs.setInt(_prefNextSeq, 0);
      await prefs.remove(_prefPending);
    } else {
      _rentalId = rentalId;
    }

    if (!isResume) {
      try {
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.bestForNavigation,
            timeLimit: Duration(seconds: 20),
          ),
        );
        await _onPosition(pos, isFirst: true);
        await SupabaseConfig.client.rpc('start_rental_track', params: {
          'p_rental_id': rentalId,
          'p_lat': pos.latitude,
          'p_lng': pos.longitude,
        });
      } catch (e, st) {
        debugPrint('[RideTracking] start_rental_track: $e\n$st');
      }
    }

    _sub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 0,
      ),
    ).listen(
      (pos) => _onPosition(pos),
      onError: (e) => debugPrint('[RideTracking] stream: $e'),
    );

    _flushTimer = Timer.periodic(const Duration(seconds: 15), (_) => _flushPending());
    return true;
  }

  /// Uygulama yeniden acildiginda aktif kiralamaya baglan.
  Future<void> resumeIfNeeded(String rentalId) async {
    if (isTracking && _rentalId == rentalId) return;
    await start(rentalId: rentalId);
  }

  Future<void> _onPosition(Position pos, {bool isFirst = false}) async {
    if (_rentalId == null) return;

    final accuracy = pos.accuracy;
    if (!GeoUtils.shouldAcceptPoint(
      accuracyM: accuracy,
      speedMps: pos.speed >= 0 ? pos.speed : null,
    )) {
      return;
    }

    final point = LatLng(pos.latitude, pos.longitude);

    double? bearingDeg;
    if (pos.heading >= 0 &&
        pos.heading <= 360 &&
        pos.speed >= 0 &&
        pos.speed > 1.2) {
      bearingDeg = pos.heading;
    } else if (_lastLiveSample != null) {
      bearingDeg = _distanceCalc.bearing(_lastLiveSample!, point);
    } else if (_lastRecorded != null) {
      bearingDeg = _distanceCalc.bearing(_lastRecorded!, point);
    }
    _lastLiveSample = point;
    _lastBearingDeg = bearingDeg;

    var recordRoutePoint = _lastRecorded == null || isFirst;
    if (!recordRoutePoint && _lastRecorded != null) {
      final seg = GeoUtils.haversineMeters(_lastRecorded!, point);
      recordRoutePoint = seg >= GeoUtils.minSegmentM;
      if (recordRoutePoint) {
        _distanceM += seg;
      }
    }

    if (recordRoutePoint) {
      _lastRecorded = point;
      _routePoints.add(point);

      final tp = TrackPointModel(
        seq: _nextSeq++,
        lat: pos.latitude,
        lng: pos.longitude,
        accuracyM: accuracy,
        speedMps: pos.speed >= 0 ? pos.speed : null,
        recordedAt: pos.timestamp,
      );
      _pending.add(tp);

      if (_pending.length >= 8) {
        await _flushPending();
      }
    }

    onUpdate?.call(_distanceM, List.from(_routePoints), _lastBearingDeg, point);
  }

  Future<void> stop({bool flush = true}) async {
    _flushTimer?.cancel();
    _flushTimer = null;
    await _sub?.cancel();
    _sub = null;
    if (flush && _rentalId != null && _pending.isNotEmpty) {
      await _flushPending();
    }
  }

  Future<void> finalizeAndClear() async {
    final id = _rentalId;
    if (id == null) return;

    await stop(flush: true);

    final polyline = PolylineCodec.encode(_routePoints);
    final end = _routePoints.isNotEmpty ? _routePoints.last : null;

    try {
      await SupabaseConfig.client.rpc('finalize_rental_track', params: {
        'p_rental_id': id,
        'p_client_distance_m': _distanceM,
        if (polyline.isNotEmpty) 'p_route_polyline': polyline,
        if (end != null) 'p_end_lat': end.latitude,
        if (end != null) 'p_end_lng': end.longitude,
      });
    } catch (e, st) {
      debugPrint('[RideTracking] finalize: $e\n$st');
    }

    _rentalId = null;
    _routePoints.clear();
    _pending.clear();
    _distanceM = 0;
    _lastRecorded = null;
    _lastLiveSample = null;
    _lastBearingDeg = null;
    _nextSeq = 0;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefRentalId);
    await prefs.remove(_prefNextSeq);
    await prefs.remove(_prefPending);
  }

  Future<void> _flushPending() async {
    if (_rentalId == null || _pending.isEmpty) return;

    final batch = List<TrackPointModel>.from(_pending);
    _pending.clear();
    await _savePendingToPrefs();

    try {
      await SupabaseConfig.client.rpc('append_rental_track_points', params: {
        'p_rental_id': _rentalId,
        'p_points': batch.map((e) => e.toRpcJson()).toList(),
      });
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_prefNextSeq, _nextSeq);
      await prefs.remove(_prefPending);
    } catch (e, st) {
      debugPrint('[RideTracking] append: $e\n$st');
      _pending.insertAll(0, batch);
      await _savePendingToPrefs();
    }
  }

  Future<void> _savePendingToPrefs() async {
    if (_rentalId == null) return;
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_pending.map((e) => e.toRpcJson()).toList());
    await prefs.setString(_prefPending, encoded);
    await prefs.setInt(_prefNextSeq, _nextSeq);
  }

  /// Gecmis kiralama rotasi (polyline veya noktalar).
  static Future<Map<String, dynamic>?> fetchTrack(String rentalId) async {
    try {
      final res = await SupabaseConfig.client.rpc(
        'get_rental_track',
        params: {'p_rental_id': rentalId},
      );
      if (res == null) return null;
      return Map<String, dynamic>.from(res as Map);
    } catch (e) {
      debugPrint('[RideTracking] get_rental_track: $e');
      return null;
    }
  }

  static List<LatLng> pointsFromTrackJson(Map<String, dynamic> track) {
    final poly = track['route_polyline'] as String?;
    if (poly != null && poly.isNotEmpty) {
      return PolylineCodec.decode(poly);
    }
    final pts = track['points'];
    if (pts is List) {
      return pts
          .map((e) {
            final m = Map<String, dynamic>.from(e as Map);
            return LatLng(
              (m['lat'] as num).toDouble(),
              (m['lng'] as num).toDouble(),
            );
          })
          .toList();
    }
    return [];
  }
}
