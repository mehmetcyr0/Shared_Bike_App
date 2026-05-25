class TrackPointModel {
  final int seq;
  final double lat;
  final double lng;
  final double? accuracyM;
  final double? speedMps;
  final DateTime recordedAt;

  TrackPointModel({
    required this.seq,
    required this.lat,
    required this.lng,
    this.accuracyM,
    this.speedMps,
    required this.recordedAt,
  });

  Map<String, dynamic> toRpcJson() {
    return {
      'seq': seq,
      'lat': lat,
      'lng': lng,
      if (accuracyM != null) 'accuracy_m': accuracyM,
      if (speedMps != null) 'speed_mps': speedMps,
      'recorded_at': recordedAt.toUtc().toIso8601String(),
    };
  }
}
