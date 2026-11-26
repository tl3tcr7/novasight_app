import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum UserRole { glassesUser, familyMember }

class UserProfile {
  final String username;
  final String email;
  final String authMethod;
  final UserRole? role;

  const UserProfile({
    required this.username,
    required this.email,
    required this.authMethod,
    this.role,
  });

  Map<String, dynamic> toJson() => {
    'username': username,
    'email': email,
    'authMethod': authMethod,
    'role': role?.name,
  };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    username: json['username'] as String,
    email: json['email'] as String,
    authMethod: json['authMethod'] as String? ?? 'email',
    role: json['role'] == null
        ? null
        : UserRole.values.firstWhere(
          (r) => r.name == json['role'],
      orElse: () => UserRole.glassesUser,
    ),
  );

  UserProfile copyWith({
    String? username,
    String? email,
    String? authMethod,
    UserRole? role,
  }) =>
      UserProfile(
        username: username ?? this.username,
        email: email ?? this.email,
        authMethod: authMethod ?? this.authMethod,
        role: role ?? this.role,
      );
}

class UserService extends ChangeNotifier {
  static const String _userKey = 'current_user_profile';
  static const String _registeredUsersKey = 'registered_users';

  UserProfile? _currentUser;
  bool _isLoading = true;  // ⚠️ جديد — لحد ما نقرأ من الذاكرة

  UserProfile? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  bool get isLoading => _isLoading;
  bool get hasRole => _currentUser?.role != null;
  UserRole? get role => _currentUser?.role;
  bool get isGlassesUser => role == UserRole.glassesUser;
  bool get isFamilyMember => role == UserRole.familyMember;
  String get username => _currentUser?.username ?? 'User';
  String get email => _currentUser?.email ?? '';
  String get authMethod => _currentUser?.authMethod ?? 'email';

  UserService() {
    _loadCurrentUser();
  }

  Future<void> _loadCurrentUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userJson = prefs.getString(_userKey);
      if (userJson != null) {
        _currentUser = UserProfile.fromJson(jsonDecode(userJson));
      }
    } catch (_) {}
    _isLoading = false;
    notifyListeners();
  }

  Future<void> _saveCurrentUser(UserProfile user) async {
    _currentUser = user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(user.toJson()));
    notifyListeners();
  }

  // ── Register ──────────────────────────────────────────────────────────────

  Future<String?> register({
    required String username,
    required String email,
    required String password,
    UserRole? role,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final users = _loadRegisteredUsers(prefs);

    if (users.containsKey(email.toLowerCase())) {
      return 'This email is already registered';
    }

    final usernameExists =
    users.values.any((u) => u['username'] == username);
    if (usernameExists) {
      return 'This username is already taken';
    }

    final hashedPassword = _hashPassword(password);

    users[email.toLowerCase()] = {
      'username': username,
      'email': email,
      'password': hashedPassword,
      'authMethod': 'email',
      'role': role?.name,
    };
    await prefs.setString(_registeredUsersKey, jsonEncode(users));

    // ✅ حفظ الجلسة
    await _saveCurrentUser(UserProfile(
      username: username,
      email: email,
      authMethod: 'email',
      role: role,
    ));

    return null;
  }

  // ── Login ─────────────────────────────────────────────────────────────────

  Future<String?> login({
    required String email,
    required String password,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final users = _loadRegisteredUsers(prefs);

    final user = users[email.toLowerCase()];
    if (user == null) {
      return 'No account with this email';
    }

    final hashedPassword = _hashPassword(password);
    if (user['password'] != hashedPassword) {
      return 'Incorrect password';
    }

    // ✅ حفظ الجلسة
    await _saveCurrentUser(UserProfile(
      username: user['username'] as String,
      email: user['email'] as String,
      authMethod: 'email',
      role: user['role'] == null
          ? null
          : UserRole.values.firstWhere(
            (r) => r.name == user['role'],
        orElse: () => UserRole.glassesUser,
      ),
    ));

    return null;
  }

  // ── Social Login ──────────────────────────────────────────────────────────

  Future<void> loginWithSocial({
    required String email,
    required String defaultUsername,
    required String method,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final users = _loadRegisteredUsers(prefs);

    if (users.containsKey(email.toLowerCase())) {
      final existing = users[email.toLowerCase()]!;
      await _saveCurrentUser(UserProfile(
        username: existing['username'] as String,
        email: existing['email'] as String,
        authMethod: method,
        role: existing['role'] == null
            ? null
            : UserRole.values.firstWhere(
              (r) => r.name == existing['role'],
          orElse: () => UserRole.glassesUser,
        ),
      ));
      return;
    }

    users[email.toLowerCase()] = {
      'username': defaultUsername,
      'email': email,
      'password': '',
      'authMethod': method,
      'role': null,
    };
    await prefs.setString(_registeredUsersKey, jsonEncode(users));

    await _saveCurrentUser(UserProfile(
      username: defaultUsername,
      email: email,
      authMethod: method,
      role: null,
    ));
  }

  // ── Update ────────────────────────────────────────────────────────────────

  Future<void> updateUsername(String newUsername) async {
    if (_currentUser == null) return;

    final prefs = await SharedPreferences.getInstance();
    final users = _loadRegisteredUsers(prefs);

    final emailKey = _currentUser!.email.toLowerCase();
    if (users.containsKey(emailKey)) {
      users[emailKey]!['username'] = newUsername;
      await prefs.setString(_registeredUsersKey, jsonEncode(users));
    }

    _currentUser = _currentUser!.copyWith(username: newUsername);
    await prefs.setString(_userKey, jsonEncode(_currentUser!.toJson()));
    notifyListeners();
  }

  Future<void> setRole(UserRole newRole) async {
    if (_currentUser == null) return;

    final prefs = await SharedPreferences.getInstance();
    final users = _loadRegisteredUsers(prefs);

    final emailKey = _currentUser!.email.toLowerCase();
    if (users.containsKey(emailKey)) {
      users[emailKey]!['role'] = newRole.name;
      await prefs.setString(_registeredUsersKey, jsonEncode(users));
    }

    _currentUser = _currentUser!.copyWith(role: newRole);
    await prefs.setString(_userKey, jsonEncode(_currentUser!.toJson()));
    notifyListeners();
  }

  // ── Logout ────────────────────────────────────────────────────────────────

  Future<void> logout() async {
    _currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userKey);
    notifyListeners();
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  Map<String, Map<String, dynamic>> _loadRegisteredUsers(
      SharedPreferences prefs) {
    final raw = prefs.getString(_registeredUsersKey);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
              (k, v) => MapEntry(k, Map<String, dynamic>.from(v as Map)));
    } catch (_) {
      return {};
    }
  }

  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }
}