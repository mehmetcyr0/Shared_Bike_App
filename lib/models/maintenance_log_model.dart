class MaintenanceLogModel {
  final String id;
  final String bikeId;
  final String? description;
  final DateTime? maintenanceDate;
  final String? performedBy;

  MaintenanceLogModel({
    required this.id,
    required this.bikeId,
    this.description,
    this.maintenanceDate,
    this.performedBy,
  });

  factory MaintenanceLogModel.fromJson(Map<String, dynamic> json) {
    return MaintenanceLogModel(
      id: json['id'] as String,
      bikeId: json['bike_id'] as String,
      description: json['description'] as String?,
      maintenanceDate: json['maintenance_date'] != null
          ? DateTime.parse(json['maintenance_date'] as String)
          : null,
      performedBy: json['performed_by'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'bike_id': bikeId,
      'description': description,
      'maintenance_date': maintenanceDate?.toIso8601String(),
      'performed_by': performedBy,
    };
  }
}
