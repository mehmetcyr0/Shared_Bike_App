import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import '../theme/app_theme.dart';
import 'auth/login_screen.dart';
import 'home/home_screen.dart';
import '../services/auth_service.dart';
import '../services/rental_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnim;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );

    _scaleAnim = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );

    _controller.forward();
    _navigateAfterDelay();
  }

  Future<void> _navigateAfterDelay() async {
    final user = AuthService().currentUser;
    final delay = Future<void>.delayed(const Duration(seconds: 2));
    final hydrate = user != null
        ? RentalService().hydrateActiveRentalFromServer()
        : Future<void>.value();
    await Future.wait<void>([delay, hydrate]);
    if (!mounted) return;

    var isLoggedIn = AuthService().isLoggedIn && AuthService().hasValidSupabaseSession;
    if (AuthService().isLoggedIn && !isLoggedIn) {
      await AuthService().logout();
      isLoggedIn = false;
    }

    final destination = isLoggedIn ? const HomeScreen() : const LoginScreen();

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => destination,
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryGreen,
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: ScaleTransition(
            scale: _scaleAnim,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Lottie buyuk kutu
                SizedBox(
                  width: 300,
                  height: 300,
                  child: Lottie.asset(
                    'lib/assets/splash/splashbike.json',
                    fit: BoxFit.contain,
                    repeat: true,
                  ),
                ),
                // Yaziyi sabit mesafede tut: sadece 4px bosluk
                Transform.translate(
                  offset: const Offset(0, -80),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Binelim',
                        style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Daha yeşil bir dünya için!',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w400,
                          color: Colors.white.withValues(alpha: 0.85),
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
                // const SizedBox(height: 10),
                // SizedBox(
                //   width: 32,
                //   height: 32,
                //   child: CircularProgressIndicator(
                //     strokeWidth: 3,
                //     valueColor: AlwaysStoppedAnimation<Color>(
                //       Colors.white.withValues(alpha: 0.8),
                //     ),
                //   ),
                // ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
