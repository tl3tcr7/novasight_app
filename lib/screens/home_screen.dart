import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:vibration/vibration.dart';
import '../theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import '../widgets/pulse_ring.dart';
import '../widgets/section_tag.dart';
import '../widgets/voice_command_sheet.dart';
import '../services/glasses_service.dart';
import '../services/user_service.dart';
import '../services/locale_service.dart';
import '../services/voice_service.dart';
import 'sos_screen.dart';
import 'haptic_screen.dart';
import 'voice_assistant_screen.dart';
import 'settings_screen.dart';
import 'live_detection_screen.dart';
import 'ocr_reader_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  int _activeFeature = 0;
  static bool _hasSpokenWelcome = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_hasSpokenWelcome && mounted) {
        _hasSpokenWelcome = true;
        final isArabic = context.read<LocaleService>().isArabic;
        VoiceService.instance.speak(
          isArabic
              ? 'مرحباً بك في NovaSight. يمكنك التحكم في جميع الوظائف بصوتك. انقر في أي مكان بالشاشة وتحدث بأمرك.'
              : 'Welcome to NovaSight. All actions are voice operable. Tap anywhere on screen to speak.',
        );
      }
    });
  }

  void _openVoiceListener() {
    Vibration.hasVibrator().then((hasVib) {
      if (hasVib == true) Vibration.vibrate(duration: 80);
    });
    VoiceCommandSheet.show(
      context,
      isArabic: context.read<LocaleService>().isArabic,
    );
  }

  static const List<_Feature> _features = [
    _Feature(
      label: 'SCENE_DESCRIPTION',
      title: 'Real-Time Scene Analysis',
      description: 'AI processes visual data 60 times per second, narrating your environment.',
      stat: '60 fps',
      statLabel: 'PROCESSING RATE',
      icon: Icons.visibility_outlined,
    ),
    _Feature(
      label: 'NAVIGATION',
      title: 'Intelligent Navigation',
      description: 'Turn-by-turn audio guidance with real-time obstacle detection.',
      stat: '0.3 m',
      statLabel: 'OBSTACLE DETECTION',
      icon: Icons.navigation_outlined,
    ),
    _Feature(
      label: 'OBJECT_RECOGNITION',
      title: 'Object & Text Recognition',
      description: 'Read menus, price tags, street signs, and faces of known contacts.',
      stat: '98.7%',
      statLabel: 'ACCURACY RATE',
      icon: Icons.crop_free_outlined,
    ),
    _Feature(
      label: 'VOICE_CONTROL',
      title: 'Conversational AI',
      description: 'Ask questions naturally. The onboard LLM responds in under 200ms.',
      stat: '< 200ms',
      statLabel: 'RESPONSE LATENCY',
      icon: Icons.mic_none_outlined,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onDoubleTap: _openVoiceListener,
        onLongPress: _openVoiceListener,
        child: SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildVoiceAccessibilityBanner(l10n),
                _buildWelcomeBanner(l10n),
                _buildGlassesStatus(l10n),
                _buildQuickActions(l10n),
                _buildLiveStats(l10n),
                _buildHero(l10n),
                _buildFeatures(l10n),
                _buildFooter(),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVoiceAccessibilityBanner(AppLocalizations l10n) {
    return Container(
      margin: const EdgeInsets.only(left: 20, right: 20, top: 12, bottom: 4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _openVoiceListener,
          borderRadius: BorderRadius.circular(AppTheme.radius),
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.primary.withValues(alpha: 0.22),
                  AppTheme.card,
                ],
              ),
              borderRadius: BorderRadius.circular(AppTheme.radius),
              border: Border.all(color: AppTheme.primary, width: 2),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    color: AppTheme.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.mic, color: AppTheme.primaryFg, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.isArabic ? 'التحكم الصوتي الشامل للمكفوفين 🎙️' : 'Full Voice Control for Blind 🎙️',
                        style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.foreground),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.isArabic ? 'انقر هنا أو مرتين بالشاشة لتشغيل أي أمر بصوتك' : 'Tap here or double-tap anywhere to speak',
                        style: GoogleFonts.cairo(fontSize: 11, color: AppTheme.primary, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios, color: AppTheme.primary, size: 14),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeBanner(AppLocalizations l10n) {
    final username = context.select<UserService, String>((s) => s.username);
    final initials = _getInitials(username);

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [
                AppTheme.primary.withValues(alpha: 0.3),
                AppTheme.accent.withValues(alpha: 0.2),
              ]),
              border: Border.all(color: AppTheme.primary.withValues(alpha: 0.5), width: 1.5),
            ),
            child: Center(
              child: Text(initials, style: GoogleFonts.jetBrainsMono(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.primaryFg)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.goodEvening, style: GoogleFonts.inter(fontSize: 12, color: AppTheme.mutedForeground)),
                Text(username, style: GoogleFonts.jetBrainsMono(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.foreground)),
              ],
            ),
          ),
          GestureDetector(
            onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
            },
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(shape: BoxShape.circle, color: AppTheme.card, border: Border.all(color: AppTheme.border)),
              child: const Icon(Icons.settings_outlined, color: AppTheme.primary, size: 18),
            ),
          ),
        ],
      ),
    );
  }

  String _getInitials(String name) {
    if (name.isEmpty) return '?';
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
  }

  Widget _buildGlassesStatus(AppLocalizations l10n) {
    final isConnected = context.select<GlassesService, bool>((s) => s.isConnected);
    final glassesName = context.select<GlassesService, String?>((s) => s.connected?.name);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isConnected
              ? [AppTheme.accent.withValues(alpha: 0.12), AppTheme.card]
              : [AppTheme.danger.withValues(alpha: 0.08), AppTheme.card],
        ),
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(
            color: isConnected
                ? AppTheme.accent.withValues(alpha: 0.4)
                : AppTheme.danger.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          PulseRing(size: 6, color: isConnected ? AppTheme.accent : AppTheme.mutedForeground),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('NOVASIGHT GLASSES', style: GoogleFonts.jetBrainsMono(fontSize: 9, color: AppTheme.mutedForeground, letterSpacing: 2)),
                Text(
                  isConnected ? (glassesName ?? l10n.connected) : l10n.notConnected,
                  style: GoogleFonts.jetBrainsMono(fontSize: 13, fontWeight: FontWeight.w600, color: isConnected ? AppTheme.accent : AppTheme.danger),
                ),
              ],
            ),
          ),
          if (isConnected) ...[
            _miniStat(Icons.battery_full, '84%'),
            const SizedBox(width: 8),
            _miniStat(Icons.wifi, 'Strong'),
          ],
        ],
      ),
    );
  }

  Widget _miniStat(IconData icon, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: AppTheme.secondary, borderRadius: BorderRadius.circular(6)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppTheme.accent, size: 11),
          const SizedBox(width: 4),
          Text(value, style: GoogleFonts.jetBrainsMono(fontSize: 10, color: AppTheme.foreground)),
        ],
      ),
    );
  }

  Widget _buildQuickActions(AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.quickActions, style: GoogleFonts.jetBrainsMono(fontSize: 10, color: AppTheme.primary, letterSpacing: 2)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _quickAction(
                  icon: Icons.sos,
                  label: l10n.sos,
                  sublabel: l10n.emergency,
                  color: AppTheme.danger,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SosScreen())),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _quickAction(
                  icon: Icons.vibration,
                  label: l10n.sense,
                  sublabel: l10n.haptic,
                  color: AppTheme.accent,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HapticScreen())),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _quickAction(
                  icon: Icons.mic,
                  label: l10n.voice,
                  sublabel: l10n.navigate,
                  color: AppTheme.primary,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VoiceAssistantScreen())),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _quickAction(
                  icon: Icons.camera_alt_outlined,
                  label: 'SAFEPATH',
                  sublabel: 'AI Vision',
                  color: AppTheme.primary,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LiveDetectionScreen())),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _quickAction(
                  icon: Icons.document_scanner_outlined,
                  label: 'READ4ALL',
                  sublabel: 'Smart OCR',
                  color: AppTheme.accent,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OcrReaderScreen())),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _quickAction({
    required IconData icon,
    required String label,
    required String sublabel,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppTheme.radius),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Column(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.15),
                border: Border.all(color: color.withValues(alpha: 0.4)),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(height: 8),
            Text(label, style: GoogleFonts.jetBrainsMono(fontSize: 10, fontWeight: FontWeight.w700, color: color, letterSpacing: 1.5)),
            Text(sublabel, style: GoogleFonts.jetBrainsMono(fontSize: 8, color: AppTheme.mutedForeground, letterSpacing: 1)),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveStats(AppLocalizations l10n) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          _statCell('2.4 km', l10n.today),
          _divider(),
          _statCell('18 min', l10n.active),
          _divider(),
          _statCell('3', l10n.saved),
          _divider(),
          _statCell('98', l10n.safety),
        ],
      ),
    );
  }

  Widget _statCell(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: GoogleFonts.jetBrainsMono(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.primary)),
          const SizedBox(height: 2),
          Text(label, style: GoogleFonts.jetBrainsMono(fontSize: 8, color: AppTheme.mutedForeground, letterSpacing: 1.5)),
        ],
      ),
    );
  }

  Widget _divider() {
    return Container(width: 1, height: 22, color: AppTheme.border);
  }

  Widget _buildHero(AppLocalizations l10n) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 40),
      decoration: BoxDecoration(
        color: AppTheme.background,
        gradient: RadialGradient(
          center: Alignment.center,
          radius: 1.2,
          colors: [
            AppTheme.primary.withValues(alpha: 0.06),
            AppTheme.background,
          ],
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(100),
              border: Border.all(color: AppTheme.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const PulseRing(size: 6),
                const SizedBox(width: 8),
                Text(
                  'NOW AVAILABLE — GEN 3 HARDWARE',
                  style: GoogleFonts.jetBrainsMono(fontSize: 10, color: AppTheme.primary, letterSpacing: 2),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Text(
            l10n.heroTitle,
            textAlign: TextAlign.center,
            style: GoogleFonts.jetBrainsMono(fontSize: 42, fontWeight: FontWeight.w700, color: AppTheme.foreground, height: 1.1),
          ),
          const SizedBox(height: 20),
          Text(
            l10n.heroSubtitle,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontSize: 14, color: AppTheme.secondaryFg, height: 1.6),
          ),
          const SizedBox(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              StatCard(value: '2.8M', label: l10n.users),
              StatCard(value: '140+', label: l10n.countries),
              StatCard(value: '99.1%', label: l10n.uptime),
            ],
          ),
          const SizedBox(height: 32),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radius),
            child: Image.network(
              'https://images.unsplash.com/photo-1562330744-0e81c1e9dd88?w=800&h=400&fit=crop&auto=format',
              height: 220,
              width: double.infinity,
              fit: BoxFit.cover,
              color: Colors.black.withValues(alpha: 0.35),
              colorBlendMode: BlendMode.darken,
              errorBuilder: (_, __, ___) => Container(
                height: 220,
                color: AppTheme.card,
                child: const Center(child: Icon(Icons.image_outlined, color: AppTheme.mutedForeground, size: 48)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatures(AppLocalizations l10n) {
    final feat = _features[_activeFeature];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTag(l10n.capabilities),
          const SizedBox(height: 8),
          SectionHeading(l10n.builtForWorld),
          const SizedBox(height: 32),
          Column(
            children: List.generate(_features.length, (i) {
              final f = _features[i];
              final active = i == _activeFeature;
              return GestureDetector(
                onTap: () => setState(() => _activeFeature = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: active ? AppTheme.card : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                    border: Border.all(color: active ? AppTheme.border : Colors.transparent),
                  ),
                  child: Row(
                    children: [
                      Icon(f.icon, color: active ? AppTheme.primary : AppTheme.mutedForeground, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(f.title, style: GoogleFonts.inter(fontSize: 13, color: active ? AppTheme.cardForeground : AppTheme.mutedForeground)),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Container(
              key: ValueKey(_activeFeature),
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.card,
                borderRadius: BorderRadius.circular(AppTheme.radius),
                border: Border.all(color: AppTheme.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(feat.title, style: GoogleFonts.jetBrainsMono(fontSize: 20, fontWeight: FontWeight.w700, color: AppTheme.foreground)),
                  const SizedBox(height: 12),
                  Text(feat.description, style: GoogleFonts.inter(fontSize: 14, color: AppTheme.secondaryFg, height: 1.6)),
                  const SizedBox(height: 20),
                  const Divider(color: AppTheme.border),
                  const SizedBox(height: 12),
                  Text(feat.stat, style: GoogleFonts.jetBrainsMono(fontSize: 32, fontWeight: FontWeight.w700, color: AppTheme.accent)),
                  Text(feat.statLabel, style: GoogleFonts.jetBrainsMono(fontSize: 10, color: AppTheme.mutedForeground, letterSpacing: 2)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppTheme.border))),
      child: Column(
        children: [
          Row(
            children: [
              const PulseRing(size: 6),
              const SizedBox(width: 8),
              Text('NovaSight', style: GoogleFonts.jetBrainsMono(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.primary, letterSpacing: 3)),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '© 2027 NovaSight Technologies.',
            style: GoogleFonts.jetBrainsMono(fontSize: 10, color: AppTheme.mutedForeground, height: 1.6),
          ),
        ],
      ),
    );
  }
}

class _Feature {
  final String label, title, description, stat, statLabel;
  final IconData icon;
  const _Feature({
    required this.label,
    required this.title,
    required this.description,
    required this.stat,
    required this.statLabel,
    required this.icon,
  });
}