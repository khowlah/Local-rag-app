/// نموذج حساب المستخدم المحفوظ محلياً والمشفّر.
class LocalUser {
  final String identifier;
  final String displayName;
  final String passwordHash;
  final String salt;
  final DateTime createdAt;

  const LocalUser({
    required this.identifier,
    required this.displayName,
    required this.passwordHash,
    required this.salt,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'identifier': identifier,
      'displayName': displayName,
      'passwordHash': passwordHash,
      'salt': salt,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory LocalUser.fromJson(Map<String, dynamic> json) {
    return LocalUser(
      identifier: json['identifier'] as String,
      displayName: (json['displayName'] as String?) ?? '',
      passwordHash: json['passwordHash'] as String,
      salt: json['salt'] as String,
      createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}

/// نموذج الجلسة النشطة المحفوظة محلياً.
class UserSession {
  final String identifier;
  final String displayName;
  final bool isGuest;
  final bool rememberMe;
  final DateTime loggedInAt;

  const UserSession({
    required this.identifier,
    required this.displayName,
    required this.isGuest,
    required this.rememberMe,
    required this.loggedInAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'identifier': identifier,
      'displayName': displayName,
      'isGuest': isGuest,
      'rememberMe': rememberMe,
      'loggedInAt': loggedInAt.toIso8601String(),
    };
  }

  factory UserSession.fromJson(Map<String, dynamic> json) {
    return UserSession(
      identifier: (json['identifier'] as String?) ?? '',
      displayName: (json['displayName'] as String?) ?? '',
      isGuest: (json['isGuest'] as bool?) ?? false,
      rememberMe: (json['rememberMe'] as bool?) ?? false,
      loggedInAt: DateTime.tryParse((json['loggedInAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}
