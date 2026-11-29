import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/locale_utils.dart';
import '../../../../core/widgets/sadeed_logo.dart';
import '../models/onboarding_slide.dart';
import '../widgets/onboarding_slide_view.dart';

/// شاشات الترحيب الثلاث لتطبيق «سديد» قبل الدخول إلى الشاشة الرئيسية.
class OnboardingPage extends StatefulWidget {
  final VoidCallback onComplete;
  final VoidCallback onToggleLanguage;
  final Locale currentLocale;

  const OnboardingPage({
    super.key,
    required this.onComplete,
    required this.onToggleLanguage,
    required this.currentLocale,
  });

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  static const List<OnboardingSlide> _slides = [
    OnboardingSlide(
      icon: Icons.lock_outline_rounded,
      useBrandLogo: true,
      badgeAr: 'خصوصية ١٠٠٪ على جهازك',
      badgeEn: '100% On-Device Privacy',
      titleAr: 'ادرس بذكاء دون إنترنت',
      titleEn: 'Study Smartly Offline',
      descriptionAr:
          'ملفاتك الدراسية ومستنداتك تبقى محلياً على جهازك بالكامل، لتذاكر بتركيز وهدوء دون الحاجة إلى اتصال بالإنترنت.',
      descriptionEn:
          'Your study documents stay completely on your device, giving you calm, focused learning with zero internet dependency.',
    ),
    OnboardingSlide(
      icon: Icons.auto_stories_outlined,
      badgeAr: 'فهم دقيق لمحتوى PDF',
      badgeEn: 'Smart PDF Understanding',
      titleAr: 'ارفع ملفاتك واسأل بحرية',
      titleEn: 'Upload PDFs & Ask Freely',
      descriptionAr:
          'اختر أي ملف PDF ليقوم «سديد» بتحليله وتقسيمه دلالياً، ثم اطرح أسئلتك واحصل على إجابة مباشرة من محتوى المستند.',
      descriptionEn:
          'Pick any PDF and let Sadeed analyze and index it semantically, then ask questions grounded directly in your file.',
    ),
    OnboardingSlide(
      icon: Icons.verified_outlined,
      badgeAr: 'تحقق دلالي ضد الهلوسة',
      badgeEn: 'Semantic Answer Guardrail',
      titleAr: 'إجابات موثوقة ومحققة',
      titleEn: 'Verified & Reliable Answers',
      descriptionAr:
          'تمر كل إجابة عبر طبقة تحقق دلالي تعرض نسبة التطابق ومؤشر الموثوقية لضمان دقة المعلومة المستخرجة.',
      descriptionEn:
          'Every answer passes through semantic validation with similarity and reliability scores to ensure trustworthy results.',
    ),
  ];

  bool get isArabic => LocaleUtils.isArabic(widget.currentLocale);
  bool get isLastPage => _currentIndex == _slides.length - 1;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToNextPage() {
    if (isLastPage) {
      widget.onComplete();
      return;
    }
    _pageController.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  void _goToPreviousPage() {
    if (_currentIndex == 0) return;
    _pageController.previousPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // الشريط العلوي: شعار «سديد» + تبديل اللغة + زر التخطي
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  const SadeedLogo(size: 40),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: widget.onToggleLanguage,
                    icon: const Icon(Icons.language, size: 18),
                    label: Text(isArabic ? 'English' : 'عربي'),
                  ),
                  const SizedBox(width: 4),
                  TextButton(
                    onPressed: widget.onComplete,
                    child: Text(
                      isArabic ? 'تخطي' : 'Skip',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // محتوى الشرائح الثلاث
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (index) {
                  setState(() {
                    _currentIndex = index;
                  });
                },
                itemBuilder: (context, index) {
                  return OnboardingSlideView(
                    slide: _slides[index],
                    isArabic: isArabic,
                  );
                },
              ),
            ),

            // مؤشرات الصفحات وأزرار التنقل السفلية
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_slides.length, (index) {
                      final isActive = index == _currentIndex;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 240),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        height: 8,
                        width: isActive ? 26 : 8,
                        decoration: BoxDecoration(
                          color: isActive
                              ? AppColors.primary
                              : AppColors.border,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      if (_currentIndex > 0) ...[
                        Expanded(
                          flex: 1,
                          child: OutlinedButton(
                            onPressed: _goToPreviousPage,
                            child: Text(isArabic ? 'السابق' : 'Back'),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          onPressed: _goToNextPage,
                          child: Text(
                            isLastPage
                                ? (isArabic ? 'ابدأ الآن' : 'Get Started')
                                : (isArabic ? 'التالي' : 'Next'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
