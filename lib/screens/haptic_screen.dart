import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import '../widgets/pulse_ring.dart';
import '../widgets/section_tag.dart';
import '../services/haptic_service.dart';
import '../services/voice_service.dart';

class HapticScreen extends StatefulWidget {
  const HapticScreen({super.key});

  @override
  State<HapticScreen> createState() => _HapticScreenState();
}

class _HapticScreenState extends State<HapticScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    // طلب الصلاحيات أول ما الصفحة تفتح
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HapticService>().init();
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context);
    final haptic = context.watch<HapticService>();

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
              SectionTag(l10n.sixthSense),
              const SizedBox(height: 6),
              SectionHeading(l10n.feelTheWorld),
              const SizedBox(height: 8),
              Text(l10n.hapticSubtitle,
                  style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppTheme.secondaryFg,
                      height: 1.6)),
              const SizedBox(height: 20),
              _enabledCard(l10n, haptic),
              const SizedBox(height: 16),
              if (!haptic.hasVibrator) _noVibratorCard(l10n),
              if (haptic.hasVibrator) _demoCard(l10n),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _enabledCard(AppLocalizations l10n, HapticService haptic) {
    final enabled = haptic.isEnabled;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(
            color: enabled
                ? AppTheme.accent.withValues(alpha: 0.4)
                : AppTheme.border),
      ),
      child: Row(
        children: [
          PulseRing(
              size: 6,
              color:
              enabled ? AppTheme.accent : AppTheme.mutedForeground),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.sixthSenseMode.toUpperCase(),
                    style: GoogleFonts.jetBrainsMono(
                        fontSize: 10,
                        color: AppTheme.mutedForeground,
                        letterSpacing: 2)),
                Text(enabled ? l10n.activeLabel : l10n.disabled,
                    style: GoogleFonts.jetBrainsMono(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: enabled
                            ? AppTheme.accent
                            : AppTheme.mutedForeground)),
              ],
            ),
          ),
          Switch(
            value: enabled,
            activeThumbColor: AppTheme.accent,
            onChanged: (v) {
              haptic.setEnabled(v);
              if (v) haptic.successPulse();
            },
          ),
        ],
      ),
    );
  }

  Widget _noVibratorCard(AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.danger.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(
            color: AppTheme.danger.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded,
              color: AppTheme.danger, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              l10n.isArabic
                  ? 'الجهاز ده مش بيدعم الاهتزاز.'
                  : 'This device does not support vibration.',
              style: GoogleFonts.inter(
                  fontSize: 13,
                  color: AppTheme.danger,
                  height: 1.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _demoCard(AppLocalizations l10n) {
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
          Text(l10n.tryIt,
              style: GoogleFonts.jetBrainsMono(
                  fontSize: 10, color: AppTheme.primary, letterSpacing: 2)),
          const SizedBox(height: 14),
          _hapticButton(
            l10n.turnRight,
            Icons.arrow_forward,
            AppTheme.primary,
                () async {
              await HapticService.instance.rightPulse();
              await VoiceService.instance.speak(l10n.turnRight);
            },
          ),
          const SizedBox(height: 10),
          _hapticButton(
            l10n.goStraight,
            Icons.arrow_upward,
            AppTheme.accent,
                () async {
              await HapticService.instance.forwardPulse();
              await VoiceService.instance.speak(l10n.goStraight);
            },
          ),
          const SizedBox(height: 10),
          _hapticButton(
            l10n.turnLeft,
            Icons.arrow_back,
            AppTheme.primary,
                () async {
              await HapticService.instance.leftPulse();
              await VoiceService.instance.speak(l10n.turnLeft);
            },
          ),
          const SizedBox(height: 10),
          _hapticButton(
            l10n.dangerNearby,
            Icons.warning_amber_rounded,
            AppTheme.danger,
                () async {
              await HapticService.instance.dangerPulse();
              await VoiceService.instance.speak(l10n.dangerNearbySpeech);
            },
          ),
        ],
      ),
    );
  }

  Widget _hapticButton(
      String label, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppTheme.radius),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label,
                  style: GoogleFonts.jetBrainsMono(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: color,
                      letterSpacing: 1.5)),
            ),
            Icon(Icons.vibration,
                color: color.withValues(alpha: 0.5), size: 18),
          ],
        ),
      ),
    );
  }
}