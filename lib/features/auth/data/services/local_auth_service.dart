import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/local_user.dart';

/// نتيجة عملية المصادقة المحلية.
class AuthResult {
  final bool success;
  final UserSession? session;
  final String? errorAr;
  final String? errorEn;

  const AuthResult({
    required this.success,
    this.session,
    this.errorAr,
    this.errorEn,
  });

  String error(bool isArabic) =>
      (isArabic ? errorAr : errorEn) ??
      (isArabic ? 'حدث خطأ غير متوقع.' : 'An unexpected error occurred.');
}

/// خدمة حفظ الحسابات والبيانات والجلسة محلياً على الجهاز مع تشفير كلمة المرور.
class LocalAuthService {
  static const String _keyOnboardingCompleted = 'sadeed_onboarding_completed';
  static const String _keyUsers = 'sadeed_local_users';
  static const String _keyActiveSession = 'sadeed_active_session';
  static const String _keyRememberMe = 'sadeed_remember_me';
  static const String _keyRememberedIdentifier = 'sadeed_remembered_identifier';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<bool> isOnboardingCompleted() async {
    final prefs = await _prefs;
    return prefs.getBool(_keyOnboardingCompleted) ?? false;
  }

  Future<void> setOnboardingCompleted(bool value) async {
    final prefs = await _prefs;
    await prefs.setBool(_keyOnboardingCompleted, value);
  }

  Future<bool> isRememberMeEnabled() async {
    final prefs = await _prefs;
    return prefs.getBool(_keyRememberMe) ?? true;
  }

  Future<String> getRememberedIdentifier() async {
    final prefs = await _prefs;
    return prefs.getString(_keyRememberedIdentifier) ?? '';
  }

  Future<UserSession?> getActiveSession() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_keyActiveSession);
    if (raw == null || raw.isEmpty) return null;

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return UserSession.fromJson(decoded);
    } catch (_) {
      await prefs.remove(_keyActiveSession);
      return null;
    }
  }

  Future<AuthResult> register({
    required String identifier,
    required String password,
    String displayName = '',
    bool rememberMe = true,
  }) async {
    final normalized = _normalizeIdentifier(identifier);
    if (normalized.isEmpty) {
      return const AuthResult(
        success: false,
        errorAr: 'يرجى إدخال البريد الإلكتروني أو اسم المستخدم.',
        errorEn: 'Please enter an email or username.',
      );
    }
    if (password.length < 4) {
      return const AuthResult(
        success: false,
        errorAr: 'يجب أن تتكون كلمة المرور من 4 أحرف على الأقل.',
        errorEn: 'Password must be at least 4 characters long.',
      );
    }

    final users = await _loadUsers();
    final alreadyExists = users.any((u) => u.identifier == normalized);
    if (alreadyExists) {
      return const AuthResult(
        success: false,
        errorAr: 'هذا الحساب مسجل مسبقاً على جهازك.',
        errorEn: 'This account is already registered on your device.',
      );
    }

    final salt = _generateSalt();
    final passwordHash = _hashPassword(password, salt);
    final resolvedName =
        displayName.trim().isEmpty ? identifier.trim() : displayName.trim();

    final newUser = LocalUser(
      identifier: normalized,
      displayName: resolvedName,
      passwordHash: passwordHash,
      salt: salt,
      createdAt: DateTime.now(),
    );

    users.add(newUser);
    await _saveUsers(users);

    final session = UserSession(
      identifier: normalized,
      displayName: resolvedName,
      isGuest: false,
      rememberMe: rememberMe,
      loggedInAt: DateTime.now(),
    );

    await _saveSession(
      session,
      rawIdentifier: identifier.trim(),
      rememberMe: rememberMe,
    );

    return AuthResult(success: true, session: session);
  }

  Future<AuthResult> login({
    required String identifier,
    required String password,
    bool rememberMe = true,
  }) async {
    final normalized = _normalizeIdentifier(identifier);
    if (normalized.isEmpty || password.isEmpty) {
      return const AuthResult(
        success: false,
        errorAr: 'يرجى إدخال اسم المستخدم وكلمة المرور.',
        errorEn: 'Please enter both username and password.',
      );
    }

    final users = await _loadUsers();
    LocalUser? found;
    for (final user in users) {
      if (user.identifier == normalized) {
        found = user;
        break;
      }
    }

    if (found == null) {
      return const AuthResult(
        success: false,
        errorAr: 'لم يتم العثور على حساب مطابق. يمكنك إنشاء حساب جديد.',
        errorEn: 'No matching local account found. Please create an account.',
      );
    }

    final incomingHash = _hashPassword(password, found.salt);
    if (incomingHash != found.passwordHash) {
      return const AuthResult(
        success: false,
        errorAr: 'كلمة المرور غير صحيحة.',
        errorEn: 'Incorrect password.',
      );
    }

    final session = UserSession(
      identifier: found.identifier,
      displayName: found.displayName,
      isGuest: false,
      rememberMe: rememberMe,
      loggedInAt: DateTime.now(),
    );

    await _saveSession(
      session,
      rawIdentifier: identifier.trim(),
      rememberMe: rememberMe,
    );

    return AuthResult(success: true, session: session);
  }

  Future<UserSession> continueAsGuest() async {
    final session = UserSession(
      identifier: 'guest',
      displayName: 'ضيف',
      isGuest: true,
      rememberMe: false,
      loggedInAt: DateTime.now(),
    );

    final prefs = await _prefs;
    await prefs.setString(_keyActiveSession, jsonEncode(session.toJson()));
    return session;
  }

  Future<void> logout() async {
    final prefs = await _prefs;
    await prefs.remove(_keyActiveSession);
  }

  Future<UserSession?> updateDisplayName(String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return null;

    final session = await getActiveSession();
    if (session == null || session.isGuest) return null;

    final users = await _loadUsers();
    final idx = users.indexWhere((u) => u.identifier == session.identifier);
    if (idx != -1) {
      final current = users[idx];
      users[idx] = LocalUser(
        identifier: current.identifier,
        displayName: trimmed,
        passwordHash: current.passwordHash,
        salt: current.salt,
        createdAt: current.createdAt,
      );
      await _saveUsers(users);
    }

    final updatedSession = UserSession(
      identifier: session.identifier,
      displayName: trimmed,
      isGuest: false,
      rememberMe: session.rememberMe,
      loggedInAt: session.loggedInAt,
    );
    final prefs = await _prefs;
    await prefs.setString(
      _keyActiveSession,
      jsonEncode(updatedSession.toJson()),
    );
    return updatedSession;
  }

  Future<List<LocalUser>> _loadUsers() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_keyUsers);
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((item) => LocalUser.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveUsers(List<LocalUser> users) async {
    final prefs = await _prefs;
    final encoded = jsonEncode(users.map((u) => u.toJson()).toList());
    await prefs.setString(_keyUsers, encoded);
  }

  Future<void> _saveSession(
    UserSession session, {
    required String rawIdentifier,
    required bool rememberMe,
  }) async {
    final prefs = await _prefs;
    await prefs.setBool(_keyRememberMe, rememberMe);
    if (rememberMe) {
      await prefs.setString(_keyRememberedIdentifier, rawIdentifier);
    } else {
      await prefs.remove(_keyRememberedIdentifier);
    }
    await prefs.setString(_keyActiveSession, jsonEncode(session.toJson()));
  }

  String _normalizeIdentifier(String value) => value.trim().toLowerCase();

  String _generateSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64UrlEncode(bytes);
  }

  String _hashPassword(String password, String salt) {
    final bytes = utf8.encode('$salt:$password');
    return sha256.convert(bytes).toString();
  }
}
