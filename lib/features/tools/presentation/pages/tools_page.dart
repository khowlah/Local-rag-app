import 'package:flutter/material.dart';

import '../../../../core/services/rag_backend_controller.dart';
import '../../../../core/utils/locale_utils.dart';
import '../../../auth/data/models/local_user.dart';
import '../../../chat/presentation/pages/chat_page.dart';

/// واجهة «الأدوات الذكية» مطابقة للتصميم المرجعي مع تفعيل أداة «اسأل مستندك».
class ToolsPage extends StatelessWidget {
  final UserSession session;
  final VoidCallback onLogout;
  final VoidCallback onToggleLanguage;
  final Locale currentLocale;
  final RagBackendController backendController;

  const ToolsPage({
    super.key,
    required this.session,
    required this.onLogout,
    required this.onToggleLanguage,
    required this.currentLocale,
    required this.backendController,
  });

  bool get isArabic => LocaleUtils.isArabic(currentLocale);

  void _openAskDocument(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatPage(
          session: session,
          onLogout: onLogout,
          onToggleLanguage: onToggleLanguage,
          currentLocale: currentLocale,
          backendController: backendController,
        ),
      ),
    );
  }

  void _showSoonMessage(BuildContext context, String toolName) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isArabic
              ? 'أداة «$toolName» ستتوفر قريباً في التحديث القادم.'
              : '"$toolName" will be available soon in an upcoming update.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final peachBg = isDark ? const Color(0xFF3E2D20) : const Color(0xFFFBEAD9);
    final peachFg = isDark ? const Color(0xFFF3B786) : const Color(0xFFB56B34);
    final blueBg = isDark ? const Color(0xFF1F2F3F) : const Color(0xFFE5EFF8);
    final blueFg = isDark ? const Color(0xFF8AB8E6) : const Color(0xFF456D96);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  isArabic ? 'الأدوات الذكية' : 'Smart Tools',
                  style: theme.textTheme.headlineSmall?.copyWith(fontSize: 26),
                ),
                const SizedBox(height: 4),
                Text(
                  isArabic ? 'كلها تعمل دون إنترنت' : 'All work offline',
                  style: theme.textTheme.bodyMedium?.copyWith(fontSize: 13.5),
                ),
                const SizedBox(height: 20),

                _ToolRowCard(
                  icon: Icons.chat_bubble_outline_rounded,
                  iconBg: colorScheme.primaryContainer,
                  iconColor: colorScheme.primary,
                  title: isArabic ? 'اسأل مستندك' : 'Ask Your Document',
                  subtitle: isArabic
                      ? 'محادثة ذكية مع ملفاتك'
                      : 'Smart Q&A with your files',
                  badgeLabel: isArabic ? 'متاح' : 'Available',
                  isAvailable: true,
                  onTap: () => _openAskDocument(context),
                ),
                const SizedBox(height: 12),

                _ToolRowCard(
                  icon: Icons.auto_awesome_outlined,
                  iconBg: peachBg,
                  iconColor: peachFg,
                  title: isArabic ? 'المُلخّص الذكي' : 'Smart Summary',
                  subtitle: isArabic
                      ? 'خلاصة أي ملف بنقاط'
                      : 'Key points from any file',
                  badgeLabel: isArabic ? 'قريباً' : 'Soon',
                  isAvailable: false,
                  onTap: () => _showSoonMessage(
                    context,
                    isArabic ? 'المُلخّص الذكي' : 'Smart Summary',
                  ),
                ),
                const SizedBox(height: 12),

                _ToolRowCard(
                  icon: Icons.layers_outlined,
                  iconBg: blueBg,
                  iconColor: blueFg,
                  title: isArabic ? 'بطاقات الاستذكار' : 'Flashcards',
                  subtitle: isArabic
                      ? 'راجع بالتكرار المتباعد'
                      : 'Review with spaced repetition',
                  badgeLabel: isArabic ? 'قريباً' : 'Soon',
                  isAvailable: false,
                  onTap: () => _showSoonMessage(
                    context,
                    isArabic ? 'بطاقات الاستذكار' : 'Flashcards',
                  ),
                ),
                const SizedBox(height: 12),

                _ToolRowCard(
                  icon: Icons.checklist_rounded,
                  iconBg: blueBg,
                  iconColor: blueFg,
                  title: isArabic ? 'مولّد الاختبارات' : 'Quiz Generator',
                  subtitle: isArabic
                      ? 'اختبر فهمك بسرعة'
                      : 'Test your understanding fast',
                  badgeLabel: isArabic ? 'قريباً' : 'Soon',
                  isAvailable: false,
                  onTap: () => _showSoonMessage(
                    context,
                    isArabic ? 'مولّد الاختبارات' : 'Quiz Generator',
                  ),
                ),
                const SizedBox(height: 12),

                _ToolRowCard(
                  icon: Icons.edit_note_rounded,
                  iconBg: peachBg,
                  iconColor: peachFg,
                  title: isArabic ? 'دفتر الملاحظات' : 'Notebook',
                  subtitle: isArabic
                      ? 'دوّن أفكارك الدراسية'
                      : 'Jot down your notes',
                  badgeLabel: isArabic ? 'قريباً' : 'Soon',
                  isAvailable: false,
                  onTap: () => _showSoonMessage(
                    context,
                    isArabic ? 'دفتر الملاحظات' : 'Notebook',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ToolRowCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String badgeLabel;
  final bool isAvailable;
  final VoidCallback onTap;

  const _ToolRowCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.badgeLabel,
    required this.isAvailable,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: isAvailable
                      ? colorScheme.primaryContainer
                      : colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  badgeLabel,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isAvailable
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
