class RentalModel {
  final String id;
  final String userId;
  final String bikeId;
  final String stationStartId;
  final String? stationEndId;
  final DateTime startTime;
  final DateTime? endTime;
  final String status; // active, completed, cancelled
  final double? totalPrice;
  final double? distanceMeters;
  final String trackStatus;
  final String? routePolyline;

  // Iliskisel veriler (join sonucu)
  final String? stationStartName;
  final String? stationEndName;
  final String? bikeQrCode;

  RentalModel({
    required this.id,
    required this.userId,
    required this.bikeId,
    required this.stationStartId,
    this.stationEndId,
    required this.startTime,
    this.endTime,
    this.status = 'active',
    this.totalPrice,
    this.distanceMeters,
    this.trackStatus = 'none',
    this.routePolyline,
    this.stationStartName,
    this.stationEndName,
    this.bikeQrCode,
  });

  bool get isActive => status == 'active';
  bool get isCompleted => status == 'completed';
  bool get hasTrack => trackStatus == 'completed' && (distanceMeters ?? 0) > 0;

  String get distanceFormatted {
    final m = distanceMeters;
    if (m == null || m <= 0) return '—';
    if (m < 1000) return '${m.round()} m';
    return '${(m / 1000).toStringAsFixed(2)} km';
  }

  Duration get duration {
    final end = endTime ?? DateTime.now();
    return end.difference(startTime);
  }

  String get durationFormatted {
    final d = duration;
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60);
    if (hours > 0) {
      return '${hours}sa ${minutes}dk';
    }
    return '${minutes}dk';
  }

  RentalModel copyWith({
    double? distanceMeters,
    String? trackStatus,
    String? routePolyline,
    DateTime? endTime,
    String? status,
    double? totalPrice,
    String? stationEndId,
    String? stationEndName,
  }) {
    return RentalModel(
      id: id,
      userId: userId,
      bikeId: bikeId,
      stationStartId: stationStartId,
      stationEndId: stationEndId ?? this.stationEndId,
      startTime: startTime,
      endTime: endTime ?? this.endTime,
      status: status ?? this.status,
      totalPrice: totalPrice ?? this.totalPrice,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      trackStatus: trackStatus ?? this.trackStatus,
      routePolyline: routePolyline ?? this.routePolyline,
      stationStartName: stationStartName,
      stationEndName: stationEndName ?? this.stationEndName,
      bikeQrCode: bikeQrCode,
    );
  }

  factory RentalModel.fromJson(Map<String, dynamic> json) {
    return RentalModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      bikeId: json['bike_id'] as String,
      stationStartId: json['station_start_id'] as String,
      stationEndId: json['station_end_id'] as String?,
      startTime: DateTime.parse(json['start_time'] as String),
      endTime: json['end_time'] != null
          ? DateTime.parse(json['end_time'] as String)
          : null,
      status: json['status'] as String? ?? 'active',
      totalPrice: json['total_price'] != null
          ? (json['total_price'] as num).toDouble()
          : null,
      distanceMeters: json['distance_meters'] != null
          ? (json['distance_meters'] as num).toDouble()
          : null,
      trackStatus: json['track_status'] as String? ?? 'none',
      routePolyline: json['route_polyline'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'bike_id': bikeId,
      'station_start_id': stationStartId,
      'station_end_id': stationEndId,
      'start_time': startTime.toIso8601String(),
      'end_time': endTime?.toIso8601String(),
      'status': status,
      'total_price': totalPrice,
      'distance_meters': distanceMeters,
      'track_status': trackStatus,
      'route_polyline': routePolyline,
    };
  }
}
