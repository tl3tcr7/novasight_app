import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import '../widgets/pulse_ring.dart';
import '../widgets/section_tag.dart';
import '../services/glasses_service.dart';

class BluetoothScreen extends StatefulWidget {
  const BluetoothScreen({super.key});

  @override
  State<BluetoothScreen> createState() => _BluetoothScreenState();
}

class _BluetoothScreenState extends State<BluetoothScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<GlassesService>().startScan();
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return const Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: _BluetoothBody(),
      ),
    );
  }
}

class _BluetoothBody extends StatelessWidget {
  const _BluetoothBody();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          SectionTag(l10n.bluetoothPairing),
          const SizedBox(height: 6),
          SectionHeading(l10n.connectYourGlasses),
          const SizedBox(height: 8),
          Text(l10n.bluetoothSubtitle,
              style: GoogleFonts.inter(
                  fontSize: 13,
                  color: AppTheme.secondaryFg,
                  height: 1.6)),
          const SizedBox(height: 20),
          const _StatusCard(),
          const SizedBox(height: 16),
          const _ScanControls(),
          const SizedBox(height: 16),
          const _DeviceList(),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final service = context.watch<GlassesService>();
    final connected = service.connected;
    final isConnected = connected != null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(
            color: isConnected
                ? AppTheme.accent.withValues(alpha: 0.4)
                : AppTheme.border),
      ),
      child: Row(
        children: [
          PulseRing(
            size: 6,
            color:
            isConnected ? AppTheme.accent : AppTheme.mutedForeground,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.connectionStatus.toUpperCase(),
                    style: GoogleFonts.jetBrainsMono(
                        fontSize: 10,
                        color: AppTheme.mutedForeground,
                        letterSpacing: 2)),
                Text(
                  isConnected ? l10n.connected : l10n.notConnected,
                  style: GoogleFonts.jetBrainsMono(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: isConnected
                          ? AppTheme.accent
                          : AppTheme.danger),
                ),
                if (isConnected)
                  Text(connected.name,
                      style: GoogleFonts.jetBrainsMono(
                          fontSize: 11, color: AppTheme.secondaryFg)),
              ],
            ),
          ),
          if (isConnected)
            GestureDetector(
              onTap: service.disconnect,
              child: Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.danger.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: AppTheme.danger.withValues(alpha: 0.35)),
                ),
                child: Text(l10n.disconnect,
                    style: GoogleFonts.jetBrainsMono(
                        fontSize: 9,
                        color: AppTheme.danger,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.5)),
              ),
            ),
        ],
      ),
    );
  }
}

class _ScanControls extends StatelessWidget {
  const _ScanControls();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isScanning =
    context.select<GlassesService, bool>((s) => s.isScanning);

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
          Row(
            children: [
              Text(l10n.nearbyDevices,
                  style: GoogleFonts.jetBrainsMono(
                      fontSize: 10,
                      color: AppTheme.primary,
                      letterSpacing: 2)),
              const Spacer(),
              if (isScanning)
                Text(l10n.scanning,
                    style: GoogleFonts.jetBrainsMono(
                        fontSize: 9, color: AppTheme.accent)),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: GestureDetector(
              onTap: () {
                final s = context.read<GlassesService>();
                isScanning ? s.stopScan() : s.startScan();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: isScanning
                      ? AppTheme.danger.withValues(alpha: 0.15)
                      : AppTheme.primary,
                  borderRadius: BorderRadius.circular(AppTheme.radius),
                  border: isScanning
                      ? Border.all(
                      color: AppTheme.danger.withValues(alpha: 0.4))
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (isScanning)
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor:
                          AlwaysStoppedAnimation(AppTheme.danger),
                        ),
                      )
                    else
                      const Icon(Icons.bluetooth_searching,
                          size: 16, color: AppTheme.primaryFg),
                    const SizedBox(width: 8),
                    Text(
                      isScanning ? l10n.stopScan : l10n.scanForGlasses,
                      style: GoogleFonts.jetBrainsMono(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isScanning
                              ? AppTheme.danger
                              : AppTheme.primaryFg,
                          letterSpacing: 2),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviceList extends StatelessWidget {
  const _DeviceList();

  @override
  Widget build(BuildContext context) {
    final found =
    context.select<GlassesService, List<GlassesDevice>>((s) => s.found);
    final connectedId = context.select<GlassesService, String?>(
            (s) => s.connected?.device?.remoteId.toString());

    if (found.isEmpty) return const _EmptyState();

    return Column(
      children: found.map((g) {
        final isConnected =
            connectedId == g.device?.remoteId.toString();
        return _DeviceTile(
          key: ValueKey(g.device?.remoteId.toString() ?? g.name),
          g: g,
          isConnected: isConnected,
        );
      }).toList(),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isScanning =
    context.select<GlassesService, bool>((s) => s.isScanning);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        children: [
          const Icon(Icons.bluetooth_disabled,
              color: AppTheme.mutedForeground, size: 36),
          const SizedBox(height: 12),
          Text(
            isScanning ? l10n.searchingForGlasses : l10n.tapToBegin,
            textAlign: TextAlign.center,
            style: GoogleFonts.jetBrainsMono(
                fontSize: 12, color: AppTheme.mutedForeground),
          ),
        ],
      ),
    );
  }
}

class _DeviceTile extends StatelessWidget {
  final GlassesDevice g;
  final bool isConnected;

  const _DeviceTile({
    super.key,
    required this.g,
    required this.isConnected,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return RepaintBoundary(
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.card,
          borderRadius: BorderRadius.circular(AppTheme.radius),
          border: Border.all(
              color: isConnected ? AppTheme.accent : AppTheme.border),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.secondary,
                border: Border.all(
                    color: isConnected
                        ? AppTheme.accent.withValues(alpha: 0.5)
                        : AppTheme.border),
              ),
              child: Icon(Icons.visibility_outlined,
                  color: isConnected ? AppTheme.accent : AppTheme.primary,
                  size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(g.name,
                      style: GoogleFonts.jetBrainsMono(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.foreground)),
                  Text('RSSI ${g.rssi} dBm',
                      style: GoogleFonts.jetBrainsMono(
                          fontSize: 10,
                          color: AppTheme.mutedForeground)),
                ],
              ),
            ),
            GestureDetector(
              onTap: () async {
                final s = context.read<GlassesService>();
                if (isConnected) {
                  await s.disconnect();
                } else {
                  final ok = await s.connect(g);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: AppTheme.card,
                      content: Text(
                        ok ? l10n.connectedCheck : l10n.connectionFailed,
                        style: GoogleFonts.jetBrainsMono(
                            fontSize: 12,
                            color: ok
                                ? AppTheme.accent
                                : AppTheme.danger),
                      ),
                    ),
                  );
                }
              },
              child: Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isConnected
                      ? AppTheme.danger.withValues(alpha: 0.12)
                      : AppTheme.primary,
                  borderRadius: BorderRadius.circular(8),
                  border: isConnected
                      ? Border.all(
                      color: AppTheme.danger.withValues(alpha: 0.35))
                      : null,
                ),
                child: Text(
                  isConnected ? l10n.disconnect : l10n.connect,
                  style: GoogleFonts.jetBrainsMono(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color:
                      isConnected ? AppTheme.danger : AppTheme.primaryFg,
                      letterSpacing: 1.5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}