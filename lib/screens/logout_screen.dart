import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../services/user_service.dart';
import '../services/social_auth_service.dart';
import '../widgets/pulse_ring.dart';
import 'login_screen.dart';

class LogoutScreen extends StatefulWidget {
  const LogoutScreen({super.key});

  @override
  State<LogoutScreen> createState() => _LogoutScreenState();
}

class _LogoutScreenState extends State<LogoutScreen> {
  @override
  void initState() {
    super.initState();
    _performLogout();
  }

  Future<void> _performLogout() async {
    // تأخير بسيط عشان المستخدم يشوف الشاشة
    await Future.delayed(const Duration(milliseconds: 800));

    if (!mounted) return;

    // Sign out من Google و Facebook
    await SocialAuthService.instance.signOutAll();

    if (!mounted) return;

    // امسح بيانات المستخدم
    await context.read<UserService>().logout();

    if (!mounted) return;

    // انتقل لصفحة الـ Login
    Navigator.of(context).pushAndRemoveUntil(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, __, ___) => const LoginScreen(),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const PulseRing(size: 12),
            const SizedBox(height: 32),
            Text(
              'Signing out...',
              style: GoogleFonts.jetBrainsMono(
                fontSize: 14,
                color: AppTheme.foreground,
                letterSpacing: 3,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '// PLEASE_WAIT',
              style: GoogleFonts.jetBrainsMono(
                fontSize: 10,
                color: AppTheme.primary,
                letterSpacing: 2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}