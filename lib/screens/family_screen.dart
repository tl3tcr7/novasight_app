import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import '../widgets/pulse_ring.dart';
import '../widgets/section_tag.dart';
import '../services/glasses_service.dart';
import '../services/location_service.dart';

enum MemberStatus { safe, moving, alert }

class FamilyScreen extends StatefulWidget {
  const FamilyScreen({super.key});

  @override
  State<FamilyScreen> createState() => _FamilyScreenState();
}

class _FamilyScreenState extends State<FamilyScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  int _selectedIndex = 0;
  bool _syncing = false;
  double _userHeading = 0.0;
  Timer? _moveTimer;

  static const List<_FamilyMember> _members = [
    _FamilyMember(1, 'Laila Hassan', 'Daughter', 'LH',
        'Riverside Park, Block 4', 78, 'just now', MemberStatus.safe, true),
    _FamilyMember(2, 'Omar Hassan', 'Son', 'OH',
        'Central Library, Floor 2', 45, '2 min ago',
        MemberStatus.moving, true),
    _FamilyMember(3, 'Dr. Nadia Petrov', 'Caregiver', 'NP',
        'Green Street Clinic', 92, '5 min ago', MemberStatus.safe, true),
    _FamilyMember(4, 'James Thornton', 'Emergency Contact', 'JT',
        'Unknown', 0, '1 hr ago', MemberStatus.alert, false),
  ];

  final List<_LogEntry> _log = [
    const _LogEntry('14:32:10',
        'Status synced to server — all members updated', _LogType.sync),
    const _LogEntry('14:31:44',
        'Notification sent to Laila Hassan — arrived safely',
        _LogType.notify),
    const _LogEntry(
        '14:28:19', 'Alert: Omar Hassan battery below 50%', _LogType.alert),
  ];

  final MapController _mapController = MapController();

  @override
  void initState() {
    super.initState();
    _moveTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted) return;
      setState(() {
        _userHeading = (_userHeading + 25) % 360;
      });
    });
  }

  @override
  void dispose() {
    _moveTimer?.cancel();
    super.dispose();
  }

  void _syncStatus() {
    if (_syncing) return;
    setState(() => _syncing = true);
    Future.delayed(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      final time = TimeOfDay.now().format(context);
      setState(() {
        _syncing = false;
        _log.insert(
            0,
            _LogEntry(time,
                'Status synced to server — all members updated',
                _LogType.sync));
        if (_log.length > 7) _log.removeLast();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context);

    final isConnected =
    context.select<GlassesService, bool>((s) => s.isConnected);

    if (!isConnected) {
      return Scaffold(
        backgroundColor: AppTheme.background,
        body: SafeArea(child: _NotConnectedView(l10n: l10n)),
      );
    }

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
              SectionTag(l10n.familyModule),
              const SizedBox(height: 6),
              SectionHeading(l10n.familyMonitoring),
              const SizedBox(height: 8),
              Text(l10n.familySubtitle,
                  style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppTheme.secondaryFg,
                      height: 1.6)),
              const SizedBox(height: 20),
              _buildUserMap(l10n),
              const SizedBox(height: 16),
              _buildNetworkBar(l10n),
              const SizedBox(height: 16),
              ..._members.asMap().entries.map(
                    (e) => _MemberCard(
                  key: ValueKey(e.value.id),
                  member: e.value,
                  isSelected: e.key == _selectedIndex,
                  onTap: () => setState(() => _selectedIndex = e.key),
                  l10n: l10n,
                ),
              ),
              const SizedBox(height: 16),
              _buildMemberDetail(l10n),
              const SizedBox(height: 16),
              _buildServerLog(l10n),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUserMap(AppLocalizations l10n) {
    final locationService = context.watch<LocationService>();
    final userPos =
        locationService.currentPosition ?? const LatLng(30.0444, 31.2357);

    return Container(
      height: 260,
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
              initialCenter: userPos,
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
                    point: userPos,
                    width: 60,
                    height: 60,
                    child: Transform.rotate(
                      angle: _userHeading * 3.14159 / 180,
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color:
                          AppTheme.primary.withValues(alpha: 0.2),
                          border: Border.all(
                              color: AppTheme.primary, width: 2),
                        ),
                        child: const Icon(Icons.navigation,
                            color: AppTheme.primary, size: 26),
                      ),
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
                color: AppTheme.background.withValues(alpha: 0.75),
                borderRadius: BorderRadius.circular(100),
                border: Border.all(color: AppTheme.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const PulseRing(size: 5, color: AppTheme.accent),
                  const SizedBox(width: 8),
                  Text(l10n.youLive,
                      style: GoogleFonts.jetBrainsMono(
                          fontSize: 10,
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

  Widget _buildNetworkBar(AppLocalizations l10n) {
    const onlineCount = 3;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          const PulseRing(size: 6),
          const SizedBox(width: 10),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: GoogleFonts.jetBrainsMono(
                    fontSize: 13, color: AppTheme.foreground),
                children: [
                  TextSpan(text: l10n.familyNetwork),
                  TextSpan(
                      text: '$onlineCount ${l10n.online}',
                      style: const TextStyle(color: AppTheme.primary)),
                ],
              ),
            ),
          ),
          GestureDetector(
            onTap: _syncing ? null : _syncStatus,
            child: Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: _syncing
                    ? AppTheme.primary.withValues(alpha: 0.5)
                    : AppTheme.primary,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _syncing ? l10n.syncing : l10n.syncStatus,
                style: GoogleFonts.jetBrainsMono(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primaryFg,
                    letterSpacing: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMemberDetail(AppLocalizations l10n) {
    final m = _members[_selectedIndex];
    final statusColor = _statusColor(m.status);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.memberDetail,
              style: GoogleFonts.jetBrainsMono(
                  fontSize: 10,
                  color: AppTheme.primary,
                  letterSpacing: 2)),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color:
                  m.online ? AppTheme.primary : AppTheme.secondary,
                ),
                child: Center(
                  child: Text(m.avatar,
                      style: GoogleFonts.jetBrainsMono(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: m.online
                              ? AppTheme.primaryFg
                              : AppTheme.mutedForeground)),
                ),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m.name,
                      style: GoogleFonts.jetBrainsMono(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.foreground)),
                  Text(m.relation,
                      style: GoogleFonts.jetBrainsMono(
                          fontSize: 11,
                          color: AppTheme.mutedForeground)),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                          color: statusColor.withValues(alpha: 0.3)),
                    ),
                    child: Text(m.status.name.toUpperCase(),
                        style: GoogleFonts.jetBrainsMono(
                            fontSize: 9,
                            color: statusColor,
                            letterSpacing: 1.5)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 2.8,
            children: [
              _infoTile(l10n.locationLabel, m.location),
              _infoTile(l10n.battery, '${m.battery}%'),
              _infoTile(l10n.lastSeen, m.lastSeen),
              _infoTile(l10n.network, m.online ? 'Online' : 'Offline'),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: _notifyMember,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: AppTheme.primary,
                      borderRadius:
                      BorderRadius.circular(AppTheme.radius),
                    ),
                    child: Text(l10n.notifyViaApp,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.jetBrainsMono(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primaryFg,
                            letterSpacing: 1.5)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: () => _sendAlert(m),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: AppTheme.danger.withValues(alpha: 0.12),
                      borderRadius:
                      BorderRadius.circular(AppTheme.radius),
                      border: Border.all(
                          color:
                          AppTheme.danger.withValues(alpha: 0.35)),
                    ),
                    child: Text(l10n.sendAlert,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.jetBrainsMono(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.danger,
                            letterSpacing: 1.5)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _notifyMember() {
    final m = _members[_selectedIndex];
    final time = TimeOfDay.now().format(context);
    setState(() {
      _log.insert(
          0,
          _LogEntry(time,
              'Notification sent to ${m.name} — location shared',
              _LogType.notify));
      if (_log.length > 7) _log.removeLast();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.card,
        content: Text(
          AppLocalizations.of(context).isArabic
              ? 'تم إرسال الإشعار ✓'
              : 'Notification sent ✓',
          style: GoogleFonts.jetBrainsMono(
              fontSize: 12, color: AppTheme.accent),
        ),
      ),
    );
  }

  void _sendAlert(_FamilyMember m) {
    final time = TimeOfDay.now().format(context);
    setState(() {
      _log.insert(
          0,
          _LogEntry(time, '⚠ Alert dispatched to ${m.name}',
              _LogType.alert));
      if (_log.length > 7) _log.removeLast();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.card,
        content: Text(
          AppLocalizations.of(context).isArabic
              ? 'تم إرسال التنبيه ⚠'
              : 'Alert sent ⚠',
          style: GoogleFonts.jetBrainsMono(
              fontSize: 12, color: AppTheme.danger),
        ),
      ),
    );
  }

  Widget _infoTile(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.secondary,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label,
              style: GoogleFonts.jetBrainsMono(
                  fontSize: 9,
                  color: AppTheme.mutedForeground,
                  letterSpacing: 1.5)),
          const SizedBox(height: 2),
          Text(value,
              style: GoogleFonts.jetBrainsMono(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.foreground),
              overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }

  Widget _buildServerLog(AppLocalizations l10n) {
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
          Text(l10n.serverLog,
              style: GoogleFonts.jetBrainsMono(
                  fontSize: 10,
                  color: AppTheme.primary,
                  letterSpacing: 2)),
          const SizedBox(height: 14),
          ..._log.map((entry) => _LogTile(entry: entry)),
        ],
      ),
    );
  }

  Color _statusColor(MemberStatus s) {
    switch (s) {
      case MemberStatus.safe:
        return AppTheme.accent;
      case MemberStatus.moving:
        return AppTheme.primary;
      case MemberStatus.alert:
        return AppTheme.danger;
    }
  }
}

