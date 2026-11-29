import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// رسالة محادثة محفوظة محلياً مرتبطة بمستند معين.
class ChatMessageItem {
  final String text;
  final bool isUser;
  final double? similarity;
  final bool? validated;
  final DateTime timestamp;

  const ChatMessageItem({
    required this.text,
    required this.isUser,
    this.similarity,
    this.validated,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() {
    return {
      'text': text,
      'isUser': isUser,
      'similarity': similarity,
      'validated': validated,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory ChatMessageItem.fromJson(Map<String, dynamic> json) {
    return ChatMessageItem(
      text: (json['text'] as String?) ?? '',
      isUser: (json['isUser'] as bool?) ?? false,
      similarity: (json['similarity'] as num?)?.toDouble(),
      validated: json['validated'] as bool?,
      timestamp: DateTime.tryParse((json['timestamp'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}

/// سجل ملف PDF محفوظ محلياً للعرض في الرئيسية والمكتبة.
class UploadedFileRecord {
  final String name;
  final String localPath;
  final int sizeBytes;
  final int chunks;
  final double progress;
  final DateTime uploadedAt;

  const UploadedFileRecord({
    required this.name,
    this.localPath = '',
    required this.sizeBytes,
    this.chunks = 0,
    this.progress = 0.0,
    required this.uploadedAt,
  });

  UploadedFileRecord copyWith({
    String? localPath,
    int? chunks,
    double? progress,
  }) {
    return UploadedFileRecord(
      name: name,
      localPath: localPath ?? this.localPath,
      sizeBytes: sizeBytes,
      chunks: chunks ?? this.chunks,
      progress: progress ?? this.progress,
      uploadedAt: uploadedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'localPath': localPath,
      'bytes': sizeBytes,
      'chunks': chunks,
      'progress': progress,
      'uploadedAt': uploadedAt.toIso8601String(),
    };
  }

  factory UploadedFileRecord.fromJson(Map<String, dynamic> json) {
    return UploadedFileRecord(
      name: (json['name'] as String?) ?? 'document.pdf',
      localPath: (json['localPath'] as String?) ?? '',
      sizeBytes: (json['bytes'] as num?)?.toInt() ?? 0,
      chunks: (json['chunks'] as num?)?.toInt() ?? 0,
      progress: ((json['progress'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 1.0),
      uploadedAt: DateTime.tryParse((json['uploadedAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}

/// إحصائيات التخزين المحلي (عدد الملفات والحجم بالبايت).
class LocalStorageStats {
  final int fileCount;
  final int totalBytes;

  const LocalStorageStats({
    required this.fileCount,
    required this.totalBytes,
  });

  String formattedSize(bool isArabic) {
    if (totalBytes <= 0) {
      return isArabic ? '0 ك.ب' : '0 KB';
    }
    if (totalBytes < 1024) {
      return isArabic ? '1 ك.ب' : '1 KB';
    }
    if (totalBytes < 1024 * 1024) {
      final kb = (totalBytes / 1024).round();
      return isArabic ? '$kb ك.ب' : '$kb KB';
    }
    final mb = (totalBytes / (1024 * 1024)).toStringAsFixed(1);
    return isArabic ? '$mb م.ب' : '$mb MB';
  }
}

/// خدمة حفظ واسترجاع إعدادات التطبيق محلياً (المظهر، اللغة، عنوان الخادم، التخزين المحلي).
class AppSettingsService {
  static const String _keyThemeMode = 'sadeed_theme_mode';
  static const String _keyLocale = 'sadeed_locale';
  static const String _keyBackendUrl = 'sadeed_backend_url';
  static const String _keyUploadedFiles = 'sadeed_uploaded_files';
  static const String _keyChatHistoryPrefix = 'sadeed_chat_';
  static const String _keyTotalQuestions = 'sadeed_total_questions';

  static String get defaultBackendUrl {
    if (!kIsWeb && Platform.isAndroid) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://127.0.0.1:8000';
  }

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<ThemeMode> getThemeMode() async {
    final prefs = await _prefs;
    final value = prefs.getString(_keyThemeMode);
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
      default:
        return ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final prefs = await _prefs;
    final raw = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await prefs.setString(_keyThemeMode, raw);
  }

  Future<Locale> getLocale() async {
    final prefs = await _prefs;
    final code = prefs.getString(_keyLocale);
    if (code == 'en') return const Locale('en');
    return const Locale('ar');
  }

  Future<void> setLocale(Locale locale) async {
    final prefs = await _prefs;
    await prefs.setString(_keyLocale, locale.languageCode);
  }

  Future<String> getBackendUrl() async {
    final prefs = await _prefs;
    final saved = prefs.getString(_keyBackendUrl);
    if (saved == null || saved.trim().isEmpty) {
      return defaultBackendUrl;
    }
    return saved.trim();
  }

  Future<void> setBackendUrl(String url) async {
    final prefs = await _prefs;
    final trimmed = url.trim();
    await prefs.setString(
      _keyBackendUrl,
      trimmed.isEmpty ? defaultBackendUrl : trimmed,
    );
  }

  Future<List<UploadedFileRecord>> getUploadedFiles() async {
    final prefs = await _prefs;
    return _readFilesList(prefs);
  }

  Future<void> recordUploadedFile({
    required String filename,
    String localPath = '',
    required int sizeBytes,
    int chunks = 0,
  }) async {
    final prefs = await _prefs;
    final files = _readFilesList(prefs);
    final existingIdx = files.indexWhere((item) => item.name == filename);
    final existingProgress =
        existingIdx != -1 ? files[existingIdx].progress : 0.0;
    files.removeWhere((item) => item.name == filename);
    files.insert(
      0,
      UploadedFileRecord(
        name: filename,
        localPath: localPath,
        sizeBytes: sizeBytes,
        chunks: chunks,
        progress: existingProgress,
        uploadedAt: DateTime.now(),
      ),
    );
    await prefs.setString(
      _keyUploadedFiles,
      jsonEncode(files.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> incrementFileProgress(String filename) async {
    final prefs = await _prefs;
    final files = _readFilesList(prefs);
    final idx = files.indexWhere((item) => item.name == filename);
    if (idx == -1) return;
    final current = files[idx];
    final nextProgress = (current.progress + 0.25).clamp(0.0, 1.0);
    files[idx] = current.copyWith(progress: nextProgress);
    await prefs.setString(
      _keyUploadedFiles,
      jsonEncode(files.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<ChatMessageItem>> getChatHistory(String filename) async {
    final prefs = await _prefs;
    final raw = prefs.getString('$_keyChatHistoryPrefix$filename');
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((item) =>
              ChatMessageItem.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveChatHistory(
    String filename,
    List<ChatMessageItem> messages,
  ) async {
    final prefs = await _prefs;
    await prefs.setString(
      '$_keyChatHistoryPrefix$filename',
      jsonEncode(messages.map((m) => m.toJson()).toList()),
    );
  }

  Future<void> deleteUploadedFile(String filename) async {
    final prefs = await _prefs;
    final files = _readFilesList(prefs);
    files.removeWhere((item) => item.name == filename);
    await prefs.setString(
      _keyUploadedFiles,
      jsonEncode(files.map((e) => e.toJson()).toList()),
    );
    await prefs.remove('$_keyChatHistoryPrefix$filename');
  }

  Future<int> getTotalQuestionsCount() async {
    final prefs = await _prefs;
    return prefs.getInt(_keyTotalQuestions) ?? 0;
  }

  Future<int> incrementQuestionsCount() async {
    final prefs = await _prefs;
    final next = (prefs.getInt(_keyTotalQuestions) ?? 0) + 1;
    await prefs.setInt(_keyTotalQuestions, next);
    return next;
  }

  Future<LocalStorageStats> getStorageStats() async {
    final prefs = await _prefs;
    final files = _readFilesList(prefs);

    var totalBytes = 0;
    for (final file in files) {
      totalBytes += file.sizeBytes;
    }

    for (final key in prefs.getKeys()) {
      final val = prefs.get(key);
      if (val is String) {
        totalBytes += utf8.encode(val).length;
      } else if (val != null) {
        totalBytes += 8;
      }
    }

    return LocalStorageStats(
      fileCount: files.length,
      totalBytes: totalBytes,
    );
  }

  Future<void> clearCachedData() async {
    final prefs = await _prefs;
    await prefs.remove(_keyUploadedFiles);
    await prefs.remove(_keyTotalQuestions);
    await prefs.remove('sadeed_remembered_identifier');
    final chatKeys = prefs
        .getKeys()
        .where((k) => k.startsWith(_keyChatHistoryPrefix))
        .toList();
    for (final key in chatKeys) {
      await prefs.remove(key);
    }
  }

  List<UploadedFileRecord> _readFilesList(SharedPreferences prefs) {
    final raw = prefs.getString(_keyUploadedFiles);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((item) =>
              UploadedFileRecord.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }
}
