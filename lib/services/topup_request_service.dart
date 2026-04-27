import '../config/supabase_config.dart';
import '../models/topup_request_model.dart';
import 'app_config_service.dart';

class TopupRequestService {
  static final TopupRequestService _instance = TopupRequestService._internal();
  factory TopupRequestService() => _instance;
  TopupRequestService._internal();

  Future<TopupRequestModel> createRequest({
    required String userId,
    required double amount,
    required String referenceCode,
    String? bankName,
    String? note,
  }) async {
    if (amount <= 0) {
      throw Exception('Geçersiz tutar');
    }

    final settings = await AppConfigService().getSettings();
    if (amount < settings.minTopUp) {
      throw Exception(
          'Minimum ${settings.minTopUp.toStringAsFixed(0)} TL yüklenebilir');
    }
    if (amount > settings.maxTopUp) {
      throw Exception(
          'Maksimum ${settings.maxTopUp.toStringAsFixed(0)} TL yüklenebilir');
    }

    try {
      final res = await SupabaseConfig.client.rpc(
        'create_topup_request',
        params: {
          'p_amount': amount,
          'p_reference_code': referenceCode,
          'p_bank_name': bankName,
          'p_note': note,
        },
      );

      return TopupRequestModel.fromJson(Map<String, dynamic>.from(res as Map));
    } catch (e) {
      throw Exception('Talep oluşturulamadı: ${e.toString()}');
    }
  }

  Future<List<TopupRequestModel>> listMyRequests(String userId) async {
    try {
      final res = await SupabaseConfig.client.rpc('list_my_topup_requests');
      final list = (res as List<dynamic>);
      return list
          .map((e) => TopupRequestModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (e) {
      throw Exception('Talepler alınamadı: ${e.toString()}');
    }
  }

  Future<void> cancelRequest({
    required String requestId,
    required String userId,
  }) async {
    try {
      await SupabaseConfig.client.rpc(
        'cancel_my_topup_request',
        params: {'p_request_id': requestId},
      );
    } catch (e) {
      throw Exception('Talep iptal edilemedi: ${e.toString()}');
    }
  }
}

