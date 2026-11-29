import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/constants/app_strings.dart';
import 'core/services/app_settings_service.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/locale_utils.dart';
import 'core/widgets/sadeed_logo.dart';
import 'features/auth/data/models/local_user.dart';
import 'features/auth/data/services/local_auth_service.dart';
import 'features/auth/presentation/pages/login_page.dart';
import 'features/navigation/presentation/pages/main_shell_page.dart';
import 'features/onboarding/presentation/pages/onboarding_page.dart';

class RagPdfApp extends StatefulWidget {
  final LocalAuthService? authService;
  final AppSettingsService? settingsService;

  const RagPdfApp({
    super.key,
    this.authService,
    this.settingsService,
  });

  @override
  State<RagPdfApp> createState() => _RagPdfAppState();
}

class _RagPdfAppState extends State<RagPdfApp> {
  late final LocalAuthService _authService;
  late final AppSettingsService _settingsService;

  // اللغة الافتراضية: العربية مع دعم RTL
  Locale _locale = LocaleUtils.defaultLocale;
  ThemeMode _themeMode = ThemeMode.system;
  bool _isBootstrapping = true;
  bool _onboardingCompleted = false;
  bool _openRegisterOnLogin = false;
  UserSession? _activeSession;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? LocalAuthService();
    _settingsService = widget.settingsService ?? AppSettingsService();
    _bootstrapApp();
  }

  Future<void> _bootstrapApp() async {
    final onboardingDone = await _authService.isOnboardingCompleted();
    final session = await _authService.getActiveSession();
    final savedLocale = await _settingsService.getLocale();
    final savedThemeMode = await _settingsService.getThemeMode();

    if (!mounted) return;
    setState(() {
      _onboardingCompleted = onboardingDone;
      _activeSession = session;
      _locale = savedLocale;
      _themeMode = savedThemeMode;
      _isBootstrapping = false;
    });
  }

  Future<void> _setLocale(Locale nextLocale) async {
    if (_locale == nextLocale) return;
    setState(() {
      _locale = nextLocale;
    });
    await _settingsService.setLocale(nextLocale);
  }

  void _toggleLanguage() {
    _setLocale(LocaleUtils.toggle(_locale));
  }

  Future<void> _setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    setState(() {
      _themeMode = mode;
    });
    await _settingsService.setThemeMode(mode);
  }

  Future<void> _completeOnboarding() async {
    await _authService.setOnboardingCompleted(true);
    if (!mounted) return;
    setState(() {
      _onboardingCompleted = true;
    });
  }

  void _handleAuthenticated(UserSession session) {
    setState(() {
      _activeSession = session;
      _openRegisterOnLogin = false;
    });
  }

  void _handleSessionUpdated(UserSession session) {
    setState(() {
      _activeSession = session;
    });
  }

  Future<void> _handleLogout({bool openRegister = false}) async {
    await _authService.logout();
    if (!mounted) return;
    setState(() {
      _activeSession = null;
      _openRegisterOnLogin = openRegister;
    });
  }

  Widget _buildHome() {
    if (_isBootstrapping) {
      return const Scaffold(
        key: ValueKey('bootstrap'),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SadeedLogo(size: 112),
              SizedBox(height: 18),
              CircularProgressIndicator(color: AppColors.primary),
            ],
          ),
        ),
      );
    }

    if (_activeSession != null) {
      return MainShellPage(
        key: const ValueKey('shell'),
        session: _activeSession!,
        authService: _authService,
        onSessionUpdated: _handleSessionUpdated,
        onLogout: () => _handleLogout(),
        onOpenRegister: () => _handleLogout(openRegister: true),
        currentThemeMode: _themeMode,
        onThemeModeChanged: _setThemeMode,
        currentLocale: _locale,
        onLocaleChanged: _setLocale,
        onToggleLanguage: _toggleLanguage,
        settingsService: _settingsService,
      );
    }

    if (!_onboardingCompleted) {
      return OnboardingPage(
        key: const ValueKey('onboarding'),
        onComplete: _completeOnboarding,
        onToggleLanguage: _toggleLanguage,
        currentLocale: _locale,
      );
    }

    return LoginPage(
      key: ValueKey('login_${_openRegisterOnLogin ? 'reg' : 'in'}'),
      authService: _authService,
      onAuthenticated: _handleAuthenticated,
      onToggleLanguage: _toggleLanguage,
      currentLocale: _locale,
      initialRegisterMode: _openRegisterOnLogin,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = LocaleUtils.isArabic(_locale);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: AppStrings.appName(isArabic),
      locale: _locale,
      supportedLocales: LocaleUtils.supportedLocales,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: _themeMode,
      builder: (context, child) {
        return Directionality(
          textDirection: LocaleUtils.textDirectionFor(_locale),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: _buildHome(),
      ),
    );
  }
}
