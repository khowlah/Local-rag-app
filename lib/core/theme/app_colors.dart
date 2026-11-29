import 'package:flutter/material.dart';

/// لوحة الألوان الهادئة الخاصة بهوية تطبيق «سديد» (Sadeed) للوضعين النهاري والليلي.
abstract final class AppColors {
  // الألوان الأساسية للهوية مع درجة الأخضر البارزة المستوحاة من الشعار
  static const Color background = Color(0xFFF7F8F5);
  static const Color primary = Color(0xFF234E46);
  static const Color primaryContainer = Color(0xFFD9EFE4);

  // درجات مكملة من نفس العائلة الهادئة (النهاري)
  static const Color primaryDark = Color(0xFF153630);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onPrimaryContainer = Color(0xFF13332C);

  // أسطح وحدود (النهاري)
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFEEF3EF);
  static const Color border = Color(0xFFDCE5DF);

  // نصوص (النهاري)
  static const Color textPrimary = Color(0xFF1B2621);
  static const Color textSecondary = Color(0xFF5B6B63);
  static const Color textMuted = Color(0xFF83928A);

  // ألوان الوضع الليلي الهادئة
  static const Color darkBackground = Color(0xFF131916);
  static const Color darkSurface = Color(0xFF1C2420);
  static const Color darkSurfaceSubtle = Color(0xFF25302B);
  static const Color darkBorder = Color(0xFF313F38);
  static const Color darkPrimary = Color(0xFF66A896);
  static const Color darkPrimaryContainer = Color(0xFF21453C);
  static const Color darkOnPrimaryContainer = Color(0xFFD9EFE4);
  static const Color darkTextPrimary = Color(0xFFEAF0EC);
  static const Color darkTextSecondary = Color(0xFFA7B7AE);
  static const Color darkTextMuted = Color(0xFF7B8C83);

  // حالات دلالية هادئة
  static const Color success = Color(0xFF236E55);
  static const Color successContainer = Color(0xFFD9EFE4);
  static const Color onSuccessContainer = Color(0xFF13332C);

  static const Color warning = Color(0xFFB7791F);
  static const Color warningContainer = Color(0xFFFEF3C7);
  static const Color onWarningContainer = Color(0xFF78350F);

  static const Color error = Color(0xFFC53030);
  static const Color errorContainer = Color(0xFFFEF2F2);
  static const Color errorBorder = Color(0xFFFECACA);
  static const Color onErrorContainer = Color(0xFF7F1D1D);
}
