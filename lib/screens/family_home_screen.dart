import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import '../widgets/pulse_ring.dart';
import '../services/family_service.dart';

class FamilyHomeScreen extends StatefulWidget {
  const FamilyHomeScreen({super.key});

  @override
  State<FamilyHomeScreen> createState() => _FamilyHomeScreenState();
}

class _FamilyHomeScreenState extends State<FamilyHomeScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  final MapController _mapController = MapController();
  bool _mapCentered = false;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context);
    final family = context.watch<FamilyService>();

    if (!_mapCentered) {
      _mapCentered = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        try {
          _mapController.move(family.userLocation, 15);
        } catch (_) {}
      });
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: [
                        AppTheme.accent.withValues(alpha: 0.3),
                        AppTheme.primary.withValues(alpha: 0.2),
                      ]),
                      border: Border.all(
                          color: AppTheme.accent.withValues(alpha: 0.5)),
                    ),
                    child: const Center(child: PulseRing(size: 6)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.familyHomeTitle,
                            style: GoogleFonts.jetBrainsMono(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.foreground,
                                letterSpacing: 2)),
                        Text(l10n.familyHomeSubtitle,
                            style: GoogleFonts.inter(
                                fontSize: 12,
                                color: AppTheme.mutedForeground)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _buildUserStatusCard(family, l10n),
              const SizedBox(height: 16),
              _buildMapCard(family, l10n),
              const SizedBox(height: 16),
              _buildQuickActions(family, l10n),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUserStatusCard(FamilyService family, AppLocalizations l10n) {
    final online = family.userOnline;
    final battery = family.userBattery;
    final batteryColor = battery > 40
        ? AppTheme.accent
        : (battery > 20 ? AppTheme.warning : AppTheme.danger);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(
            color: online
                ? AppTheme.accent.withValues(alpha: 0.4)
                : AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PulseRing(
                  size: 6,
                  color: online ? AppTheme.accent : AppTheme.mutedForeground),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      online ? l10n.familyUserOnline : l10n.familyUserOffline,
                      style: GoogleFonts.jetBrainsMono(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: online
                              ? AppTheme.accent
                              : AppTheme.mutedForeground),
                    ),
                    Text(family.getTimeAgo(),
                        style: GoogleFonts.inter(
                            fontSize: 11, color: AppTheme.mutedForeground)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _infoTile(
                  icon: Icons.battery_full,
                  label: l10n.familyBatteryLevel,
                  value: '$battery%',
                  color: batteryColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _infoTile(
                  icon: Icons.wifi,
                  label: l10n.familyConnection,
                  value: online ? l10n.online : l10n.notConnected,
                  color: online ? AppTheme.accent : AppTheme.danger,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoTile({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.secondary,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 6),
              Text(label,
                  style: GoogleFonts.jetBrainsMono(
                      fontSize: 9,
                      color: AppTheme.mutedForeground,
                      letterSpacing: 1.5)),
            ],
          ),
          const SizedBox(height: 6),
          Text(value,
              style: GoogleFonts.jetBrainsMono(
                  fontSize: 14, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }

  Widget _buildMapCard(FamilyService family, AppLocalizations l10n) {
    return Container(
      height: 240,
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppTheme.border),
      ),
      clipBehavior: Clip.hardEdge,
      child: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: family.userLocation,
              initialZoom: 15,
              backgroundColor: AppTheme.card,
            ),
            children: [
              TileLayer(
                urlTemplate:
                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.novasight.app',
                maxZoom: 19,
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: family.userLocation,
                    width: 50,
                    height: 50,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppTheme.accent.withValues(alpha: 0.3),
                        border: Border.all(color: AppTheme.accent, width: 3),
                      ),
                      child: const Icon(Icons.person_pin_circle,
                          color: AppTheme.accent, size: 26),
                    ),
                  ),
                ],
              ),
            ],
          ),
          Positioned(
            top: 12,
            left: 12,
            child: Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.background.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(100),
                border: Border.all(color: AppTheme.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const PulseRing(size: 5, color: AppTheme.accent),
                  const SizedBox(width: 8),
                  Text(l10n.familyLiveLocation,
                      style: GoogleFonts.jetBrainsMono(
                          fontSize: 9,
                          color: AppTheme.accent,
                          letterSpacing: 1.5)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(FamilyService family, AppLocalizations l10n) {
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
          Text(l10n.quickActions,
              style: GoogleFonts.jetBrainsMono(
                  fontSize: 10, color: AppTheme.primary, letterSpacing: 2)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _actionButton(
                  icon: Icons.phone,
                  label: l10n.familyQuickCall,
                  color: AppTheme.primary,
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: AppTheme.card,
                        content: Text(
                          l10n.isArabic ? 'جاري الاتصال…' : 'Calling…',
                          style: GoogleFonts.jetBrainsMono(
                              fontSize: 12, color: AppTheme.accent),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _actionButton(
                  icon: Icons.message,
                  label: l10n.familySendMessage,
                  color: AppTheme.accent,
                  onTap: () {
                    family.addAlert(
                      type: FamilyAlertType.info,
                      message: l10n.familySendMessage,
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: AppTheme.card,
                        content: Text(
                          l10n.isArabic
                              ? 'تم إرسال الرسالة ✓'
                              : 'Message sent ✓',
                          style: GoogleFonts.jetBrainsMono(
                              fontSize: 12, color: AppTheme.accent),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppTheme.radius),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 8),
            Text(label,
                style: GoogleFonts.jetBrainsMono(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: color,
                    letterSpacing: 1.5),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}