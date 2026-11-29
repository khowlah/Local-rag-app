/// النصوص وهوية التطبيق باللغتين العربية والإنجليزية.
abstract final class AppStrings {
  static String appName(bool isArabic) => isArabic ? 'سديد' : 'Sadeed';

  static String appTagline(bool isArabic) => isArabic
      ? 'رفيقك الذكي للمستندات والمعرفة دون إنترنت'
      : 'Your offline smart PDF & knowledge companion';

  static String chatIntro(bool isArabic) => isArabic
      ? 'ارفع ملف PDF واطرح أي سؤال حول محتواه بدقة وموثوقية.'
      : 'Upload a PDF and ask grounded questions about its content.';
}
