import 'package:google_sign_in/google_sign_in.dart';

class SocialAuthResult {
  final bool success;
  final String? email;
  final String? displayName;
  final String? error;

  const SocialAuthResult({
    required this.success,
    this.email,
    this.displayName,
    this.error,
  });
}

class SocialAuthService {
  SocialAuthService._();
  static final SocialAuthService instance = SocialAuthService._();

  static const String _webClientId =
      'YOUR_WEB_CLIENT_ID.apps.googleusercontent.com';

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
    serverClientId: _webClientId,
  );

  bool _googleInitialized = false;

  Future<void> initGoogle() async {
    if (_googleInitialized) return;
    try {
      await _googleSignIn.signInSilently();
      _googleInitialized = true;
    } catch (_) {}
  }

  Future<SocialAuthResult> signInWithGoogle() async {
    try {
      await initGoogle();
      final account = await _googleSignIn.signIn();
      if (account == null) {
        return const SocialAuthResult(
          success: false,
          error: 'Google Sign-In cancelled',
        );
      }
      return SocialAuthResult(
        success: true,
        email: account.email,
        displayName:
        account.displayName ?? account.email.split('@').first,
      );
    } catch (e) {
      return SocialAuthResult(
        success: false,
        error: 'Google Sign-In failed: ${e.toString()}',
      );
    }
  }

  Future<void> signOutGoogle() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
  }

  Future<void> signOutAll() async {
    await signOutGoogle();
  }
}