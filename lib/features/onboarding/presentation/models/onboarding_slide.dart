import 'package:flutter/material.dart';

/// نموذج يمثل شريحة واحدة في شاشات الترحيب لتطبيق «سديد».
class OnboardingSlide {
  final IconData icon;
  final bool useBrandLogo;
  final String badgeAr;
  final String badgeEn;
  final String titleAr;
  final String titleEn;
  final String descriptionAr;
  final String descriptionEn;

  const OnboardingSlide({
    required this.icon,
    this.useBrandLogo = false,
    required this.badgeAr,
    required this.badgeEn,
    required this.titleAr,
    required this.titleEn,
    required this.descriptionAr,
    required this.descriptionEn,
  });

  String badge(bool isArabic) => isArabic ? badgeAr : badgeEn;
  String title(bool isArabic) => isArabic ? titleAr : titleEn;
  String description(bool isArabic) => isArabic ? descriptionAr : descriptionEn;
}