class _MemberCard extends StatelessWidget {
  final _FamilyMember member;
  final bool isSelected;
  final VoidCallback onTap;
  final AppLocalizations l10n;

  const _MemberCard({
    super.key,
    required this.member,
    required this.isSelected,
    required this.onTap,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(member.status);
    return RepaintBoundary(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.card,
            borderRadius: BorderRadius.circular(AppTheme.radius),
            border: Border.all(
                color:
                isSelected ? AppTheme.primary : AppTheme.border),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: member.online
                          ? AppTheme.primary
                          : AppTheme.secondary,
                    ),
                    child: Center(
                      child: Text(member.avatar,
                          style: GoogleFonts.jetBrainsMono(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: member.online
                                  ? AppTheme.primaryFg
                                  : AppTheme.mutedForeground)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(member.name,
                            style: GoogleFonts.jetBrainsMono(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.foreground)),
                        Text(member.relation,
                            style: GoogleFonts.jetBrainsMono(
                                fontSize: 10,
                                color: AppTheme.mutedForeground)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                          color: statusColor.withValues(alpha: 0.3)),
                    ),
                    child: Text(member.status.name.toUpperCase(),
                        style: GoogleFonts.jetBrainsMono(
                            fontSize: 9,
                            color: statusColor,
                            letterSpacing: 1.5)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined,
                      size: 12, color: AppTheme.mutedForeground),
                  const SizedBox(width: 4),
                  Expanded(
                      child: Text(member.location,
                          style: GoogleFonts.jetBrainsMono(
                              fontSize: 10,
                              color: AppTheme.mutedForeground),
                          overflow: TextOverflow.ellipsis)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: member.battery / 100,
                        backgroundColor: AppTheme.secondary,
                        valueColor: AlwaysStoppedAnimation(
                            member.battery > 40
                                ? AppTheme.accent
                                : AppTheme.danger),
                        minHeight: 3,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('${member.battery}%',
                      style: GoogleFonts.jetBrainsMono(
                          fontSize: 10,
                          color: AppTheme.mutedForeground)),
                  const SizedBox(width: 12),
                  Text(member.lastSeen,
                      style: GoogleFonts.jetBrainsMono(
                          fontSize: 10,
                          color: AppTheme.mutedForeground)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _statusColor(MemberStatus s) {
    switch (s) {
      case MemberStatus.safe:
        return AppTheme.accent;
      case MemberStatus.moving:
        return AppTheme.primary;
      case MemberStatus.alert:
        return AppTheme.danger;
    }
  }
}

class _LogTile extends StatelessWidget {
  final _LogEntry entry;
  const _LogTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    Color entryColor;
    Color entryBg;
    Color entryBorder;
    switch (entry.type) {
      case _LogType.alert:
        entryColor = AppTheme.danger;
        entryBg = AppTheme.danger.withValues(alpha: 0.06);
        entryBorder = AppTheme.danger.withValues(alpha: 0.18);
        break;
      case _LogType.notify:
        entryColor = AppTheme.primary;
        entryBg = AppTheme.primary.withValues(alpha: 0.05);
        entryBorder = AppTheme.primary.withValues(alpha: 0.15);
        break;
      case _LogType.sync:
        entryColor = AppTheme.accent;
        entryBg = AppTheme.accent.withValues(alpha: 0.05);
        entryBorder = AppTheme.accent.withValues(alpha: 0.15);
        break;
    }
    return RepaintBoundary(
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: entryBg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: entryBorder),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(entry.time,
                style: GoogleFonts.jetBrainsMono(
                    fontSize: 9, color: AppTheme.mutedForeground)),
            const SizedBox(width: 8),
            Expanded(
                child: Text(entry.message,
                    style: GoogleFonts.jetBrainsMono(
                        fontSize: 10,
                        color: entryColor,
                        height: 1.4))),
          ],
        ),
      ),
    );
  }
}

