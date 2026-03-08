import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'config/supabase_config.dart';
import 'services/auth_service.dart';
import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';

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

  runApp(const BinelimApp());
}

class BinelimApp extends StatelessWidget {
  const BinelimApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Binelim',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light,
      // Turkce locale
      locale: const Locale('tr', 'TR'),
      home: const SplashScreen(),
    );
  }
}
