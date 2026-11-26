import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import '../widgets/pulse_ring.dart';
import '../widgets/section_tag.dart';
import '../services/sos_service.dart';
import '../services/haptic_service.dart';
import '../services/voice_service.dart';

class SosScreen extends StatefulWidget {
  const SosScreen({super.key});

  @override
  State<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends State<SosScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  bool _sending = false;

  // ⚠️ أرقام الطوارئ
  static const List<String> _emergencyContacts = [
    '01095569235',
    '+20 123 456 7890',
  ];

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _triggerSos(bool isArabic) async {
    if (_sending) return;
    setState(() => _sending = true);

    await HapticService.instance.dangerPulse();
    await VoiceService.instance.speak(isArabic
        ? 'تنبيه طوارئ. جاري إرسال موقعك.'
        : 'Emergency alert. Sending your location.');

    await SosService.instance.triggerSos(
      emergencyContacts: _emergencyContacts,
      userName: isArabic ? 'مستخدم نوفا سايت' : 'NovaSight User',
      isArabic: isArabic,
    );

    if (!mounted) return;
    setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.foreground),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionTag(l10n.emergencySos),
              const SizedBox(height: 6),
              SectionHeading(l10n.oneTap),
              const SizedBox(height: 8),
              Text(l10n.sosSubtitle,
                  style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppTheme.secondaryFg,
                      height: 1.6)),
              const SizedBox(height: 40),
              Center(
                child: GestureDetector(
                  onLongPress: () => _triggerSos(l10n.isArabic),
                  child: AnimatedBuilder(
                    animation: _pulseCtrl,
                    builder: (_, __) {
                      final scale = 1 + _pulseCtrl.value * 0.06;
                      return Transform.scale(
                        scale: scale,
                        child: Container(
                          width: 220,
                          height: 220,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(colors: [
                              AppTheme.danger.withValues(alpha: 0.95),
                              AppTheme.danger.withValues(alpha: 0.5),
                            ]),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.danger
                                    .withValues(alpha: 0.45),
                                blurRadius: 40 + _pulseCtrl.value * 30,
                                spreadRadius: _pulseCtrl.value * 8,
                              ),
                            ],
                          ),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_sending)
                                  const SizedBox(
                                    width: 40,
                                    height: 40,
                                    child: CircularProgressIndicator(
                                      valueColor:
                                      AlwaysStoppedAnimation(
                                          Colors.white),
                                      strokeWidth: 3,
                                    ),
                                  )
                                else
                                  const Icon(Icons.sos,
                                      size: 64, color: Colors.white),
                                const SizedBox(height: 12),
                                Text(
                                  _sending
                                      ? l10n.sending
                                      : l10n.holdForSos,
                                  style: GoogleFonts.jetBrainsMono(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    letterSpacing: 3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 40),
              _card(
                l10n.emergencyContacts,
                Column(
                  children: _emergencyContacts
                      .map((c) => Padding(
                    padding:
                    const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        const PulseRing(
                            size: 5, color: AppTheme.danger),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(c,
                              style: GoogleFonts.jetBrainsMono(
                                  fontSize: 13,
                                  color: AppTheme.foreground)),
                        ),
                        const Icon(Icons.call,
                            color: AppTheme.accent, size: 16),
                      ],
                    ),
                  ))
                      .toList(),
                ),
              ),
              const SizedBox(height: 16),
              _card(
                l10n.whatHappens,
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _bullet(l10n.sosBullet1),
                    _bullet(l10n.sosBullet2),
                    _bullet(l10n.sosBullet3),
                    _bullet(l10n.sosBullet4),
                  ],
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(String tag, Widget child) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tag,
              style: GoogleFonts.jetBrainsMono(
                  fontSize: 10, color: AppTheme.primary, letterSpacing: 2)),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _bullet(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 5, right: 8),
            child: Icon(Icons.circle, size: 6, color: AppTheme.accent),
          ),
          Expanded(
            child: Text(text,
                style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppTheme.secondaryFg,
                    height: 1.5)),
          ),
        ],
      ),
    );
  }
}