import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import '../services/chatbot_service.dart';
import '../services/locale_service.dart';
import '../services/voice_service.dart';
import '../widgets/pulse_ring.dart';

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final _chatbot = ChatbotService();

  bool _voiceMode = false;
  bool _listening = false;

  @override
  void initState() {
    super.initState();
    _chatbot.addListener(_onChatbotUpdate);
  }

  @override
  void dispose() {
    _chatbot.removeListener(_onChatbotUpdate);
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onChatbotUpdate() {
    if (mounted) setState(() {});
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send(String text) async {
    if (text.trim().isEmpty) return;
    _controller.clear();

    final isAr = context.read<LocaleService>().isArabic;

    // ⚠️ لو الشات بوت بيتكلم → اقفله
    if (VoiceService.instance.isSpeaking) {
      await VoiceService.instance.stop();
    }

    await _chatbot.reply(
      text,
      isArabic: isAr,
      speakReply: _voiceMode,
    );
  }

  Future<void> _startVoiceInput() async {
    if (_listening) return;
    final isAr = context.read<LocaleService>().isArabic;

    // ⚠️ لو الشات بوت بيتكلم → اقفله
    if (VoiceService.instance.isSpeaking) {
      await VoiceService.instance.stop();
    }

    setState(() => _listening = true);

    // يسمع لحد ما تسكت
    final result = await VoiceService.instance.listenUntilSilence(
      isArabic: isAr,
    );

    if (!mounted) return;
    setState(() => _listening = false);

    if (result != null && result.isNotEmpty) {
      await _send(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final messages = _chatbot.messages;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.foreground),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            const PulseRing(size: 5),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.assistant,
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.foreground,
                  ),
                ),
                Text(
                  l10n.onlineStatus,
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 9,
                    color: AppTheme.accent,
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: l10n.voice,
            icon: Icon(
              _voiceMode ? Icons.volume_up : Icons.volume_off,
              color: _voiceMode
                  ? AppTheme.accent
                  : AppTheme.mutedForeground,
            ),
            onPressed: () => setState(() => _voiceMode = !_voiceMode),
          ),
          IconButton(
            tooltip: l10n.clearChat,
            icon: const Icon(Icons.delete_outline,
                color: AppTheme.mutedForeground),
            onPressed: () {
              _chatbot.clear();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: messages.isEmpty
                  ? _buildWelcome(l10n)
                  : ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(16),
                itemCount: messages.length,
                itemBuilder: (_, i) => _Bubble(
                  message: messages[i],
                  isArabic: l10n.isArabic,
                ),
              ),
            ),
            if (_chatbot.isThinking)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    const PulseRing(size: 4, color: AppTheme.accent),
                    const SizedBox(width: 10),
                    Text(
                      l10n.aiThinking,
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 11,
                        color: AppTheme.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
            _buildInput(l10n),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcome(AppLocalizations l10n) {
    final quick = l10n.isArabic
        ? const [
      'إزاي أوصل النظارة؟',
      'إيه هي الحاسة السادسة؟',
      'عايز أروح مكان',
      'طوارئ',
    ]
        : const [
      'How do I connect glasses?',
      'What is Sixth Sense?',
      'Take me to a place',
      'Emergency',
    ];

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          Center(
            child: Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [
                  AppTheme.primary.withValues(alpha: 0.25),
                  AppTheme.accent.withValues(alpha: 0.15),
                ]),
                border: Border.all(
                    color: AppTheme.primary.withValues(alpha: 0.5)),
              ),
              child: const Center(child: PulseRing(size: 8)),
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: Text(
              l10n.welcomeChat,
              style: GoogleFonts.jetBrainsMono(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.foreground,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              l10n.chatSubtitle,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: AppTheme.secondaryFg,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 32),
          Text(
            l10n.quickQuestions.toUpperCase(),
            style: GoogleFonts.jetBrainsMono(
              fontSize: 10,
              color: AppTheme.primary,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 12),
          ...quick.map((q) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GestureDetector(
              onTap: () => _send(q),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppTheme.card,
                  borderRadius:
                  BorderRadius.circular(AppTheme.radius),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.chat_bubble_outline,
                        color: AppTheme.primary, size: 14),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        q,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: AppTheme.foreground,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildInput(AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: const BoxDecoration(
        color: AppTheme.card,
        border: Border(top: BorderSide(color: AppTheme.border)),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: _startVoiceInput,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _listening
                    ? AppTheme.danger.withValues(alpha: 0.15)
                    : AppTheme.secondary,
                border: Border.all(
                  color: _listening ? AppTheme.danger : AppTheme.border,
                ),
              ),
              child: Icon(
                _listening ? Icons.mic : Icons.mic_none,
                color: _listening ? AppTheme.danger : AppTheme.primary,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _controller,
              style: GoogleFonts.inter(
                  color: AppTheme.foreground, fontSize: 14),
              cursorColor: AppTheme.primary,
              textInputAction: TextInputAction.send,
              onSubmitted: _send,
              decoration: InputDecoration(
                hintText: l10n.typeMessage,
                hintStyle: GoogleFonts.inter(
                    color: AppTheme.mutedForeground, fontSize: 13),
                filled: true,
                fillColor: AppTheme.secondary,
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: AppTheme.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: AppTheme.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide:
                  const BorderSide(color: AppTheme.primary, width: 1.4),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => _send(_controller.text),
            child: Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.primary,
              ),
              child: const Icon(Icons.send_rounded,
                  color: AppTheme.primaryFg, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final ChatMessage message;
  final bool isArabic;

  const _Bubble({required this.message, required this.isArabic});

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;

    return Align(
      alignment: isUser
          ? (isArabic ? Alignment.centerLeft : Alignment.centerRight)
          : (isArabic ? Alignment.centerRight : Alignment.centerLeft),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: isUser ? AppTheme.primary : AppTheme.card,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 16),
          ),
          border: isUser ? null : Border.all(color: AppTheme.border),
        ),
        child: Text(
          message.text,
          style: GoogleFonts.inter(
            fontSize: 13.5,
            height: 1.5,
            color: isUser ? AppTheme.primaryFg : AppTheme.foreground,
            fontWeight: isUser ? FontWeight.w500 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}