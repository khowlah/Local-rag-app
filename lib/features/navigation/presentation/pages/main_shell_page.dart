import 'package:flutter/material.dart';

import '../../../../core/services/app_settings_service.dart';
import '../../../../core/services/rag_backend_controller.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/locale_utils.dart';
import '../../../account/presentation/pages/account_page.dart';
import '../../../auth/data/models/local_user.dart';
import '../../../auth/data/services/local_auth_service.dart';
import '../../../home/presentation/pages/home_page.dart';
import '../../../library/presentation/pages/library_page.dart';
import '../../../settings/presentation/pages/settings_page.dart';
import '../../../tools/presentation/pages/tools_page.dart';

/// الهيكل الرئيسي للتنقل السفلي ذي الخمسة أقسام في تطبيق «سديد».
class MainShellPage extends StatefulWidget {
  final UserSession session;
  final LocalAuthService authService;
  final ValueChanged<UserSession> onSessionUpdated;
  final VoidCallback onLogout;
  final VoidCallback onOpenRegister;
  final ThemeMode currentThemeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final Locale currentLocale;
  final ValueChanged<Locale> onLocaleChanged;
  final VoidCallback onToggleLanguage;
  final AppSettingsService settingsService;

  const MainShellPage({
    super.key,
    required this.session,
    required this.authService,
    required this.onSessionUpdated,
    required this.onLogout,
    required this.onOpenRegister,
    required this.currentThemeMode,
    required this.onThemeModeChanged,
    required this.currentLocale,
    required this.onLocaleChanged,
    required this.onToggleLanguage,
    required this.settingsService,
  });

  @override
  State<MainShellPage> createState() => _MainShellPageState();
}

class _MainShellPageState extends State<MainShellPage> {
  int _currentIndex = 0;
  late final RagBackendController _backendController;

  bool get isArabic => LocaleUtils.isArabic(widget.currentLocale);

  @override
  void initState() {
    super.initState();
    _backendController = RagBackendController(
      settingsService: widget.settingsService,
    );
    _backendController.initAndStart(isArabic: isArabic);
  }

  @override
  void dispose() {
    _backendController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          HomePage(
            session: widget.session,
            onLogout: widget.onLogout,
            onToggleLanguage: widget.onToggleLanguage,
            currentLocale: widget.currentLocale,
            backendController: _backendController,
            onOpenLibrary: () {
              setState(() {
                _currentIndex = 1;
              });
            },
          ),
          LibraryPage(
            session: widget.session,
            onLogout: widget.onLogout,
            onToggleLanguage: widget.onToggleLanguage,
            currentLocale: widget.currentLocale,
            backendController: _backendController,
          ),
          ToolsPage(
            session: widget.session,
            onLogout: widget.onLogout,
            onToggleLanguage: widget.onToggleLanguage,
            currentLocale: widget.currentLocale,
            backendController: _backendController,
          ),
          AccountPage(
            session: widget.session,
            authService: widget.authService,
            backendController: _backendController,
            currentLocale: widget.currentLocale,
            onSessionUpdated: widget.onSessionUpdated,
            onLogout: widget.onLogout,
            onOpenRegister: widget.onOpenRegister,
          ),
          SettingsPage(
            currentThemeMode: widget.currentThemeMode,
            onThemeModeChanged: widget.onThemeModeChanged,
            currentLocale: widget.currentLocale,
            onLocaleChanged: widget.onLocaleChanged,
            settingsService: widget.settingsService,
            backendController: _backendController,
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: borderColor)),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home_rounded),
              label: isArabic ? 'الرئيسية' : 'Home',
            ),
            NavigationDestination(
              icon: const Icon(Icons.library_books_outlined),
              selectedIcon: const Icon(Icons.library_books_rounded),
              label: isArabic ? 'مكتبي' : 'Library',
            ),
            NavigationDestination(
              icon: const Icon(Icons.auto_awesome_outlined),
              selectedIcon: const Icon(Icons.auto_awesome_rounded),
              label: isArabic ? 'الأدوات' : 'Tools',
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline_rounded),
              selectedIcon: const Icon(Icons.person_rounded),
              label: isArabic ? 'حسابي' : 'Account',
            ),
            NavigationDestination(
              icon: const Icon(Icons.settings_outlined),
              selectedIcon: const Icon(Icons.settings_rounded),
              label: isArabic ? 'الإعدادات' : 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}
