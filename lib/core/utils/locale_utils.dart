import 'package:flutter/material.dart';

/// دوال مساعدة لإدارة اللغة واتجاه الواجهة (RTL / LTR).
abstract final class LocaleUtils {
  static const Locale defaultLocale = Locale('ar');

  static const List<Locale> supportedLocales = [
    Locale('ar'),
    Locale('en'),
  ];

  static bool isArabic(Locale locale) => locale.languageCode == 'ar';

  static TextDirection textDirectionFor(Locale locale) {
    return isArabic(locale) ? TextDirection.rtl : TextDirection.ltr;
  }

  static Locale toggle(Locale current) {
    return isArabic(current) ? const Locale('en') : const Locale('ar');
  }
}
