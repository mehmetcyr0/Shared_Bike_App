class StationModel {
  final String id;
  final String name;
  final String? address;
  final double latitude;
  final double longitude;
  final int totalSlots;
  final String iotDeviceId;
  final String iotStatus;
  final DateTime? lastHeartbeat;
  final DateTime? createdAt;

  /// Dinamik olarak hesaplanir: istasyondaki musait bisiklet sayisi
  int availableBikes;

  StationModel({
    required this.id,
    required this.name,
    this.address,
    required this.latitude,
    required this.longitude,
    required this.totalSlots,
    required this.iotDeviceId,
    this.iotStatus = 'offline',
    this.lastHeartbeat,
    this.createdAt,
    this.availableBikes = 0,
  });

  bool get isOnline => iotStatus == 'online';

  int get emptySlots => totalSlots - availableBikes;

  factory StationModel.fromJson(Map<String, dynamic> json) {
    return StationModel(
      id: json['id'] as String,
      name: json['name'] as String,
      address: json['address'] as String?,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      totalSlots: (json['total_slots'] as num?)?.toInt() ?? 0,
      iotDeviceId: json['iot_device_id'] as String? ?? '',
      iotStatus: json['iot_status'] as String? ?? 'offline',
      lastHeartbeat: json['last_heartbeat'] != null
          ? DateTime.tryParse(json['last_heartbeat'].toString())
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      availableBikes: (json['available_bikes'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'total_slots': totalSlots,
      'iot_device_id': iotDeviceId,
      'iot_status': iotStatus,
      'last_heartbeat': lastHeartbeat?.toIso8601String(),
      'created_at': createdAt?.toIso8601String(),
    };
  }
}
