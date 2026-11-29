import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/services/app_settings_service.dart';
import '../../../../core/services/rag_backend_controller.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/locale_utils.dart';

/// صفحة الإعدادات الكاملة لتطبيق «سديد» (المظهر، اللغة، التخزين المحلي، الخادم المحلي).
class SettingsPage extends StatefulWidget {
  final ThemeMode currentThemeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final Locale currentLocale;
  final ValueChanged<Locale> onLocaleChanged;
  final AppSettingsService settingsService;
  final RagBackendController backendController;

  const SettingsPage({
    super.key,
    required this.currentThemeMode,
    required this.onThemeModeChanged,
    required this.currentLocale,
    required this.onLocaleChanged,
    required this.settingsService,
    required this.backendController,
  });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final TextEditingController _serverUrlController;
  LocalStorageStats _storageStats =
      const LocalStorageStats(fileCount: 0, totalBytes: 0);
  bool _isClearingStorage = false;
  String _lastSyncedBaseUrl = '';

  bool get isArabic => LocaleUtils.isArabic(widget.currentLocale);

  @override
  void initState() {
    super.initState();
    _lastSyncedBaseUrl = widget.backendController.baseUrl;
    _serverUrlController = TextEditingController(text: _lastSyncedBaseUrl);
    widget.backendController.addListener(_onBackendChanged);
    _refreshStorageStats();
  }

  @override
  void dispose() {
    widget.backendController.removeListener(_onBackendChanged);
    _serverUrlController.dispose();
    super.dispose();
  }

  void _onBackendChanged() {
    if (!mounted) return;
    final currentUrl = widget.backendController.baseUrl;
    if (currentUrl != _lastSyncedBaseUrl) {
      _lastSyncedBaseUrl = currentUrl;
      _serverUrlController.text = currentUrl;
    }
    _refreshStorageStats();
    setState(() {});
  }

  Future<void> _refreshStorageStats() async {
    final stats = await widget.settingsService.getStorageStats();
    if (!mounted) return;
    setState(() {
      _storageStats = stats;
    });
  }

  Future<void> _confirmAndClearStorage() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(isArabic ? 'مسح التخزين المحلي' : 'Clear Local Storage'),
          content: Text(
            isArabic
                ? 'سيتم مسح سجل الملفات المرفوعة والبيانات المؤقتة المحفوظة محلياً دون حذف حسابك.'
                : 'This will clear cached uploaded file records and temporary local data without deleting your account.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(isArabic ? 'إلغاء' : 'Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(isArabic ? 'مسح الكل' : 'Clear All'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isClearingStorage = true;
    });

    await widget.settingsService.clearCachedData();
    widget.backendController.clearLocalDocumentState();
    await _refreshStorageStats();

