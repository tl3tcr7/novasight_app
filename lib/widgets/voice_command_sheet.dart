import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vibration/vibration.dart';
import '../theme/app_theme.dart';
import '../services/voice_service.dart';
import '../services/voice_navigation_service.dart'; // 👈 ضروري جداً
import 'pulse_ring.dart';

class VoiceCommandSheet extends StatefulWidget {
  final bool isArabic;
  final Function(int tabIndex)? onSwitchTab;

  const VoiceCommandSheet({
    super.key,
    required this.isArabic,
    this.onSwitchTab,
  });

  static Future<void> show(
      BuildContext context, {
        required bool isArabic,
        Function(int tabIndex)? onSwitchTab,
      }) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => VoiceCommandSheet(
        isArabic: isArabic,
        onSwitchTab: onSwitchTab,
      ),
    );
  }

  @override
  State<VoiceCommandSheet> createState() => _VoiceCommandSheetState();
}

class _VoiceCommandSheetState extends State<VoiceCommandSheet> {
  bool _isListening = false;
  String _statusMessage = 'اضغط المايك وتحدث بأي أمر...';
  String _recognizedText = '';

  @override
  void initState() {
    super.initState();
    _startListening();
  }

  Future<void> _startListening() async {
    setState(() {
      _isListening = true;
      _statusMessage = widget.isArabic ? 'أنا سامعك، اتفضل اطلب...' : 'Listening to your command...';
      _recognizedText = '';
    });

    final hasVib = await Vibration.hasVibrator();
    if (hasVib) {
      Vibration.vibrate(duration: 100);
    }

    final heard = await VoiceService.instance.listenUntilSilence(
      isArabic: widget.isArabic,
    );

    if (!mounted) return;

    if (heard != null && heard.trim().isNotEmpty) {
      setState(() {
        _isListening = false;
        _recognizedText = heard;
        _statusMessage = 'جارٍ تنفيذ أمرك...';
      });

      // حل مشكلة الـ Context
      final navContext = Navigator.of(context).context;
      Navigator.pop(context);

      if (navContext.mounted) {
        await VoiceNavigationService.instance.handleVoiceCommand(
          context: navContext,
          rawCommand: heard,
          isArabic: widget.isArabic,
          onSwitchTab: widget.onSwitchTab,
        );
      }
    } else {
      setState(() {
        _isListening = false;
        _statusMessage = widget.isArabic ? 'لم أسمعك جيداً. اضغط للتحدث مجدداً.' : 'Did not catch that. Tap to retry.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: AppTheme.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: AppTheme.border, width: 2),
        boxShadow: const [AppTheme.glowShadow],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.mutedForeground.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            widget.isArabic ? 'الموجه الصوتي الذكي • NovaSight' : 'NovaSight Voice Commander',
            style: GoogleFonts.cairo(
              color: AppTheme.foreground,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _statusMessage,
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(
              color: _isListening ? AppTheme.accent : AppTheme.secondaryFg,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (_recognizedText.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.card,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.primary.withValues(alpha: 0.3)),
              ),
              child: Text(
                '"$_recognizedText"',
                style: GoogleFonts.cairo(
                  color: AppTheme.primary,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
          const SizedBox(height: 32),
          GestureDetector(
            onTap: _isListening ? null : _startListening,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (_isListening)
                  const PulseRing(
                    color: AppTheme.primary,
                    size: 130,
                  ),
                Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    color: _isListening ? AppTheme.primary : AppTheme.card,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _isListening ? AppTheme.accent : AppTheme.primary,
                      width: 3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primary.withValues(alpha: _isListening ? 0.6 : 0.2),
                        blurRadius: 30,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: Icon(
                    _isListening ? Icons.mic : Icons.mic_none,
                    color: _isListening ? AppTheme.primaryFg : AppTheme.primary,
                    size: 44,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Text(
            widget.isArabic ? 'أمثلة لما يمكنك قوله بصوتك:' : 'Examples of what you can say:',
            style: GoogleFonts.jetBrainsMono(
              color: AppTheme.mutedForeground,
              fontSize: 11,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _commandChip(widget.isArabic ? '📷 افتح الكاميرا' : '📷 Open Camera'),
              _commandChip(widget.isArabic ? '📄 اقرأ لي' : '📄 Read text'),
              _commandChip(widget.isArabic ? '🗺️ الخريطة' : '🗺️ Map'),
              _commandChip(widget.isArabic ? '🚨 طوارئ' : '🚨 SOS'),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _commandChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.secondary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Text(
        label,
        style: GoogleFonts.cairo(
          color: AppTheme.foreground,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}