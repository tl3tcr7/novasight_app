import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import '../services/locale_service.dart';
import '../services/user_service.dart';
import '../widgets/pulse_ring.dart';
import '../widgets/section_tag.dart';
import 'logout_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final localeService = context.watch<LocaleService>();
    final userService = context.watch<UserService>();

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
          l10n.settings,
          style: GoogleFonts.jetBrainsMono(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppTheme.foreground,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionTag(l10n.appSettings),
              const SizedBox(height: 6),
              SectionHeading(l10n.preferences),
              const SizedBox(height: 8),
              Text(l10n.chooseLanguage,
                  style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppTheme.secondaryFg,
                      height: 1.6)),
              const SizedBox(height: 24),
              _buildLanguageCard(localeService, l10n),
              const SizedBox(height: 16),
              _buildAccountCard(context, userService, l10n),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  // ── Language Card ─────────────────────────────────────────────────────────

  Widget _buildLanguageCard(LocaleService service, AppLocalizations l10n) {
    return Container(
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
              const PulseRing(size: 5),
              const SizedBox(width: 10),
              Text(l10n.switchLanguage.toUpperCase(),
                  style: GoogleFonts.jetBrainsMono(
                      fontSize: 10,
                      color: AppTheme.primary,
                      letterSpacing: 2)),
            ],
          ),
          const SizedBox(height: 16),
          _langTile(
            label: l10n.arabic,
            emoji: '🇪🇬',
            selected: service.isArabic,
            onTap: () => service.setLocale(const Locale('ar')),
          ),
          const SizedBox(height: 10),
          _langTile(
            label: l10n.english,
            emoji: '🇬🇧',
            selected: !service.isArabic,
            onTap: () => service.setLocale(const Locale('en')),
          ),
        ],
      ),
    );
  }

  Widget _langTile({
    required String label,
    required String emoji,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.primary.withValues(alpha: 0.1)
              : AppTheme.secondary,
          borderRadius: BorderRadius.circular(AppTheme.radius),
          border: Border.all(
            color: selected ? AppTheme.primary : AppTheme.border,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 22)),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color:
                  selected ? AppTheme.primary : AppTheme.foreground,
                ),
              ),
            ),
            if (selected)
              const Icon(Icons.check_circle,
                  color: AppTheme.primary, size: 22),
          ],
        ),
      ),
    );
  }

  // ── Account Card ──────────────────────────────────────────────────────────

  Widget _buildAccountCard(
      BuildContext context, UserService service, AppLocalizations l10n) {
    final user = service.currentUser;

    return Container(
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
              const PulseRing(size: 5),
              const SizedBox(width: 10),
              Text(l10n.account.toUpperCase(),
                  style: GoogleFonts.jetBrainsMono(
                      fontSize: 10,
                      color: AppTheme.primary,
                      letterSpacing: 2)),
            ],
          ),
          const SizedBox(height: 16),
          if (user != null) ...[
            _userInfoTile(
              icon: Icons.person_outline,
              label: l10n.usernameLabel,
              value: user.username,
            ),
            const SizedBox(height: 10),
            _userInfoTile(
              icon: Icons.alternate_email,
              label: l10n.emailAddress,
              value: user.email,
            ),
            const SizedBox(height: 10),
            _userInfoTile(
              icon: Icons.verified_user_outlined,
              label: l10n.role.toUpperCase(),
              value: user.role?.name ?? '—',
            ),
            const SizedBox(height: 18),
            GestureDetector(
              onTap: () => _confirmLogout(context, l10n),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: AppTheme.danger.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppTheme.radius),
                  border: Border.all(
                      color: AppTheme.danger.withValues(alpha: 0.35)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.logout,
                        color: AppTheme.danger, size: 16),
                    const SizedBox(width: 8),
                    Text(l10n.logout,
                        style: GoogleFonts.jetBrainsMono(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.danger,
                            letterSpacing: 2)),
                  ],
                ),
              ),
            ),
          ] else
            Text('Not logged in',
                style: GoogleFonts.jetBrainsMono(
                    fontSize: 12, color: AppTheme.mutedForeground)),
        ],
      ),
    );
  }

  Widget _userInfoTile({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.secondary,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primary, size: 18),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: GoogleFonts.jetBrainsMono(
                        fontSize: 9,
                        color: AppTheme.mutedForeground,
                        letterSpacing: 1.5)),
                const SizedBox(height: 2),
                Text(value,
                    style: GoogleFonts.jetBrainsMono(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.foreground),
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Logout ────────────────────────────────────────────────────────────────

  void _confirmLogout(BuildContext context, AppLocalizations l10n) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppTheme.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          side: const BorderSide(color: AppTheme.border),
        ),
        title: Text('// ${l10n.logout.toUpperCase()}',
            style: GoogleFonts.jetBrainsMono(
                fontSize: 12, color: AppTheme.danger, letterSpacing: 2)),
        content: Text(l10n.logoutConfirm,
            style: GoogleFonts.inter(
                fontSize: 13, color: AppTheme.secondaryFg, height: 1.6)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.cancel,
                style: GoogleFonts.jetBrainsMono(
                    fontSize: 11,
                    color: AppTheme.mutedForeground,
                    letterSpacing: 1.5)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);

              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LogoutScreen()),
                    (route) => false,
              );
            },
            child: Text(l10n.logout.toUpperCase(),
                style: GoogleFonts.jetBrainsMono(
                    fontSize: 11,
                    color: AppTheme.danger,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.5)),
          ),
        ],
      ),
    );
  }
}