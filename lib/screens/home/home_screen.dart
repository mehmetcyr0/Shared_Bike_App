import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../map/map_screen.dart';
import '../stations/station_list_screen.dart';
import '../rental/qr_scan_screen.dart';
import '../wallet/wallet_screen.dart';
import '../profile/profile_screen.dart';
import '../../services/rental_service.dart';
import '../../services/auth_service.dart';
import '../rental/active_rental_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  static const int _profileIndex = 4;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prefetchActiveRental());
  }

  Future<void> _prefetchActiveRental() async {
    final user = AuthService().currentUser;
    if (user == null) return;
    await RentalService().hydrateActiveRentalFromServer();
    if (mounted) setState(() {});
  }

  List<Widget> get _screens => [
        const MapScreen(),
        const StationListScreen(),
        const SizedBox.shrink(),
        const WalletScreen(),
        ProfileScreen(
            selectedTabIndex: _currentIndex, profileTabIndex: _profileIndex),
      ];

  void _onTabTapped(int index) {
    // Orta buton (QR tara)
    if (index == 2) {
      _openQrScanner();
      return;
    }
    setState(() => _currentIndex = index);
  }

  void _openQrScanner() async {
    final user = AuthService().currentUser;
    if (user != null && RentalService().activeRental == null) {
      await RentalService().hydrateActiveRentalFromServer();
    }
    if (!mounted) return;

    final rental = RentalService().activeRental;
    if (rental != null) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const ActiveRentalScreen()),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const QrScanScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(0, Icons.map_outlined, Icons.map, 'Harita'),
                _buildNavItem(1, Icons.location_on_outlined, Icons.location_on,
                    'İstasyonlar'),
                _buildCenterButton(),
                _buildNavItem(3, Icons.account_balance_wallet_outlined,
                    Icons.account_balance_wallet, 'Cüzdan'),
                _buildNavItem(4, Icons.person_outline, Icons.person, 'Profil'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
      int index, IconData icon, IconData activeIcon, String label) {
    final isActive = _currentIndex == index;
    return GestureDetector(
      onTap: () => _onTabTapped(index),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isActive ? activeIcon : icon,
              color: isActive ? AppTheme.primaryGreen : AppTheme.textHint,
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                color: isActive ? AppTheme.primaryGreen : AppTheme.textHint,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCenterButton() {
    final hasActiveRental = RentalService().activeRental != null;

    return GestureDetector(
      onTap: () => _onTabTapped(2),
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: hasActiveRental ? AppTheme.accentAmber : AppTheme.primaryGreen,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: (hasActiveRental
                      ? AppTheme.accentAmber
                      : AppTheme.primaryGreen)
                  .withValues(alpha: 0.4),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(
          hasActiveRental ? Icons.pedal_bike : Icons.qr_code_scanner_rounded,
          color: Colors.white,
          size: 26,
        ),
      ),
    );
  }
}
