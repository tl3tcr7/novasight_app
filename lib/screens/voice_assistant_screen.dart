import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import '../services/chatbot_service.dart';
import '../services/locale_service.dart';
import '../services/voice_service.dart';
import '../widgets/pulse_ring.dart';
import '../widgets/section_tag.dart';

enum AssistantState { idle, listening, thinking, speaking }

class VoiceAssistantScreen extends StatefulWidget {
  const VoiceAssistantScreen({super.key});

  @override
  State<VoiceAssistantScreen> createState() => _VoiceAssistantScreenState();
}

class _VoiceAssistantScreenState extends State<VoiceAssistantScreen>
    with TickerProviderStateMixin {
  AssistantState _state = AssistantState.idle;
  String _userText = '';
  String _novaText = '';

  late final AnimationController _waveCtrl;
  late final AnimationController _pulseCtrl;

  final _chatbot = ChatbotService();

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    _pulseCtrl.dispose();
    VoiceService.instance.stop();
    super.dispose();
  }

  Future<void> _startConversation() async {
    if (_state == AssistantState.listening) return;
    final isAr = context.read<LocaleService>().isArabic;

    // ⚠️ لو الشات بوت بيتكلم → اقفله فورًا
    if (VoiceService.instance.isSpeaking) {
      await VoiceService.instance.stop();
    }

    setState(() {
      _state = AssistantState.listening;
      _userText = '';
      _novaText = '';
    });

    // يسمع لحد ما تسكت
    final result = await VoiceService.instance.listenUntilSilence(
      isArabic: isAr,
    );

    if (!mounted) return;

    if (result == null || result.isEmpty) {
      setState(() => _state = AssistantState.idle);
      await VoiceService.instance.speak(
        isAr ? 'لم أسمعك. جرب تاني.' : 'I did not hear you. Try again.',
      );
      return;
    }

    setState(() {
      _userText = result;
      _state = AssistantState.thinking;
    });

    final answer = await _chatbot.reply(result, isArabic: isAr);

    if (!mounted) return;
    setState(() {
      _novaText = answer;
      _state = AssistantState.speaking;
    });

    // الكلام مع المقاطعة التلقائية
    await VoiceService.instance.speak(
      answer,
      interruptOnVoice: true,
    );

    if (!mounted) return;
    setState(() => _state = AssistantState.idle);
  }

  Color get _stateColor {
    switch (_state) {
      case AssistantState.idle:
        return AppTheme.primary;
      case AssistantState.listening:
        return AppTheme.accent;
      case AssistantState.thinking:
        return AppTheme.warning;
      case AssistantState.speaking:
        return AppTheme.primary;
    }
  }

  String _stateLabel(AppLocalizations l10n) {
    switch (_state) {
      case AssistantState.idle:
        return l10n.tapToSpeak;
      case AssistantState.listening:
        return l10n.listeningNow;
      case AssistantState.thinking:
        return l10n.thinking;
      case AssistantState.speaking:
        return l10n.speaking;
    }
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
        title: Text(
          l10n.voiceAssistant,
          style: GoogleFonts.jetBrainsMono(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppTheme.foreground,
          ),
        ),
      ),
      body: SizedBox.expand(
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.center,
                    radius: 1.2,
                    colors: [
                      _stateColor.withValues(alpha: 0.08),
                      AppTheme.background,
                    ],
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 20),
                          SectionTag(l10n.voiceAssistant),
                          const SizedBox(height: 6),
                          SectionHeading(l10n.voiceAssistantTitle),
                          const SizedBox(height: 8),
                          Text(
                            l10n.voiceAssistantSubtitle,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: AppTheme.secondaryFg,
                              height: 1.6,
                            ),
                          ),
                          const SizedBox(height: 40),
                          Center(child: _buildAvatarCircle()),
                          const SizedBox(height: 28),
                          Text(
                            _stateLabel(l10n),
                            textAlign: TextAlign.center,
                            style: GoogleFonts.jetBrainsMono(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: _stateColor,
                              letterSpacing: 1.5,
                            ),
                          ),
                          if (_userText.isNotEmpty) ...[
                            const SizedBox(height: 28),
                            _buildUserBubble(l10n, _userText),
                          ],
                          if (_novaText.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            _buildNovaBubble(l10n, _novaText),
                          ],
                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Center(child: _buildMicButton(l10n)),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatarCircle() {
    return AnimatedBuilder(
      animation: _pulseCtrl,
      builder: (_, __) {
        final scale = 1 + _pulseCtrl.value * 0.06;
        return SizedBox(
          width: 220,
          height: 220,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (_state == AssistantState.listening ||
                  _state == AssistantState.speaking)
                AnimatedBuilder(
                  animation: _pulseCtrl,
                  builder: (_, __) {
                    return Container(
                      width: 200 + _pulseCtrl.value * 30,
                      height: 200 + _pulseCtrl.value * 30,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _stateColor.withValues(
                              alpha: 1 - _pulseCtrl.value),
                          width: 2,
                        ),
                      ),
                    );
                  },
                ),
              Transform.scale(
                scale: scale,
                child: Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        _stateColor.withValues(alpha: 0.3),
                        _stateColor.withValues(alpha: 0.1),
                      ],
                    ),
                    border: Border.all(color: _stateColor, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: _stateColor.withValues(alpha: 0.35),
                        blurRadius: 40,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: const Center(child: PulseRing(size: 12)),
                ),
              ),
              if (_state == AssistantState.listening ||
                  _state == AssistantState.speaking)
                AnimatedBuilder(
                  animation: _waveCtrl,
                  builder: (_, __) {
                    return CustomPaint(
                      size: const Size(200, 200),
                      painter: _WavePainter(_waveCtrl.value, _stateColor),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildUserBubble(AppLocalizations l10n, String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppTheme.accent.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.youSaid,
            style: GoogleFonts.jetBrainsMono(
              fontSize: 9,
              color: AppTheme.accent,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            text,
            style: GoogleFonts.inter(
              fontSize: 14,
              color: AppTheme.foreground,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNovaBubble(AppLocalizations l10n, String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppTheme.primary.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const PulseRing(size: 4),
              const SizedBox(width: 8),
              Text(
                l10n.novaSays,
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 9,
                  color: AppTheme.primary,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            text,
            style: GoogleFonts.inter(
              fontSize: 14,
              color: AppTheme.foreground,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMicButton(AppLocalizations l10n) {
    final isListening = _state == AssistantState.listening;

    return GestureDetector(
      onTap: isListening
          ? () async {
        await VoiceService.instance.stop();
        if (mounted) {
          setState(() => _state = AssistantState.idle);
        }
      }
          : _startConversation,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: 88,
        height: 88,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isListening
              ? AppTheme.danger.withValues(alpha: 0.15)
              : AppTheme.primary,
          border: Border.all(
            color: isListening ? AppTheme.danger : AppTheme.primary,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: (isListening ? AppTheme.danger : AppTheme.primary)
                  .withValues(alpha: 0.4),
              blurRadius: 30,
              spreadRadius: 4,
            ),
          ],
        ),
        child: Icon(
          isListening ? Icons.stop : Icons.mic,
          color: isListening ? AppTheme.danger : AppTheme.primaryFg,
          size: 36,
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  final double progress;
  final Color color;

  _WavePainter(this.progress, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..color = color.withValues(alpha: 0.5)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    const barCount = 12;
    final radius = size.width / 2 - 20;

    for (int i = 0; i < barCount; i++) {
      final angle = (i / barCount) * 2 * math.pi + progress * 2 * math.pi;
      final heightFactor =
          0.5 + (math.sin(progress * 2 * math.pi + i) + 1) * 0.5;
      final length = 10 + heightFactor * 20;

      final start = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );
      final end = Offset(
        center.dx + math.cos(angle) * (radius + length),
        center.dy + math.sin(angle) * (radius + length),
      );
      canvas.drawLine(start, end, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WavePainter old) =>
      old.progress != progress || old.color != color;
}