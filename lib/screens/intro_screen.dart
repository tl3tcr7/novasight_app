import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import '../services/user_service.dart';
import '../widgets/pulse_ring.dart';
import '../main.dart';
import 'login_screen.dart';

class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen>
    with TickerProviderStateMixin {
  late final AnimationController _mainController;
  late final AnimationController _pulseController;
  late final AnimationController _scanController;

  late final Animation<double> _fadeIn;
  late final Animation<double> _scaleIn;
  late final Animation<Offset> _slideText;
  late final Animation<double> _progressAnim;

  @override
  void initState() {
    super.initState();

    _mainController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat();

    _fadeIn = CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOut),
    );
    _scaleIn = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.0, 0.65, curve: Curves.easeOutBack),
      ),
    );
    _slideText = Tween<Offset>(
      begin: const Offset(0, 0.35),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.35, 0.85, curve: Curves.easeOutCubic),
      ),
    );
    _progressAnim = CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.6, 1.0, curve: Curves.easeInOut),
    );

    _mainController.forward();

    Future.delayed(const Duration(milliseconds: 3200), () {
      if (!mounted) return;

      final userService = context.read<UserService>();

      // استنى لحد ما الـ UserService يخلص تحميل
      Future.doWhile(() async {
        if (!userService.isLoading) return false;
        await Future.delayed(const Duration(milliseconds: 100));
        return true;
      }).then((_) {
        if (!mounted) return;

        final isLoggedIn = userService.isLoggedIn;
        debugPrint('🔍 Intro: isLoggedIn = $isLoggedIn');

        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            transitionDuration: const Duration(milliseconds: 700),
            pageBuilder: (_, __, ___) =>
            isLoggedIn ? const MainShell() : const LoginScreen(),
            transitionsBuilder: (_, animation, __, child) {
              return FadeTransition(opacity: animation, child: child);
            },
          ),
        );
      });
    });
  }

  @override
  void dispose() {
    _mainController.dispose();
    _pulseController.dispose();
    _scanController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 1.2,
                  colors: [
                    AppTheme.primary.withValues(alpha: 0.09),
                    AppTheme.background,
                  ],
                ),
              ),
            ),
          ),
          Center(
            child: AnimatedBuilder(
              animation: _scanController,
              builder: (_, __) {
                return Transform.rotate(
                  angle: _scanController.value * 2 * math.pi,
                  child: CustomPaint(
                    size: const Size(320, 320),
                    painter: _RingPainter(_scanController.value),
                  ),
                );
              },
            ),
          ),
          Center(
            child: AnimatedBuilder(
              animation: _pulseController,
              builder: (_, __) {
                return Transform.scale(
                  scale: 1 + (_pulseController.value * 0.35),
                  child: Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppTheme.primary.withValues(
                              alpha: 1 - _pulseController.value * 0.7),
                          AppTheme.primary.withValues(alpha: 0.05),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 2),
                ScaleTransition(
                  scale: _scaleIn,
                  child: FadeTransition(
                    opacity: _fadeIn,
                    child: Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppTheme.primary.withValues(alpha: 0.25),
                            AppTheme.accent.withValues(alpha: 0.15),
                          ],
                        ),
                        border: Border.all(
                          color: AppTheme.primary.withValues(alpha: 0.5),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color:
                            AppTheme.primary.withValues(alpha: 0.25),
                            blurRadius: 40,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: const Center(child: PulseRing(size: 10)),
                    ),
                  ),
                ),
                const SizedBox(height: 40),
                FadeTransition(
                  opacity: _fadeIn,
                  child: SlideTransition(
                    position: _slideText,
                    child: Column(
                      children: [
                        Text(
                          'NovaSight',
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 42,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.foreground,
                            letterSpacing: 6,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          l10n.appSubtitle,
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 11,
                            color: AppTheme.primary,
                            letterSpacing: 4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(flex: 2),
                FadeTransition(
                  opacity: _fadeIn,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 60),
                    child: AnimatedBuilder(
                      animation: _progressAnim,
                      builder: (_, __) {
                        return Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: _progressAnim.value,
                                backgroundColor: AppTheme.secondary,
                                valueColor: const AlwaysStoppedAnimation(
                                    AppTheme.primary),
                                minHeight: 3,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              '${l10n.initializing} ${(_progressAnim.value * 100).toInt()}%',
                              style: GoogleFonts.jetBrainsMono(
                                fontSize: 9,
                                color: AppTheme.mutedForeground,
                                letterSpacing: 3,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 60),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  _RingPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    final paint = Paint()
      ..color = AppTheme.primary.withValues(alpha: 0.25)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    const dashCount = 60;
    for (int i = 0; i < dashCount; i++) {
      final angle1 = (i / dashCount) * 2 * math.pi;
      final angle2 = ((i + 0.5) / dashCount) * 2 * math.pi;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius - 20),
        angle1,
        angle2 - angle1,
        false,
        paint,
      );
    }

    final accentPaint = Paint()
      ..color = AppTheme.accent.withValues(alpha: 0.5)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - 20),
      progress * 2 * math.pi,
      0.6,
      false,
      accentPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress;
}