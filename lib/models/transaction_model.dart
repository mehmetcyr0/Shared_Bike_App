class TransactionModel {
  final String id;
  final String userId;
  final String? rentalId;
  final double amount;
  final String type; // payment, topup, refund
  final String? description;
  final DateTime? createdAt;

  TransactionModel({
    required this.id,
    required this.userId,
    this.rentalId,
    required this.amount,
    required this.type,
    this.description,
    this.createdAt,
  });

  bool get isTopUp => type == 'topup';
  bool get isPayment => type == 'payment';
  bool get isRefund => type == 'refund';

  String get typeLabel {
    switch (type) {
      case 'topup':
        return 'Bakiye Yükleme';
      case 'payment':
        return 'Ödeme';
      case 'refund':
        return 'İade';
      default:
        return type;
    }
  }

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      rentalId: json['rental_id'] as String?,
      amount: (json['amount'] as num).toDouble(),
      type: json['type'] as String,
      description: json['description'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'rental_id': rentalId,
      'amount': amount,
      'type': type,
      'description': description,
      'created_at': createdAt?.toIso8601String(),
    };
  }
}
