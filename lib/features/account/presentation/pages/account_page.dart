import 'package:flutter/material.dart';

import '../../../../core/services/rag_backend_controller.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/locale_utils.dart';
import '../../../auth/data/models/local_user.dart';
import '../../../auth/data/services/local_auth_service.dart';

/// واجهة «حسابي» مطابقة للتصميم المرجعي بدون عداد الأيام، مع إحصائيات حية وتعديلات الحساب.
class AccountPage extends StatefulWidget {
  final UserSession session;
  final LocalAuthService authService;
  final RagBackendController backendController;
  final Locale currentLocale;
  final ValueChanged<UserSession> onSessionUpdated;
  final VoidCallback onLogout;
  final VoidCallback onOpenRegister;

  const AccountPage({
    super.key,
    required this.session,
    required this.authService,
    required this.backendController,
    required this.currentLocale,
    required this.onSessionUpdated,
    required this.onLogout,
    required this.onOpenRegister,
  });

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  bool get isArabic => LocaleUtils.isArabic(widget.currentLocale);

  @override
  void initState() {
    super.initState();
    widget.backendController.addListener(_onBackendChanged);
  }

  @override
  void dispose() {
    widget.backendController.removeListener(_onBackendChanged);
    super.dispose();
  }

  void _onBackendChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _showEditNameDialog() async {
    final controller = TextEditingController(
      text: widget.session.displayName,
    );

    final updated = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(isArabic ? 'تعديل الاسم' : 'Edit Name'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(
              labelText: isArabic ? 'الاسم الظاهر' : 'Display Name',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(isArabic ? 'إلغاء' : 'Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: Text(isArabic ? 'حفظ' : 'Save'),
            ),
          ],
        );
      },
    );

    if (updated == null || updated.isEmpty || !mounted) return;
    final newSession = await widget.authService.updateDisplayName(updated);
    if (newSession != null && mounted) {
      widget.onSessionUpdated(newSession);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic ? 'تم تحديث الاسم بنجاح.' : 'Name updated successfully.',
          ),
        ),
      );
    }
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(isArabic ? 'تسجيل الخروج' : 'Sign Out'),
          content: Text(
            widget.session.isGuest
                ? (isArabic
                    ? 'هل تريد الخروج من وضع الضيف والعودة إلى شاشة تسجيل الدخول؟'
                    : 'Exit guest mode and return to the sign-in screen?')
                : (isArabic
                    ? 'هل تريد تسجيل الخروج؟ ستبقى ملفاتك وحسابك محفوظة محلياً على جهازك.'
                    : 'Sign out? Your local account and files will remain saved on your device.'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(isArabic ? 'إلغاء' : 'Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
              ),
              child: Text(isArabic ? 'تسجيل الخروج' : 'Sign Out'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      widget.onLogout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isGuest = widget.session.isGuest;

    final displayName = isGuest
        ? (isArabic ? 'ضيف' : 'Guest')
        : (widget.session.displayName.trim().isNotEmpty
            ? widget.session.displayName.trim()
            : widget.session.identifier);

    final subtitle = isGuest
        ? (isArabic ? 'زائر' : 'Visitor')
        : widget.session.identifier;

    final filesCount = widget.backendController.recentFiles.length;
    final questionsCount = widget.backendController.totalQuestionsAsked;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // العنوان الرئيسي
                Text(
                  isArabic ? 'حسابي' : 'Account',
                  style: theme.textTheme.headlineSmall?.copyWith(fontSize: 26),
                ),
                const SizedBox(height: 18),

                // 1. بطاقة الملف الشخصي
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 26,
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 84,
                          height: 84,
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isGuest
                                ? Icons.eco_rounded
                                : Icons.person_outline_rounded,
                            size: 38,
                            color: colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                displayName,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontSize: 20,
                                ),
                              ),
                            ),
                            if (!isGuest) ...[
                              const SizedBox(width: 4),
                              IconButton(
                                tooltip:
                                    isArabic ? 'تعديل الاسم' : 'Edit Name',
                                icon: Icon(
                                  Icons.edit_outlined,
                                  size: 18,
                                  color: colorScheme.primary,
                                ),
                                onPressed: _showEditNameDialog,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // 2. بطاقتا الإحصائيات (بدون بطاقة الأيام المتتالية)
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        icon: Icons.description_outlined,
                        value: '$filesCount',
                        label: isArabic ? 'ملف مرفوع' : 'Uploaded Files',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        icon: Icons.chat_bubble_outline_rounded,
                        value: '$questionsCount',
                        label: isArabic ? 'سؤال مطروح' : 'Questions Asked',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // 3. بطاقة تنبيه الضيف أو بطاقة الأمان للحساب المسجل
                if (isGuest)
                  Material(
                    color: isDark
                        ? const Color(0xFF3E2D20)
                        : const Color(0xFFFBE6D2),
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: widget.onOpenRegister,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 15,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                isArabic
                                    ? 'أنت تستخدم التطبيق كضيف. أنشئ حساباً لحفظ ملفك الشخصي.'
                                    : 'You are using the app as a guest. Create an account to save your profile.',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  height: 1.5,
                                  fontWeight: FontWeight.w500,
                                  color: isDark
                                      ? const Color(0xFFF8DCC1)
                                      : const Color(0xFF5D3A1A),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 15,
                              color: isDark
                                  ? const Color(0xFFF8DCC1)
                                  : const Color(0xFF5D3A1A),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 15,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.verified_user_outlined,
                              size: 20,
                              color: colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isArabic
                                      ? 'حساب محلي مشفّر'
                                      : 'Encrypted Local Account',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontSize: 14.5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isArabic
                                      ? 'بياناتك محفوظة على جهازك ومحمية بتشفير SHA-256.'
                                      : 'Your credentials are stored locally with SHA-256 hashing.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 18),

                // 4. زر تسجيل الخروج
                OutlinedButton.icon(
                  onPressed: _confirmLogout,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colorScheme.error,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  icon: const Icon(Icons.logout_rounded, size: 20),
                  label: Text(
                    isArabic ? 'تسجيل الخروج' : 'Sign Out',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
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

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
        child: Column(
          children: [
            Icon(icon, size: 22, color: colorScheme.primary),
            const SizedBox(height: 10),
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
