import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import '../services/user_service.dart';
import '../widgets/pulse_ring.dart';
import '../main.dart';

class ChooseUsernameScreen extends StatefulWidget {
  final String suggestedUsername;

  const ChooseUsernameScreen({
    super.key,
    required this.suggestedUsername,
  });

  @override
  State<ChooseUsernameScreen> createState() => _ChooseUsernameScreenState();
}

class _ChooseUsernameScreenState extends State<ChooseUsernameScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();
  bool _isLoading = false;

  late final AnimationController _animController;
  late final Animation<double> _fadeIn;
  late final Animation<Offset> _slideUp;

  @override
  void initState() {
    super.initState();
    _controller.text = _sanitize(widget.suggestedUsername);

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fadeIn = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideUp = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    ));
    _animController.forward();
  }

  String _sanitize(String input) {
    return input
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_')
        .replaceAll(RegExp(r'_+'), '_');
  }

  @override
  void dispose() {
    _controller.dispose();
    _animController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final userService = context.read<UserService>();
    await userService.updateUsername(_controller.text.trim());

    if (!mounted) return;
    setState(() => _isLoading = false);

    Navigator.of(context).pushAndRemoveUntil(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, __, ___) => const MainShell(),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.4),
                  radius: 1.4,
                  colors: [
                    AppTheme.primary.withValues(alpha: 0.08),
                    AppTheme.background,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding:
                const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
                child: FadeTransition(
                  opacity: _fadeIn,
                  child: SlideTransition(
                    position: _slideUp,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _header(l10n),
                            const SizedBox(height: 32),
                            _title(l10n),
                            const SizedBox(height: 28),
                            _usernameField(l10n),
                            const SizedBox(height: 28),
                            _saveButton(l10n),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(AppLocalizations l10n) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(colors: [
              AppTheme.primary.withValues(alpha: 0.25),
              AppTheme.accent.withValues(alpha: 0.15),
            ]),
            border: Border.all(
                color: AppTheme.primary.withValues(alpha: 0.4), width: 1),
          ),
          child: const Center(child: PulseRing(size: 6)),
        ),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.appName,
                style: GoogleFonts.jetBrainsMono(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.foreground,
                    letterSpacing: 3)),
            Text('// PICK_USERNAME',
                style: GoogleFonts.jetBrainsMono(
                    fontSize: 9,
                    color: AppTheme.primary,
                    letterSpacing: 2)),
          ],
        ),
      ],
    );
  }

  Widget _title(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.welcomeNew,
            style: GoogleFonts.jetBrainsMono(
                fontSize: 30,
                fontWeight: FontWeight.w700,
                color: AppTheme.foreground,
                height: 1.15)),
        const SizedBox(height: 10),
        Text(l10n.chooseUsernameSubtitle,
            style: GoogleFonts.inter(
                fontSize: 13, color: AppTheme.secondaryFg, height: 1.6)),
      ],
    );
  }

  Widget _usernameField(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('// ${l10n.chooseUsernameTitle.toUpperCase()}',
            style: GoogleFonts.jetBrainsMono(
                fontSize: 9.5, color: AppTheme.primary, letterSpacing: 2)),
        const SizedBox(height: 8),
        TextFormField(
          controller: _controller,
          style: GoogleFonts.jetBrainsMono(
              color: AppTheme.foreground, fontSize: 13.5),
          cursorColor: AppTheme.primary,
          decoration: InputDecoration(
            hintText: l10n.chooseUsernameHint,
            hintStyle: GoogleFonts.jetBrainsMono(
                color: AppTheme.mutedForeground.withValues(alpha: 0.7),
                fontSize: 12.5),
            prefixIcon: const Padding(
              padding: EdgeInsets.only(left: 14, right: 10),
              child: Icon(Icons.person_outline,
                  color: AppTheme.mutedForeground, size: 18),
            ),
            prefixIconConstraints:
            const BoxConstraints(minWidth: 0, minHeight: 0),
            filled: true,
            fillColor: AppTheme.card,
            contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radius),
              borderSide: const BorderSide(color: AppTheme.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radius),
              borderSide: const BorderSide(color: AppTheme.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radius),
              borderSide:
              const BorderSide(color: AppTheme.primary, width: 1.4),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radius),
              borderSide:
              const BorderSide(color: AppTheme.danger, width: 1.2),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radius),
              borderSide:
              const BorderSide(color: AppTheme.danger, width: 1.4),
            ),
            errorStyle: GoogleFonts.jetBrainsMono(
                fontSize: 10, color: AppTheme.danger),
          ),
          validator: (v) {
            if (v == null || v.trim().isEmpty) return l10n.usernameRequired;
            if (v.trim().length < 3) return l10n.usernameShort;
            if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(v.trim())) {
              return l10n.usernameInvalid;
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _saveButton(AppLocalizations l10n) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _handleSave,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primary,
          foregroundColor: AppTheme.primaryFg,
          disabledBackgroundColor: AppTheme.primary.withValues(alpha: 0.5),
          elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radius)),
        ),
        child: _isLoading
            ? const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation(AppTheme.primaryFg),
          ),
        )
            : Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(l10n.saveAndContinue,
                style: GoogleFonts.jetBrainsMono(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 3)),
            const SizedBox(width: 10),
            const Icon(Icons.arrow_forward, size: 16),
          ],
        ),
      ),
    );
  }
}