class BikeModel {
  final String id;
  final String qrCode;
  final String? nfcUid;
  final String? stationId;
  final int? slotNumber;
  final bool isActive;
  final bool isReserved;
  final DateTime? createdAt;

  BikeModel({
    required this.id,
    required this.qrCode,
    this.nfcUid,
    this.stationId,
    this.slotNumber,
    this.isActive = true,
    this.isReserved = false,
    this.createdAt,
  });

  /// Kiralanabilir (aktif ve rezerve degil). Istasyon ekraninda liste icin kullanilir.
  bool get isRentable => isActive && !isReserved;

  /// QR / genel: istasyonda oldugunu DB'de station_id ile biliyorsak.
  bool get isAvailable => isRentable && stationId != null;

  bool get isInUse => isActive && stationId == null;

  /// RPC veya tabloda station_id bos geldiyse, liste/detay baglaminda doldur.
  BikeModel withStationContext(String stationId) {
    if (this.stationId != null && this.stationId == stationId) return this;
    if (this.stationId != null) return this;
    return copyWith(stationId: stationId);
  }

  BikeModel copyWith({
    String? id,
    String? qrCode,
    String? nfcUid,
    String? stationId,
    int? slotNumber,
    bool? isActive,
    bool? isReserved,
    DateTime? createdAt,
  }) {
    return BikeModel(
      id: id ?? this.id,
      qrCode: qrCode ?? this.qrCode,
      nfcUid: nfcUid ?? this.nfcUid,
      stationId: stationId ?? this.stationId,
      slotNumber: slotNumber ?? this.slotNumber,
      isActive: isActive ?? this.isActive,
      isReserved: isReserved ?? this.isReserved,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  static bool _parseBool(dynamic value, {bool defaultValue = false}) {
    if (value == null) return defaultValue;
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      return normalized == 'true' || normalized == '1' || normalized == 't';
    }
    return defaultValue;
  }

  static int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  static String? _parseOptionalString(dynamic value) {
    if (value == null) return null;
    final s = value.toString().trim();
    return s.isEmpty ? null : s;
  }

  factory BikeModel.fromJson(Map<String, dynamic> json) {
    final qrValue = json['qr_code'] ?? json['qrCode'];
    if (qrValue == null) {
      throw Exception('Bisiklet verisinde qr_code bulunamadi');
    }

    final idRaw = json['id'];
    final idStr = idRaw?.toString();
    if (idStr == null || idStr.isEmpty) {
      throw Exception('Bisiklet verisinde id bulunamadi');
    }

    return BikeModel(
      id: idStr,
      qrCode: qrValue.toString(),
      nfcUid: _parseOptionalString(json['nfc_uid'] ?? json['nfcUid']),
      stationId: _parseOptionalString(
        json['station_id'] ??
            json['stationId'] ??
            json['current_station_id'] ??
            json['currentStationId'] ??
            json['parked_station_id'] ??
            json['dock_station_id'],
      ),
      slotNumber: _parseInt(json['slot_number'] ?? json['slotNumber']),
      isActive: _parseBool(json['is_active'] ?? json['isActive'], defaultValue: true),
      isReserved: _parseBool(json['is_reserved'] ?? json['isReserved']),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'qr_code': qrCode,
      'nfc_uid': nfcUid,
      'station_id': stationId,
      'slot_number': slotNumber,
      'is_active': isActive,
      'is_reserved': isReserved,
      'created_at': createdAt?.toIso8601String(),
    };
  }
}
