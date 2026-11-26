import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import '../services/user_service.dart';
import '../services/social_auth_service.dart';
import '../widgets/pulse_ring.dart';
import '../main.dart';
import 'register_screen.dart';
import 'choose_username_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _rememberMe = false;
  String? _loadingMethod;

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
    _emailController.dispose();
    _passwordController.dispose();
    _animController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _loadingMethod = 'email';
    });

    final userService = context.read<UserService>();
    final error = await userService.login(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _loadingMethod = null;
    });

    if (error != null) {
      _snack(error, AppTheme.danger);
      return;
    }

    _goToHome();
  }

  Future<void> _handleGoogle() async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
      _loadingMethod = 'google';
    });

    final result = await SocialAuthService.instance.signInWithGoogle();

    if (!mounted) return;

    if (!result.success) {
      setState(() {
        _isLoading = false;
        _loadingMethod = null;
      });
      _snack(result.error ?? 'Google Sign-In failed', AppTheme.danger);
      return;
    }

    final userService = context.read<UserService>();
    await userService.loginWithSocial(
      email: result.email!,
      defaultUsername: result.displayName!,
      method: 'google',
    );

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _loadingMethod = null;
    });

    final hasRole = context.read<UserService>().hasRole;
    if (hasRole) {
      _goToHome();
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ChooseUsernameScreen(
            suggestedUsername: result.displayName!,
          ),
        ),
      );
    }
  }

  void _goToHome() {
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

  void _goToRegister() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RegisterScreen()),
    );
  }

  void _snack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.card,
        content: Text(msg,
            style: GoogleFonts.jetBrainsMono(fontSize: 12, color: color)),
        duration: const Duration(seconds: 3),
      ),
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
          Positioned(
            top: -80,
            right: -80,
            child: _glow(220, AppTheme.primary.withValues(alpha: 0.05)),
          ),
          Positioned(
            bottom: -100,
            left: -100,
            child: _glow(260, AppTheme.accent.withValues(alpha: 0.04)),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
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
                            const SizedBox(height: 36),
                            _welcome(l10n),
                            const SizedBox(height: 28),
                            _emailField(l10n),
                            const SizedBox(height: 16),
                            _passwordField(l10n),
                            const SizedBox(height: 12),
                            _rememberForgot(l10n),
                            const SizedBox(height: 24),
                            _loginButton(l10n),
                            const SizedBox(height: 20),
                            _divider(l10n),
                            const SizedBox(height: 20),
                            _socialButtons(l10n),
                            const SizedBox(height: 28),
                            _signUpPrompt(l10n),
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

  Widget _glow(double size, Color color) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(colors: [color, Colors.transparent]),
    ),
  );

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
            Text('// SECURE_ACCESS',
                style: GoogleFonts.jetBrainsMono(
                    fontSize: 9,
                    color: AppTheme.primary,
                    letterSpacing: 2)),
          ],
        ),
      ],
    );
  }

  Widget _welcome(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.welcomeBack,
            style: GoogleFonts.jetBrainsMono(
                fontSize: 34,
                fontWeight: FontWeight.w700,
                color: AppTheme.foreground,
                height: 1.15)),
        const SizedBox(height: 10),
        Text(l10n.signInSubtitle,
            style: GoogleFonts.inter(
                fontSize: 13.5,
                color: AppTheme.secondaryFg,
                height: 1.6)),
      ],
    );
  }

  Widget _emailField(AppLocalizations l10n) {
    return _wrapper(
      l10n.emailAddress,
      TextFormField(
        controller: _emailController,
        keyboardType: TextInputType.emailAddress,
        enabled: !_isLoading,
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
        enabled: !_isLoading,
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
          if (v.length < 6) return l10n.passwordShort;
          return null;
        },
      ),
    );
  }

  Widget _rememberForgot(AppLocalizations l10n) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => setState(() => _rememberMe = !_rememberMe),
          behavior: HitTestBehavior.opaque,
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color:
                  _rememberMe ? AppTheme.primary : Colors.transparent,
                  border: Border.all(
                    color: _rememberMe
                        ? AppTheme.primary
                        : AppTheme.mutedForeground,
                    width: 1.2,
                  ),
                ),
                child: _rememberMe
                    ? const Icon(Icons.check,
                    size: 13, color: AppTheme.primaryFg)
                    : null,
              ),
              const SizedBox(width: 10),
              Text(l10n.rememberMe,
                  style: GoogleFonts.inter(
                      fontSize: 12.5, color: AppTheme.secondaryFg)),
            ],
          ),
        ),
        const Spacer(),
        GestureDetector(
          onTap: _handleForgotPassword,
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
            child: Text(l10n.forgotPassword,
                style: GoogleFonts.inter(
                    fontSize: 12.5,
                    color: AppTheme.primary,
                    fontWeight: FontWeight.w500)),
          ),
        ),
      ],
    );
  }

  void _handleForgotPassword() {
    final l10n = AppLocalizations.of(context);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          side: const BorderSide(color: AppTheme.border),
        ),
        title: Text('// ${l10n.resetPasswordTitle}',
            style: GoogleFonts.jetBrainsMono(
                fontSize: 12, color: AppTheme.primary, letterSpacing: 2)),
        content: Text(l10n.resetPasswordMsg,
            style: GoogleFonts.inter(
                fontSize: 13, color: AppTheme.secondaryFg, height: 1.6)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel,
                style: GoogleFonts.jetBrainsMono(
                    fontSize: 11,
                    color: AppTheme.mutedForeground,
                    letterSpacing: 1.5)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _snack(l10n.sent, AppTheme.accent);
            },
            child: Text(l10n.sendLink,
                style: GoogleFonts.jetBrainsMono(
                    fontSize: 11,
                    color: AppTheme.primary,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.5)),
          ),
        ],
      ),
    );
  }

  Widget _loginButton(AppLocalizations l10n) {
    final isLoadingEmail = _isLoading && _loadingMethod == 'email';
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _handleLogin,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primary,
          foregroundColor: AppTheme.primaryFg,
          disabledBackgroundColor: AppTheme.primary.withValues(alpha: 0.5),
          elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radius)),
        ),
        child: isLoadingEmail
            ? const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation(AppTheme.primaryFg),
          ),
        )
            : Text(l10n.signIn,
            style: GoogleFonts.jetBrainsMono(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.primaryFg,
                letterSpacing: 3)),
      ),
    );
  }

  Widget _divider(AppLocalizations l10n) {
    return Row(
      children: [
        Expanded(child: Container(height: 1, color: AppTheme.border)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(l10n.orContinueWith,
              style: GoogleFonts.jetBrainsMono(
                  fontSize: 9,
                  color: AppTheme.mutedForeground,
                  letterSpacing: 2)),
        ),
        Expanded(child: Container(height: 1, color: AppTheme.border)),
      ],
    );
  }

  Widget _socialButtons(AppLocalizations l10n) {
    final isLoadingGoogle = _isLoading && _loadingMethod == 'google';

    return Row(
      children: [
        Expanded(
          child: _socialButton(
            icon: Icons.g_mobiledata,
            label: 'GOOGLE',
            isLoading: isLoadingGoogle,
            onTap: _handleGoogle,
          ),
        ),
        // 👈 شلنا زرار فيسبوك من هنا
      ],
    );
  }

  Widget _socialButton({
    required IconData icon,
    required String label,
    required bool isLoading,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: _isLoading ? null : onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          color: AppTheme.card,
          borderRadius: BorderRadius.circular(AppTheme.radius),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isLoading)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation(AppTheme.primary),
                ),
              )
            else
              Icon(icon, color: AppTheme.foreground, size: 20),
            const SizedBox(width: 8),
            Text(label,
                style: GoogleFonts.jetBrainsMono(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.foreground,
                    letterSpacing: 2)),
          ],
        ),
      ),
    );
  }

  Widget _signUpPrompt(AppLocalizations l10n) {
    return Center(
      child: GestureDetector(
        onTap: _isLoading ? null : _goToRegister,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: GoogleFonts.inter(
                  fontSize: 12.5, color: AppTheme.mutedForeground),
              children: [
                TextSpan(text: l10n.noAccount),
                TextSpan(
                    text: l10n.createAccount,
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