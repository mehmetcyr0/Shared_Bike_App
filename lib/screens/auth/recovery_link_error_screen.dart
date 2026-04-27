import 'package:flutter/material.dart';
import 'login_screen.dart';

/// Deep link ile uygulama acildi ama URL'de token (fragment) gelmedi; bazi cihazlar/e-posta istemcileri linki kisaltiyor.
class RecoveryLinkErrorScreen extends StatelessWidget {
  const RecoveryLinkErrorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.link_off, size: 64, color: Colors.grey.shade400),
              const SizedBox(height: 24),
              Text(
                'Şifre sıfırlama linki açılamadı',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade800,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'E-postadaki link bu cihazda tam işlenemedi. Şunları deneyin:\n\n'
                '• E-postadaki \"Şifremi sıfırla\" butonuna tekrar tıklayın\n'
                '• Farklı bir e-posta uygulamasından (Gmail, Outlook vb.) linki açın\n'
                '• Aşağıdan giriş sayfasına gidip \"Şifremi Unuttum\" ile yeni link isteyin',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Giriş sayfasına git'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
