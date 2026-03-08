import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../config/supabase_config.dart';

const _storageKeySession = 'binelim_user_session';

/// Auth servisi - SharedPreferences ile oturum kalici
class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  SharedPreferences? _prefs;

  UserModel? _currentUser;
  final _authController = StreamController<UserModel?>.broadcast();
  bool _sessionRestored = false;

  UserModel? get currentUser => _currentUser;
  Stream<UserModel?> get authStateChanges => _authController.stream;
  bool get isLoggedIn => _currentUser != null;

  Future<SharedPreferences> get _prefsAsync =>
      _prefs != null ? Future.value(_prefs!) : SharedPreferences.getInstance().then((p) {
        _prefs = p;
        return p;
      });

  /// Uygulama acilirken SharedPreferences'dan oturumu geri yukle
  Future<void> restoreSession() async {
    if (_sessionRestored) return;
    _sessionRestored = true;
    try {
      final prefs = await _prefsAsync;
      final json = prefs.getString(_storageKeySession);
      if (json == null || json.isEmpty) return;
      final map = jsonDecode(json) as Map<String, dynamic>;
      _currentUser = _userFromStoredMap(map);
      if (_currentUser != null) {
        _authController.add(_currentUser);
      }
    } catch (e) {
      debugPrint('restoreSession hata: $e');
      final prefs = await _prefsAsync;
      await prefs.remove(_storageKeySession);
    }
  }

  /// Secure storage'dan okunan map'i UserModel'e cevir (tip esnek)
  static UserModel? _userFromStoredMap(Map<String, dynamic> map) {
    try {
      final id = map['id'];
      final email = map['email'];
      if (id == null || email == null) return null;
      return UserModel(
        id: id.toString(),
        email: email.toString(),
        fullName: map['full_name']?.toString(),
        phone: map['phone']?.toString(),
        isAdmin: map['is_admin'] == true || map['is_admin'] == 1,
        createdAt: map['created_at'] != null
            ? DateTime.tryParse(map['created_at'].toString())
            : null,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveSession(UserModel user) async {
    try {
      final prefs = await _prefsAsync;
      await prefs.setString(_storageKeySession, jsonEncode(user.toJson()));
    } catch (e) {
      debugPrint('_saveSession hata: $e');
    }
  }

  Future<void> _clearSession() async {
    final prefs = await _prefsAsync;
    await prefs.remove(_storageKeySession);
  }

  /// Supabase RPC ile giris
  Future<UserModel> login(String email, String password) async {
    if (email.isEmpty || password.isEmpty) {
      throw Exception('E-posta ve şifre boş bırakılamaz');
    }

    if (password.length < 6) {
      throw Exception('Şifre en az 6 karakter olmalıdır');
    }

    try {
      final response = await SupabaseConfig.client.rpc(
        'login_user',
        params: {
          'p_email': email.trim().toLowerCase(),
          'p_password': password,
        },
      );

      if (response == null) {
        throw Exception('E-posta veya şifre hatalı');
      }

      _currentUser = UserModel.fromJson(response as Map<String, dynamic>);
      await _saveSession(_currentUser!);
      _authController.add(_currentUser);
      return _currentUser!;
    } catch (e) {
      if (e.toString().contains('E-posta veya şifre hatalı')) {
        throw Exception('E-posta veya şifre hatalı');
      }
      throw Exception('Giriş sırasında bir hata oluştu: ${e.toString()}');
    }
  }

  /// Supabase RPC ile kayit
  Future<UserModel> register({
    required String email,
    required String password,
    required String fullName,
    String? phone,
  }) async {
    if (email.isEmpty || password.isEmpty || fullName.isEmpty) {
      throw Exception('Tüm zorunlu alanlar doldurulmalıdır');
    }

    if (password.length < 6) {
      throw Exception('Şifre en az 6 karakter olmalıdır');
    }

    if (!email.contains('@')) {
      throw Exception('Geçerli bir e-posta adresi giriniz');
    }

    try {
      final response = await SupabaseConfig.client.rpc(
        'register_user',
        params: {
          'p_email': email.trim().toLowerCase(),
          'p_password': password,
          'p_full_name': fullName.trim(),
          'p_phone': phone?.trim(),
        },
      );

      if (response == null) {
        throw Exception('Kayıt başarısız');
      }

      _currentUser = UserModel.fromJson(response as Map<String, dynamic>);
      await _saveSession(_currentUser!);
      _authController.add(_currentUser);
      return _currentUser!;
    } catch (e) {
      if (e.toString().contains('zaten kayıtlı')) {
        throw Exception('Bu e-posta adresi zaten kayıtlı');
      }
      throw Exception('Kayıt sırasında bir hata oluştu: ${e.toString()}');
    }
  }

  /// Cikis yap
  Future<void> logout() async {
    await _clearSession();
    _currentUser = null;
    _authController.add(null);
  }

  /// Profil guncelle
  Future<UserModel> updateProfile({
    String? fullName,
    String? phone,
  }) async {
    if (_currentUser == null) throw Exception('Oturum açık değil');

    try {
      await SupabaseConfig.client
          .from('users')
          .update({
            if (fullName != null) 'full_name': fullName.trim(),
            if (phone != null) 'phone': phone.trim(),
          })
          .eq('id', _currentUser!.id);

      _currentUser = _currentUser!.copyWith(
        fullName: fullName ?? _currentUser!.fullName,
        phone: phone ?? _currentUser!.phone,
      );

      _authController.add(_currentUser);
      return _currentUser!;
    } catch (e) {
      throw Exception('Profil güncellenirken hata oluştu: ${e.toString()}');
    }
  }

  /// Sifre sifirlama istegi
  Future<void> requestPasswordReset(String email) async {
    if (email.isEmpty || !email.contains('@')) {
      throw Exception('Geçerli bir e-posta adresi giriniz');
    }

    // Not: Bu ozellik icin Supabase Auth veya ozel bir email servisi gerekli
    // Simdilik sadece basarili mesaji donuyoruz
    await Future.delayed(const Duration(milliseconds: 500));
  }

  /// Kullanici bilgilerini yeniden yukle
  Future<void> refreshUser() async {
    if (_currentUser == null) return;

    try {
      final response = await SupabaseConfig.client
          .from('users')
          .select()
          .eq('id', _currentUser!.id)
          .single();

      _currentUser = UserModel.fromJson(response);
      _authController.add(_currentUser);
    } catch (e) {
      // Sessizce basarisiz ol
    }
  }

  /// Kullaniciyi manuel olarak ayarla (test amacli)
  void setUser(UserModel user) {
    _currentUser = user;
    _authController.add(_currentUser);
  }

  void dispose() {
    _authController.close();
  }
}
