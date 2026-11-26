import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import '../widgets/section_tag.dart';
import '../services/family_service.dart';

class FamilyAlertsScreen extends StatefulWidget {
  const FamilyAlertsScreen({super.key});

  @override
  State<FamilyAlertsScreen> createState() => _FamilyAlertsScreenState();
}

class _FamilyAlertsScreenState extends State<FamilyAlertsScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context);
    final family = context.watch<FamilyService>();

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              const SectionTag('// FAMILY_ALERTS'),
              const SizedBox(height: 6),
              SectionHeading(l10n.alertsTitle),
              const SizedBox(height: 8),
              Text(l10n.alertsSubtitle,
                  style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppTheme.secondaryFg,
                      height: 1.6)),
              const SizedBox(height: 20),
              if (family.alerts.isEmpty)
                _buildEmpty(l10n)
              else
                ...family.alerts.map((a) => _alertTile(a, l10n)),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty(AppLocalizations l10n) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        children: [
          const Icon(Icons.notifications_none,
              color: AppTheme.mutedForeground, size: 48),
          const SizedBox(height: 16),
          Text(
            l10n.alertsEmpty,
            textAlign: TextAlign.center,
            style: GoogleFonts.jetBrainsMono(
                fontSize: 12, color: AppTheme.mutedForeground),
          ),
        ],
      ),
    );
  }

  Widget _alertTile(FamilyAlert alert, AppLocalizations l10n) {
    final colors = _typeColors(alert.type);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: colors.$1.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.$1.withValues(alpha: 0.15),
              border: Border.all(color: colors.$1.withValues(alpha: 0.4)),
            ),
            child: Icon(colors.$2, color: colors.$1, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: colors.$1.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        _typeLabel(alert.type, l10n),
                        style: GoogleFonts.jetBrainsMono(
                            fontSize: 8,
                            color: colors.$1,
                            letterSpacing: 1.5),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      _formatTime(alert.time),
                      style: GoogleFonts.jetBrainsMono(
                          fontSize: 9, color: AppTheme.mutedForeground),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  alert.message,
                  style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppTheme.foreground,
                      height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  (Color, IconData) _typeColors(FamilyAlertType type) {
    switch (type) {
      case FamilyAlertType.sos:
        return (AppTheme.danger, Icons.sos);
      case FamilyAlertType.obstacle:
        return (AppTheme.warning, Icons.warning_amber_rounded);
      case FamilyAlertType.battery:
        return (AppTheme.warning, Icons.battery_alert);
      case FamilyAlertType.location:
        return (AppTheme.primary, Icons.location_on);
      case FamilyAlertType.arrival:
        return (AppTheme.accent, Icons.flag);
      case FamilyAlertType.info:
        return (AppTheme.primary, Icons.info_outline);
    }
  }

  String _typeLabel(FamilyAlertType type, AppLocalizations l10n) {
    switch (type) {
      case FamilyAlertType.sos:
        return l10n.alertTypeSOS;
      case FamilyAlertType.obstacle:
        return l10n.alertTypeObstacle;
      case FamilyAlertType.battery:
        return l10n.alertTypeBattery;
      case FamilyAlertType.location:
        return l10n.alertTypeLocation;
      case FamilyAlertType.arrival:
        return l10n.alertTypeArrival;
      case FamilyAlertType.info:
        return l10n.alertTypeInfo;
    }
  }

  String _formatTime(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inSeconds < 60) return '${diff.inSeconds}s';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    return '${diff.inDays}d';
  }
}