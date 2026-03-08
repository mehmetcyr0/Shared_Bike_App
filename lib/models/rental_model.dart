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
    this.stationStartName,
    this.stationEndName,
    this.bikeQrCode,
  });

  bool get isActive => status == 'active';
  bool get isCompleted => status == 'completed';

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
    };
  }
}
