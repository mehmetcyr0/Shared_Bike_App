class BikeModel {
  final String id;
  final String qrCode;
  final String? stationId;
  final int? slotNumber;
  final bool isActive;
  final bool isReserved;
  final DateTime? createdAt;

  BikeModel({
    required this.id,
    required this.qrCode,
    this.stationId,
    this.slotNumber,
    this.isActive = true,
    this.isReserved = false,
    this.createdAt,
  });

  bool get isAvailable => isActive && !isReserved && stationId != null;

  bool get isInUse => isActive && stationId == null;

  factory BikeModel.fromJson(Map<String, dynamic> json) {
    return BikeModel(
      id: json['id'] as String,
      qrCode: json['qr_code'] as String,
      stationId: json['station_id'] as String?,
      slotNumber: json['slot_number'] as int?,
      isActive: json['is_active'] as bool? ?? true,
      isReserved: json['is_reserved'] as bool? ?? false,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'qr_code': qrCode,
      'station_id': stationId,
      'slot_number': slotNumber,
      'is_active': isActive,
      'is_reserved': isReserved,
      'created_at': createdAt?.toIso8601String(),
    };
  }
}
