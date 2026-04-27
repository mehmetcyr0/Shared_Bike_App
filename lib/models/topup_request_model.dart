class TopupRequestModel {
  final String id;
  final String userId;
  final double amount;
  final String referenceCode;
  final String status; // pending, approved, rejected, cancelled
  final String? bankName;
  final String? note;
  final String? receiptPath;
  final String? rejectionReason;
  final DateTime createdAt;
  final DateTime? reviewedAt;

  TopupRequestModel({
    required this.id,
    required this.userId,
    required this.amount,
    required this.referenceCode,
    required this.status,
    required this.createdAt,
    this.bankName,
    this.note,
    this.receiptPath,
    this.rejectionReason,
    this.reviewedAt,
  });

  bool get isPending => status == 'pending';

  String get statusLabel {
    switch (status) {
      case 'pending':
        return 'Beklemede';
      case 'approved':
        return 'Onaylandı';
      case 'rejected':
        return 'Reddedildi';
      case 'cancelled':
        return 'İptal';
      default:
        return status;
    }
  }

  factory TopupRequestModel.fromJson(Map<String, dynamic> json) {
    return TopupRequestModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      amount: (json['amount'] as num).toDouble(),
      referenceCode: (json['reference_code'] as String?) ?? '-',
      status: (json['status'] as String?) ?? 'pending',
      bankName: json['bank_name'] as String?,
      note: json['note'] as String?,
      receiptPath: json['receipt_path'] as String?,
      rejectionReason: json['rejection_reason'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      reviewedAt: json['reviewed_at'] != null
          ? DateTime.parse(json['reviewed_at'] as String)
          : null,
    );
  }
}

