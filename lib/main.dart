import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'config/supabase_config.dart';
import 'services/auth_service.dart';
import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';
import 'screens/auth/reset_password_screen.dart';
import 'screens/auth/recovery_link_error_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Turkce tarih formatlamasi icin
  await initializeDateFormatting('tr_TR', null);

  // Supabase'i baslat
  try {
    debugPrint('Supabase başlatılıyor...');
    await SupabaseConfig.initialize();
    debugPrint('Supabase başarıyla başlatıldı.');
  } catch (e) {
    debugPrint('Supabase başlatma hatası: $e');
  }

  // Oturumu SharedPreferences'dan yukle (splash oncesi)
  await AuthService().restoreSession();

  // Deep link: Sifre sifirlama. PKCE ile link ?code=... (query) gelir; fragment kesilmesi sorunu olmaz.
  // Eski implicit link (#access_token=...) de desteklenir.
  bool openResetPassword = false;
  bool recoveryLinkWithoutToken = false;
  try {
    final appLinks = AppLinks();
    final uri = await appLinks.getInitialLink();
    final rawString = await appLinks.getInitialLinkString();
    final uriStr = uri?.toString() ?? '';
    String? linkToUse;
    if (rawString != null && rawString.startsWith('binelim://') &&
        rawString.length > uriStr.length && (rawString.contains('access_token') || rawString.contains('code='))) {
      linkToUse = rawString;
    } else if (uriStr.startsWith('binelim://')) {
      linkToUse = uriStr;
    }
    if (linkToUse != null && linkToUse.isNotEmpty) {
      debugPrint('Deep link alindi, uzunluk: ${linkToUse.length}');
      final parsed = Uri.parse(linkToUse);
      final code = parsed.queryParameters['code'];
      final type = parsed.queryParameters['type'] ?? (parsed.fragment.isNotEmpty ? Uri.splitQueryString(parsed.fragment)['type'] : null);

      if (code != null && code.isNotEmpty) {
        // PKCE: code query param ile oturum kur
        await SupabaseConfig.client.auth.exchangeCodeForSession(code);
        if (type == 'recovery') openResetPassword = true;
      } else if (linkToUse.contains('access_token') || linkToUse.contains('type=recovery')) {
        // Implicit (eski): fragment ile
        final uriForSession = linkToUse.contains('#') ? parsed : uri;
        if (uriForSession != null) {
          await SupabaseConfig.client.auth.getSessionFromUrl(uriForSession);
          if (linkToUse.contains('type=recovery') ||
              (uriForSession.fragment.isNotEmpty && uriForSession.fragment.contains('type=recovery'))) {
            openResetPassword = true;
          }
        }
      } else if (linkToUse.startsWith('binelim://auth')) {
        recoveryLinkWithoutToken = true;
      }
    }
  } catch (e) {
    debugPrint('Deep link isleme hatasi: $e');
  }

  // Konum izni harita acildiginda istenecek (activity context icin)

  // Durum cubugu stili
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  // Yalnizca dikey mod
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(BinelimApp(
    openResetPassword: openResetPassword,
    recoveryLinkWithoutToken: recoveryLinkWithoutToken,
  ));
}

class BinelimApp extends StatelessWidget {
  const BinelimApp({
    super.key,
    this.openResetPassword = false,
    this.recoveryLinkWithoutToken = false,
  });

  final bool openResetPassword;
  final bool recoveryLinkWithoutToken;

  @override
  Widget build(BuildContext context) {
    Widget home = const SplashScreen();
    if (openResetPassword) {
      home = const ResetPasswordScreen();
    } else if (recoveryLinkWithoutToken) {
      home = const RecoveryLinkErrorScreen();
    }
    return MaterialApp(
      title: 'Binelim',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light,
      locale: const Locale('tr', 'TR'),
      home: home,
    );
  }
}
