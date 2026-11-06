import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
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

  /// Uygulama acilirken SharedPreferences'dan oturumu geri yukle;
  /// Supabase Auth oturumu ile eslestir (uyusmazsa yerel oturumu temizle).
  Future<void> restoreSession() async {
    if (_sessionRestored) return;
    _sessionRestored = true;
    try {
      final prefs = await _prefsAsync;
      final json = prefs.getString(_storageKeySession);
      if (json == null || json.isEmpty) return;
      final map = jsonDecode(json) as Map<String, dynamic>;
      _currentUser = _userFromStoredMap(map);
      if (_currentUser == null) return;

      await _syncWithSupabaseAuth();
    } catch (e) {
      debugPrint('restoreSession hata: $e');
      final prefs = await _prefsAsync;
      await prefs.remove(_storageKeySession);
      _currentUser = null;
    }
  }

  /// RPC cagrilari icin gecerli kullanici id (JWT oncelikli).
  String? get authenticatedUserId {
    final authId = SupabaseConfig.client.auth.currentUser?.id;
    if (authId != null) return authId;
    return _currentUser?.id;
  }

  /// Supabase JWT ile yerel profil uyumlu mu?
  bool get hasValidSupabaseSession =>
      SupabaseConfig.client.auth.currentUser != null &&
      _currentUser != null &&
      SupabaseConfig.client.auth.currentUser!.id == _currentUser!.id;

  Future<void> _syncWithSupabaseAuth() async {
    final authUser = SupabaseConfig.client.auth.currentUser;
    if (authUser == null) {
      debugPrint('Supabase oturumu yok — yerel oturum temizleniyor');
      await _clearSession();
      _currentUser = null;
      return;
    }

    if (_currentUser!.id != authUser.id) {
      debugPrint('Profil/JWT id uyusmazligi — profil RPC ile yenileniyor');
      try {
        final response = await SupabaseConfig.client.rpc(
          'get_user_profile_for_auth',
        );
        if (response == null) {
          await _clearSession();
          _currentUser = null;
          await SupabaseConfig.client.auth.signOut();
          return;
        }
        _currentUser = UserModel.fromJson(
          normalizeUserJson(response as Map<String, dynamic>),
        );
        await _saveSession(_currentUser!);
      } catch (e) {
        debugPrint('_syncWithSupabaseAuth hata: $e');
        await _clearSession();
        _currentUser = null;
      }
    }

    if (_currentUser != null) {
      _authController.add(_currentUser);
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

  /// RPC'den gelen JSON'da id/created_at tipini UserModel.fromJson icin normalize et (disaridan da kullanilabilir)
  static Map<String, dynamic> normalizeUserJson(Map<String, dynamic> json) {
    final out = Map<String, dynamic>.from(json);
    if (out['id'] != null) out['id'] = out['id'].toString();
    if (out['created_at'] != null) {
      final v = out['created_at'];
      out['created_at'] = v is String ? v : v?.toString();
    }
    return out;
  }

  /// Auth (get_user_profile_for_auth) RPC sonucu ile yerel oturumu kur; sifre sifirlama sonrasi kullanilir
  Future<void> setUserFromAuthJson(Map<String, dynamic> json) async {
    _currentUser = UserModel.fromJson(normalizeUserJson(json));
    await _saveSession(_currentUser!);
    _authController.add(_currentUser);
  }

  /// Giris: once Supabase Auth (signInWithPassword), yoksa legacy login_user RPC
  Future<UserModel> login(String email, String password) async {
    if (email.isEmpty || password.isEmpty) {
      throw Exception('E-posta ve şifre boş bırakılamaz');
    }

    if (password.length < 6) {
      throw Exception('Şifre en az 6 karakter olmalıdır');
    }

    final normalizedEmail = email.trim().toLowerCase();

    // Supabase Auth ile giriş (zorunlu)
    try {
      await SupabaseConfig.client.auth.signInWithPassword(
        email: normalizedEmail,
        password: password,
      );
    } on AuthException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception('Giriş sırasında hata: ${e.toString()}');
    }

    // Auth oturumu açıldı; public.users profilini getir
    try {
      final response = await SupabaseConfig.client.rpc(
        'get_user_profile_for_auth',
      );

      if (response == null) {
        await SupabaseConfig.client.auth.signOut();
        throw Exception(
          'Giriş yapıldı ancak profil bulunamadı. '
          'Supabase Database > public.users tablosunda bu e-posta için kayıt olduğundan emin olun '
          '(demo seed ile ekli olabilir).',
        );
      }

      _currentUser = UserModel.fromJson(
        normalizeUserJson(response as Map<String, dynamic>),
      );
      await _saveSession(_currentUser!);
      _authController.add(_currentUser);
      return _currentUser!;
    } catch (e) {
      // RPC veya profil parse hatası
      throw Exception('Profil alınamadı: ${e.toString()}');
    }
  }

  /// Kayit: Supabase Auth signUp + public.users trigger ile eslesir; şifremi unuttum e-postasi calisir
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

    final normalizedEmail = email.trim().toLowerCase();

    try {
      final res = await SupabaseConfig.client.auth.signUp(
        email: normalizedEmail,
        password: password,
        data: {
          'full_name': fullName.trim(),
          'phone': phone?.trim() ?? '',
        },
      );

      if (res.user == null) {
        throw Exception('Kayıt başarısız');
      }

      // E-posta onayi aciksa oturum gelmeyebilir
      if (res.session == null) {
        throw Exception(
          'Kayıt oluşturuldu. E-posta adresinize gelen onay linkine tıklayıp giriş yapın.',
        );
      }

      final response = await SupabaseConfig.client.rpc(
        'get_user_profile_for_auth',
      );

      if (response == null) {
        await SupabaseConfig.client.auth.signOut();
        // Trigger calismadi veya bu e-posta public.users'da baska id ile var
        throw Exception(
          'Profil oluşturulamadı. Supabase SQL Editor\'da handle_new_auth_user trigger\'ını çalıştırdığınızdan emin olun. '
          'Eğer bu e-posta zaten eski kayıtla varsa, giriş yapın.',
        );
      }

      _currentUser = UserModel.fromJson(
        normalizeUserJson(response as Map<String, dynamic>),
      );
      await _saveSession(_currentUser!);
      _authController.add(_currentUser);
      return _currentUser!;
    } on AuthException catch (e) {
      debugPrint('Auth signUp hatası: ${e.message}');
      if (e.message.contains('already registered') ||
          e.message.contains('already exists')) {
        throw Exception('Bu e-posta adresi zaten kayıtlı. Giriş yapın.');
      }
      if (e.message.contains('disabled') || e.message.contains('not allowed')) {
        throw Exception(
          'E-posta ile kayıt kapalı. Supabase: Authentication > Providers > Email > Enable signup.',
        );
      }
      throw Exception('Kayıt hatası: ${e.message}');
    } catch (e) {
      debugPrint('register hatası: $e');
      if (e.toString().contains('zaten kayıtlı') ||
          e.toString().contains('already registered')) {
        rethrow;
      }
      throw Exception('Kayıt sırasında bir hata oluştu: ${e.toString()}');
    }
  }

  /// Cikis yap (yerel oturum + Supabase Auth)
  Future<void> logout() async {
    try {
      await SupabaseConfig.client.auth.signOut();
    } catch (_) {}
    await _clearSession();
    _currentUser = null;
    _authController.add(null);
  }

  /// Profil guncelle (RPC ile; session kalici kaydedilir)
  Future<UserModel> updateProfile({
    String? fullName,
    String? phone,
  }) async {
    if (_currentUser == null) throw Exception('Oturum açık değil');

    try {
      final response = await SupabaseConfig.client.rpc(
        'update_user_profile',
        params: {
          'p_user_id': _currentUser!.id,
          'p_full_name': fullName?.trim(),
          'p_phone': phone?.trim(),
        },
      );

      if (response == null) throw Exception('Profil guncellenemedi');

      _currentUser = UserModel.fromJson(response as Map<String, dynamic>);
      await _saveSession(_currentUser!);
      _authController.add(_currentUser);
      return _currentUser!;
    } catch (e) {
      throw Exception('Profil güncellenirken hata oluştu: ${e.toString()}');
    }
  }

  /// Sifre sifirlama istegi - Supabase Auth resetPasswordForEmail
  /// E-posta gonderimi Supabase tarafindan yapilir. Kullanici auth.users'da kayitli olmali.
  /// Supabase Dashboard: Authentication > URL Configuration > Redirect URLs'e uygulama deep link ekleyin (ornek: binelim://auth/callback)
  Future<void> requestPasswordReset(String email) async {
    if (email.isEmpty || !email.contains('@')) {
      throw Exception('Geçerli bir e-posta adresi giriniz');
    }

    try {
      await SupabaseConfig.client.auth.resetPasswordForEmail(
        email.trim().toLowerCase(),
        redirectTo: 'binelim://auth/callback',
      );
    } catch (e) {
      debugPrint('requestPasswordReset hata: $e');
      rethrow;
    }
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
