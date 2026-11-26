import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import '../widgets/section_tag.dart';
import '../services/voice_service.dart';
import '../services/geocoding_service.dart';
import '../utils/map_launcher.dart';

class VoiceScreen extends StatefulWidget {
  const VoiceScreen({super.key});

  @override
  State<VoiceScreen> createState() => _VoiceScreenState();
}

class _VoiceScreenState extends State<VoiceScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  bool _listening = false;
  String _lastHeard = '';
  String _statusKey = 'tap';

  Future<void> _startListening(AppLocalizations l10n) async {
    if (_listening) return;
    setState(() {
      _listening = true;
      _statusKey = 'listening';
    });

    final result = await VoiceService.instance
        .listenOnce(isArabic: l10n.isArabic);

    if (!mounted) return;
    setState(() {
      _listening = false;
      _lastHeard = result ?? l10n.nothingHeard;
      _statusKey = result == null ? 'tryAgain' : 'searching';
    });

    if (result == null || result.isEmpty) {
      await VoiceService.instance.speak(l10n.didNotCatch);
      return;
    }

    final point = await GeocodingService.searchPlace(result);

    if (!mounted) return;
    if (point == null) {
      setState(() => _statusKey = 'notFound');
      await VoiceService.instance.speak(l10n.couldNotFind);
      return;
    }

    setState(() => _statusKey = 'opening');
    await VoiceService.instance.speak(
        l10n.isArabic
            ? 'جاري فتح الاتجاهات إلى $result'
            : 'Opening directions to $result');
    await MapLauncher.openDirectionsCoords(
      destLat: point.latitude,
      destLng: point.longitude,
    );
  }

  String _statusText(AppLocalizations l10n) {
    switch (_statusKey) {
      case 'listening':
        return l10n.listening;
      case 'searching':
        return l10n.searching;
      case 'tryAgain':
        return l10n.tryAgain;
      case 'notFound':
        return l10n.placeNotFound;
      case 'opening':
        return l10n.openingDirections;
      default:
        return l10n.tapMicAndSay;
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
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
              SectionTag(l10n.voiceNavigation),
              const SizedBox(height: 6),
              SectionHeading(l10n.justSayWhere),
              const SizedBox(height: 8),
              Text(l10n.voiceSubtitle,
                  style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppTheme.secondaryFg,
                      height: 1.6)),
              const SizedBox(height: 40),
              Center(
                child: GestureDetector(
                  onTap: () => _startListening(l10n),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 160,
                    height: 160,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _listening
                          ? AppTheme.danger.withValues(alpha: 0.15)
                          : AppTheme.primary.withValues(alpha: 0.1),
                      border: Border.all(
                        color: _listening
                            ? AppTheme.danger
                            : AppTheme.primary,
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: (_listening
                              ? AppTheme.danger
                              : AppTheme.primary)
                              .withValues(alpha: 0.35),
                          blurRadius: 30,
                          spreadRadius: _listening ? 6 : 0,
                        ),
                      ],
                    ),
                    child: Icon(
                      _listening ? Icons.mic : Icons.mic_none,
                      size: 64,
                      color: _listening
                          ? AppTheme.danger
                          : AppTheme.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Center(
                child: Text(
                  _statusText(l10n),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 13,
                    color: AppTheme.secondaryFg,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              if (_lastHeard.isNotEmpty)
                Container(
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
                      Text(l10n.lastHeard,
                          style: GoogleFonts.jetBrainsMono(
                              fontSize: 10,
                              color: AppTheme.primary,
                              letterSpacing: 2)),
                      const SizedBox(height: 8),
                      Text('"$_lastHeard"',
                          style: GoogleFonts.inter(
                              fontSize: 14,
                              color: AppTheme.foreground,
                              fontStyle: FontStyle.italic)),
                    ],
                  ),
                ),
              const SizedBox(height: 24),
              _examplesCard(l10n),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _examplesCard(AppLocalizations l10n) {
    final examples = l10n.isArabic
        ? const [
      'وديني أقرب صيدلية',
      'اذهب إلى برج القاهرة',
      'أقرب كافيه فين',
      'الاتجاهات لمحطة القطار',
    ]
        : const [
      'Take me to the nearest pharmacy',
      'Navigate to Cairo Tower',
      'Find the closest coffee shop',
      'Directions to the train station',
    ];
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
          Text(l10n.trySaying,
              style: GoogleFonts.jetBrainsMono(
                  fontSize: 10, color: AppTheme.primary, letterSpacing: 2)),
          const SizedBox(height: 12),
          ...examples.map((e) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.record_voice_over,
                    color: AppTheme.accent, size: 14),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('"$e"',
                      style: GoogleFonts.inter(
                          fontSize: 12.5,
                          color: AppTheme.secondaryFg,
                          height: 1.5)),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }
}