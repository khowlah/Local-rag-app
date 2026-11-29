import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// شعار تطبيق «سديد» المفرّغ الخلفية، متكيف مع الوضعين النهاري والليلي.
class SadeedLogo extends StatelessWidget {
  final double size;

  const SadeedLogo({
    super.key,
    this.size = 96,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final image = Image.asset(
      'assets/branding/sadeed_logo.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
    );

    if (!isDark) {
      return image;
    }

    // في الوضع الليلي نضيف هالة فاتحة ناعمة للحفاظ على وضوح حروف «سديد» الداكنة
    return Container(
      padding: EdgeInsets.all(size * 0.08),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(size * 0.24),
      ),
      child: image,
    );
  }
}
