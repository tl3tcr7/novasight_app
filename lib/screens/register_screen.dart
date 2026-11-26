import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import '../services/user_service.dart';
import 'role_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;

  late final AnimationController _animController;
  late final Animation<double> _fadeIn;
  late final Animation<Offset> _slideUp;

  @override
  void initState() {
    super.initState();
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

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _animController.dispose();
    super.dispose();
  }

  double get _passwordStrength {
    final p = _passwordController.text;
    if (p.isEmpty) return 0;
    double score = 0;
    if (p.length >= 8) score += 0.25;
    if (p.length >= 12) score += 0.15;
    if (RegExp(r'[A-Z]').hasMatch(p)) score += 0.2;
    if (RegExp(r'[a-z]').hasMatch(p)) score += 0.15;
    if (RegExp(r'[0-9]').hasMatch(p)) score += 0.15;
    if (RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(p)) score += 0.1;
    return score.clamp(0.0, 1.0);
  }

  Color get _strengthColor {
    final s = _passwordStrength;
    if (s < 0.4) return AppTheme.danger;
    if (s < 0.7) return AppTheme.warning;
    return AppTheme.accent;
  }

  String _strengthLabel(bool isAr) {
    final s = _passwordStrength;
    if (s < 0.4) return isAr ? 'ضعيف' : 'Weak';
    if (s < 0.7) return isAr ? 'متوسط' : 'Medium';
    return isAr ? 'قوي' : 'Strong';
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final userService = context.read<UserService>();
    final error = await userService.register(
      username: _usernameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.card,
          content: Text(error,
              style: GoogleFonts.jetBrainsMono(
                  fontSize: 12, color: AppTheme.danger)),
        ),
      );
      return;
    }

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const RoleScreen()),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isAr = l10n.isArabic;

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
                physics: const AlwaysScrollableScrollPhysics(),
                padding:
                const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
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
                            const SizedBox(height: 16),
                            _emailField(l10n),
                            const SizedBox(height: 16),
                            _passwordField(l10n),
                            if (_passwordController.text.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              _strengthBar(isAr),
                            ],
                            const SizedBox(height: 16),
                            _confirmField(l10n),
                            const SizedBox(height: 28),
                            _registerButton(l10n),
                            const SizedBox(height: 24),
                            _haveAccount(l10n),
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
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.card,
              border: Border.all(color: AppTheme.border),
            ),
            child: const Icon(Icons.arrow_back,
                color: AppTheme.primary, size: 18),
          ),
        ),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.appName,
                style: GoogleFonts.jetBrainsMono(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.foreground,
                    letterSpacing: 3)),
            Text('// CREATE_ACCOUNT',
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
        Text(l10n.createAccountTitle,
            style: GoogleFonts.jetBrainsMono(
                fontSize: 30,
                fontWeight: FontWeight.w700,
                color: AppTheme.foreground,
                height: 1.15)),
        const SizedBox(height: 8),
        Text(l10n.createAccountSubtitle,
            style: GoogleFonts.inter(
                fontSize: 13, color: AppTheme.secondaryFg, height: 1.6)),
      ],
    );
  }

  Widget _usernameField(AppLocalizations l10n) {
    return _wrapper(
      l10n.usernameLabel,
      TextFormField(
        controller: _usernameController,
        style: GoogleFonts.jetBrainsMono(
            color: AppTheme.foreground, fontSize: 13.5),
        cursorColor: AppTheme.primary,
        decoration: _inputDeco(
            hint: l10n.usernameHint, icon: Icons.person_outline),
        validator: (v) {
          if (v == null || v.trim().isEmpty) return l10n.usernameRequired;
          if (v.trim().length < 3) return l10n.usernameShort;
          if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(v.trim())) {
            return l10n.usernameInvalid;
          }
          return null;
        },
      ),
    );
  }

  Widget _emailField(AppLocalizations l10n) {
    return _wrapper(
      l10n.emailAddress,
      TextFormField(
        controller: _emailController,
        keyboardType: TextInputType.emailAddress,
        style: GoogleFonts.jetBrainsMono(
            color: AppTheme.foreground, fontSize: 13.5),
        cursorColor: AppTheme.primary,
        decoration: _inputDeco(
            hint: 'you@example.com', icon: Icons.alternate_email),
        validator: (v) {
          if (v == null || v.trim().isEmpty) return l10n.emailRequired;
          if (!RegExp(r'^[\w\.\-]+@([\w\-]+\.)+[\w\-]{2,}$')
              .hasMatch(v.trim())) {
            return l10n.emailInvalid;
          }
          return null;
        },
      ),
    );
  }

  Widget _passwordField(AppLocalizations l10n) {
    return _wrapper(
      l10n.passwordField,
      TextFormField(
        controller: _passwordController,
        obscureText: _obscurePassword,
        onChanged: (_) => setState(() {}),
        style: GoogleFonts.jetBrainsMono(
            color: AppTheme.foreground, fontSize: 13.5),
        cursorColor: AppTheme.primary,
        decoration: _inputDeco(
          hint: '••••••••',
          icon: Icons.lock_outline,
          suffix: IconButton(
            onPressed: () =>
                setState(() => _obscurePassword = !_obscurePassword),
            icon: Icon(
              _obscurePassword
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              color: AppTheme.mutedForeground,
              size: 18,
            ),
          ),
        ),
        validator: (v) {
          if (v == null || v.isEmpty) return l10n.passwordRequired;
          if (v.length < 8) return l10n.passwordMin8;
          if (!RegExp(r'[A-Z]').hasMatch(v) ||
              !RegExp(r'[0-9]').hasMatch(v)) {
            return l10n.passwordNeedsUpperNum;
          }
          return null;
        },
      ),
    );
  }

  Widget _strengthBar(bool isAr) {
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: _passwordStrength,
              backgroundColor: AppTheme.secondary,
              valueColor: AlwaysStoppedAnimation(_strengthColor),
              minHeight: 4,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(_strengthLabel(isAr),
            style: GoogleFonts.jetBrainsMono(
                fontSize: 10,
                color: _strengthColor,
                fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _confirmField(AppLocalizations l10n) {
    return _wrapper(
      l10n.confirmPassword,
      TextFormField(
        controller: _confirmController,
        obscureText: _obscureConfirm,
        style: GoogleFonts.jetBrainsMono(
            color: AppTheme.foreground, fontSize: 13.5),
        cursorColor: AppTheme.primary,
        decoration: _inputDeco(
          hint: '••••••••',
          icon: Icons.lock_outline,
          suffix: IconButton(
            onPressed: () =>
                setState(() => _obscureConfirm = !_obscureConfirm),
            icon: Icon(
              _obscureConfirm
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              color: AppTheme.mutedForeground,
              size: 18,
            ),
          ),
        ),
        validator: (v) {
          if (v == null || v.isEmpty) return l10n.confirmRequired;
          if (v != _passwordController.text) {
            return l10n.passwordsNoMatch;
          }
          return null;
        },
      ),
    );
  }

  Widget _registerButton(AppLocalizations l10n) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _handleRegister,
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
            Text(l10n.createAccountBtn,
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

  Widget _haveAccount(AppLocalizations l10n) {
    return Center(
      child: GestureDetector(
        onTap: () => Navigator.pop(context),
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: GoogleFonts.inter(
                  fontSize: 12.5, color: AppTheme.mutedForeground),
              children: [
                TextSpan(text: l10n.alreadyHaveAccount),
                TextSpan(
                    text: l10n.signIn,
                    style: GoogleFonts.inter(
                        fontSize: 12.5,
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _wrapper(String label, Widget child) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('// $label',
            style: GoogleFonts.jetBrainsMono(
                fontSize: 9.5, color: AppTheme.primary, letterSpacing: 2)),
        const SizedBox(height: 8),
        child,
      ],
    );
  }

  InputDecoration _inputDeco({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.jetBrainsMono(
          color: AppTheme.mutedForeground.withValues(alpha: 0.7),
          fontSize: 12.5),
      prefixIcon: Padding(
        padding: const EdgeInsets.only(left: 14, right: 10),
        child: Icon(icon, color: AppTheme.mutedForeground, size: 18),
      ),
      prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
      suffixIcon: suffix,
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
        borderSide: const BorderSide(color: AppTheme.primary, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        borderSide: const BorderSide(color: AppTheme.danger, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        borderSide: const BorderSide(color: AppTheme.danger, width: 1.4),
      ),
      errorStyle:
      GoogleFonts.jetBrainsMono(fontSize: 10, color: AppTheme.danger),
    );
  }
}