    if (!mounted) return;
    setState(() {
      _isClearingStorage = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isArabic
              ? 'تم مسح البيانات المحلية المؤقتة بنجاح.'
              : 'Local cached data cleared successfully.',
        ),
      ),
    );
  }

  Future<void> _connectToServer() async {
    FocusScope.of(context).unfocus();
    final ok = await widget.backendController.connectToUrl(
      _serverUrlController.text,
      isArabic: isArabic,
    );

    if (!mounted) return;
    await _refreshStorageStats();
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? (isArabic
                  ? 'تم الاتصال بالخادم المحلي بنجاح.'
                  : 'Connected to the local server successfully.')
              : (isArabic
                  ? 'تعذر الاتصال بالخادم. تحقق من العنوان وتشغيل الخادم.'
                  : 'Could not reach the server. Check the URL and server status.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final subtleBg =
        isDark ? AppColors.darkSurfaceSubtle : AppColors.surfaceSubtle;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;

    final backend = widget.backendController;

    final Color statusColor;
    final String statusLabel;
    if (backend.backendReady) {
      statusColor = AppColors.success;
      statusLabel = isArabic ? 'متصل وجاهز' : 'Connected & Ready';
    } else if (backend.isCheckingConnection) {
      statusColor = AppColors.warning;
      statusLabel = isArabic ? 'جارٍ الاتصال...' : 'Connecting...';
    } else {
      statusColor = colorScheme.error;
      statusLabel = isArabic ? 'غير متصل' : 'Disconnected';
    }

    final fileSummary = isArabic
        ? '${_storageStats.fileCount} ملف · ${_storageStats.formattedSize(true)}'
        : '${_storageStats.fileCount} files · ${_storageStats.formattedSize(false)}';

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // عنوان الصفحة
                Text(
                  isArabic ? 'الإعدادات' : 'Settings',
                  style: theme.textTheme.headlineSmall?.copyWith(fontSize: 26),
                ),
                const SizedBox(height: 18),

                // 1. بطاقة المظهر
                _SettingsSectionCard(
                  icon: Icons.wb_sunny_outlined,
                  title: isArabic ? 'المظهر' : 'Appearance',
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: subtleBg,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        _ThemeModeOption(
                          icon: Icons.wb_sunny_outlined,
                          label: isArabic ? 'نهاري' : 'Light',
                          selected: widget.currentThemeMode == ThemeMode.light,
                          onTap: () =>
                              widget.onThemeModeChanged(ThemeMode.light),
                        ),
                        _ThemeModeOption(
                          icon: Icons.dark_mode_outlined,
                          label: isArabic ? 'ليلي' : 'Dark',
                          selected: widget.currentThemeMode == ThemeMode.dark,
                          onTap: () =>
                              widget.onThemeModeChanged(ThemeMode.dark),
                        ),
                        _ThemeModeOption(
                          icon: Icons.smartphone_rounded,
                          label: isArabic ? 'تلقائي' : 'System',
                          selected: widget.currentThemeMode == ThemeMode.system,
                          onTap: () =>
                              widget.onThemeModeChanged(ThemeMode.system),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // 2. بطاقة اللغة
                _SettingsSectionCard(
                  icon: Icons.translate_rounded,
                  title: isArabic ? 'اللغة' : 'Language',
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: subtleBg,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        _LanguageOption(
                          label: 'العربية',
                          selected: isArabic,
                          onTap: () => widget.onLocaleChanged(
                            const Locale('ar'),
                          ),
                        ),
                        _LanguageOption(
                          label: 'English',
                          selected: !isArabic,
                          onTap: () => widget.onLocaleChanged(
                            const Locale('en'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // 3. بطاقة التخزين المحلي
                _SettingsSectionCard(
                  icon: Icons.storage_rounded,
                  title: isArabic ? 'التخزين المحلي' : 'Local Storage',
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          fileSummary,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton(
                        onPressed:
                            _isClearingStorage ? null : _confirmAndClearStorage,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 10,
                          ),
                          side: BorderSide(color: borderColor),
                        ),
                        child: _isClearingStorage
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(isArabic ? 'مسح الكل' : 'Clear All'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // 4. بطاقة الخادم المحلي
                _SettingsSectionCard(
                  icon: Icons.dns_outlined,
                  title: isArabic ? 'الخادم المحلي' : 'Local Server',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: statusColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            statusLabel,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _serverUrlController,
                              textDirection: TextDirection.ltr,
                              keyboardType: TextInputType.url,
                              decoration: const InputDecoration(
                                hintText: 'http://127.0.0.1:8000',
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 13,
                                ),
                              ),
                              onSubmitted: (_) => _connectToServer(),
                            ),
                          ),
                          const SizedBox(width: 10),
                          FilledButton.icon(
                            onPressed: backend.isCheckingConnection
                                ? null
                                : _connectToServer,
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 13,
                              ),
                            ),
                            icon: backend.isCheckingConnection
                                ? SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: colorScheme.onPrimary,
                                    ),
                                  )
                                : const Icon(Icons.refresh_rounded, size: 18),
                            label: Text(isArabic ? 'اتصال' : 'Connect'),
                          ),
                        ],
                      ),
                      if (!kIsWeb && Platform.isAndroid) ...[
                        const SizedBox(height: 10),
                        Text(
                          isArabic
                              ? 'للمحاكي استخدم: http://10.0.2.2:8000 • وللهاتف عبر Wi-Fi استخدم IP الكمبيوتر.'
                              : 'Emulator: http://10.0.2.2:8000 • Phone over Wi-Fi: use PC LAN IP.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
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

class _SettingsSectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget child;

  const _SettingsSectionCard({
    required this.icon,
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(fontSize: 16),
                ),
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

class _ThemeModeOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeModeOption({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
          decoration: BoxDecoration(
            color: selected ? colorScheme.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 19,
                color: selected
                    ? colorScheme.onSurface
                    : colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected
                      ? colorScheme.onSurface
                      : colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LanguageOption extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LanguageOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: selected ? colorScheme.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected
                  ? colorScheme.primary
                  : colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
