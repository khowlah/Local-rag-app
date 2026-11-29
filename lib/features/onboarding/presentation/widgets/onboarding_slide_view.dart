import 'package:flutter/material.dart';

import '../../../../core/widgets/sadeed_logo.dart';
import '../models/onboarding_slide.dart';

/// عرض بصري هادئ لشريحة واحدة من شاشات الترحيب.
class OnboardingSlideView extends StatelessWidget {
  final OnboardingSlide slide;
  final bool isArabic;

  const OnboardingSlideView({
    super.key,
    required this.slide,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - 32).clamp(0, double.infinity),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (slide.useBrandLogo)
                  const SadeedLogo(size: 164)
                else
                  Container(
                    width: 156,
                    height: 156,
                    decoration: BoxDecoration(
                      color:
                          colorScheme.primaryContainer.withValues(alpha: 0.55),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: colorScheme.outlineVariant,
                        width: 1.5,
                      ),
                    ),
                    child: Center(
                      child: Container(
                        width: 104,
                        height: 104,
                        decoration: BoxDecoration(
                          color: colorScheme.surface,
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(color: colorScheme.outlineVariant),
                        ),
                        child: Icon(
                          slide.icon,
                          size: 48,
                          color: colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 24),

                // شارة تعريفية لطيفة
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    slide.badge(isArabic),
                    style: TextStyle(
                      color: colorScheme.onPrimaryContainer,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // العنوان الرئيسي للشريحة
                Text(
                  slide.title(isArabic),
                  textAlign: TextAlign.center,
                  style: textTheme.headlineSmall?.copyWith(
                    fontSize: 25,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 14),

                // الوصف
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Text(
                    slide.description(isArabic),
                    textAlign: TextAlign.center,
                    style: textTheme.bodyLarge?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontSize: 15.5,
                      height: 1.65,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