class _NotConnectedView extends StatelessWidget {
  final AppLocalizations l10n;
  const _NotConnectedView({required this.l10n});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.card,
                border: Border.all(color: AppTheme.border),
              ),
              child: const Icon(Icons.bluetooth_disabled,
                  color: AppTheme.mutedForeground, size: 40),
            ),
            const SizedBox(height: 24),
            Text(l10n.glassesNotConnected,
                style: GoogleFonts.jetBrainsMono(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.foreground)),
            const SizedBox(height: 10),
            Text(l10n.connectToSeeFamily,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                    fontSize: 13,
                    color: AppTheme.secondaryFg,
                    height: 1.6)),
            const SizedBox(height: 24),
            Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(100),
                border: Border.all(color: AppTheme.border),
              ),
              child: Text(l10n.goToGlasses,
                  style: GoogleFonts.jetBrainsMono(
                      fontSize: 11,
                      color: AppTheme.primary,
                      letterSpacing: 1.5)),
            ),
          ],
        ),
      ),
    );
  }
}

class _FamilyMember {
  final int id;
  final String name, relation, avatar, location, lastSeen;
  final int battery;
  final MemberStatus status;
  final bool online;

  const _FamilyMember(this.id, this.name, this.relation, this.avatar,
      this.location, this.battery, this.lastSeen, this.status, this.online);
}

enum _LogType { sync, notify, alert }

class _LogEntry {
  final String time, message;
  final _LogType type;
  const _LogEntry(this.time, this.message, this.type);
}