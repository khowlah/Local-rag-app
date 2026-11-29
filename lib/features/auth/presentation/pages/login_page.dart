import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/locale_utils.dart';
import '../../../../core/widgets/sadeed_logo.dart';
import '../../data/models/local_user.dart';
import '../../data/services/local_auth_service.dart';

/// صفحة تسجيل الدخول وإنشاء الحساب المحلي المشفّر لتطبيق «سديد».
class LoginPage extends StatefulWidget {
  final LocalAuthService authService;
  final ValueChanged<UserSession> onAuthenticated;
  final VoidCallback onToggleLanguage;
  final Locale currentLocale;
  final bool initialRegisterMode;

  const LoginPage({
    super.key,
    required this.authService,
    required this.onAuthenticated,
    required this.onToggleLanguage,
    required this.currentLocale,
    this.initialRegisterMode = false,
  });

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _displayNameController = TextEditingController();

  bool _isRegisterMode = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _rememberMe = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  bool get isArabic => LocaleUtils.isArabic(widget.currentLocale);

  @override
  void initState() {
    super.initState();
    _isRegisterMode = widget.initialRegisterMode;
    _loadRememberedState();
  }

  Future<void> _loadRememberedState() async {
    final remember = await widget.authService.isRememberMeEnabled();
    final savedIdentifier = await widget.authService.getRememberedIdentifier();
    if (!mounted) return;
    setState(() {
      _rememberMe = remember;
      if (remember && savedIdentifier.isNotEmpty) {
        _identifierController.text = savedIdentifier;
      }
    });
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _displayNameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    final identifier = _identifierController.text.trim();
    final password = _passwordController.text;

    if (_isRegisterMode && password != _confirmPasswordController.text) {
      setState(() {
        _errorMessage = isArabic
            ? 'كلمتا المرور غير متطابقتين.'
            : 'Passwords do not match.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final result = _isRegisterMode
        ? await widget.authService.register(
            identifier: identifier,
            password: password,
            displayName: _displayNameController.text,
            rememberMe: _rememberMe,
          )
        : await widget.authService.login(
            identifier: identifier,
            password: password,
            rememberMe: _rememberMe,
          );

    if (!mounted) return;

    setState(() {
      _isSubmitting = false;
    });

    if (result.success && result.session != null) {
      widget.onAuthenticated(result.session!);
    } else {
      setState(() {
        _errorMessage = result.error(isArabic);
      });
    }
  }

  Future<void> _continueAsGuest() async {
    if (_isSubmitting) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final session = await widget.authService.continueAsGuest();
    if (!mounted) return;

    setState(() {
      _isSubmitting = false;
    });
    widget.onAuthenticated(session);
  }

  void _toggleMode() {
    setState(() {
      _isRegisterMode = !_isRegisterMode;
      _errorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight:
                      (constraints.maxHeight - 32).clamp(0, double.infinity),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // زر تبديل اللغة في الأعلى
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: TextButton.icon(
                              onPressed: widget.onToggleLanguage,
                              icon: const Icon(Icons.language, size: 18),
                              label: Text(isArabic ? 'English' : 'عربي'),
                            ),
                          ),
                          const SizedBox(height: 4),

                          // شعار «سديد» المفرّغ الخلفية
                          const Center(
                            child: SadeedLogo(size: 74),
                          ),
                          const SizedBox(height: 8),

                          // العنوان الرئيسي
                          Text(
                            _isRegisterMode
                                ? (isArabic
                                    ? 'إنشاء حساب جديد'
                                    : 'Create Account')
                                : (isArabic ? 'تسجيل الدخول' : 'Sign In'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),

                          // الوصف الفرعي
                          Text(
                            isArabic
                                ? 'حسابك محفوظ على جهازك ومشفّر'
                                : 'Your account is stored and encrypted on your device',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.5,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 16),

                          if (_isRegisterMode) ...[
                            _FieldLabel(
                              text: isArabic
                                  ? 'الاسم (اختياري)'
                                  : 'Name (Optional)',
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _displayNameController,
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                hintText: isArabic
                                    ? 'أدخل اسمك'
                                    : 'Enter your name',
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],

                          // حقل البريد الإلكتروني أو اسم المستخدم
                          _FieldLabel(
                            text: isArabic
                                ? 'البريد الإلكتروني أو اسم المستخدم'
                                : 'Email or Username',
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _identifierController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(),
                          ),
                          const SizedBox(height: 18),

                          // حقل كلمة المرور
                          _FieldLabel(
                            text: isArabic ? 'كلمة المرور' : 'Password',
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            textInputAction: _isRegisterMode
                                ? TextInputAction.next
                                : TextInputAction.done,
                            onSubmitted: (_) {
                              if (!_isRegisterMode) _submit();
                            },
                            decoration: InputDecoration(
                              suffixIcon: IconButton(
                                tooltip: _obscurePassword
                                    ? (isArabic ? 'إظهار' : 'Show')
                                    : (isArabic ? 'إخفاء' : 'Hide'),
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  color: AppColors.textSecondary,
                                  size: 20,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                              ),
                            ),
                          ),

                          if (_isRegisterMode) ...[
                            const SizedBox(height: 16),
                            _FieldLabel(
                              text: isArabic
                                  ? 'تأكيد كلمة المرور'
                                  : 'Confirm Password',
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _confirmPasswordController,
                              obscureText: _obscureConfirmPassword,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) => _submit(),
                              decoration: InputDecoration(
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscureConfirmPassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: AppColors.textSecondary,
                                    size: 20,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _obscureConfirmPassword =
                                          !_obscureConfirmPassword;
                                    });
                                  },
                                ),
                              ),
                            ),
                          ],

                          const SizedBox(height: 14),

                          // خيار تذكرني
                          InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () {
                              setState(() {
                                _rememberMe = !_rememberMe;
                              });
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: Checkbox(
                                      value: _rememberMe,
                                      shape: const CircleBorder(),
                                      activeColor: AppColors.primary,
                                      side: const BorderSide(
                                        color: AppColors.border,
                                        width: 1.5,
                                      ),
                                      onChanged: (value) {
                                        setState(() {
                                          _rememberMe = value ?? false;
                                        });
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    isArabic ? 'تذكرني' : 'Remember me',
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          if (_errorMessage != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.errorContainer,
                                borderRadius: BorderRadius.circular(12),
                                border:
                                    Border.all(color: AppColors.errorBorder),
                              ),
                              child: Text(
                                _errorMessage!,
                                style: const TextStyle(
                                  color: AppColors.onErrorContainer,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],

                          const SizedBox(height: 20),

                          // زر الدخول / إنشاء الحساب الرئيسي
                          SizedBox(
                            height: 52,
                            child: FilledButton(
                              onPressed: _isSubmitting ? null : _submit,
                              child: _isSubmitting
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.onPrimary,
                                      ),
                                    )
                                  : Text(
                                      _isRegisterMode
                                          ? (isArabic
                                              ? 'إنشاء الحساب'
                                              : 'Create Account')
                                          : (isArabic ? 'دخول' : 'Sign In'),
                                    ),
                            ),
                          ),

                          if (!_isRegisterMode) ...[
                            const SizedBox(height: 14),
                            Center(
                              child: TextButton(
                                onPressed:
                                    _isSubmitting ? null : _continueAsGuest,
                                child: Text(
                                  isArabic
                                      ? 'المتابعة كضيف'
                                      : 'Continue as Guest',
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ],

                          const Spacer(),
                          const SizedBox(height: 16),

                          // الرابط السفلي للتبديل بين تسجيل الدخول وإنشاء حساب
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  _isRegisterMode
                                      ? (isArabic
                                          ? 'لديك حساب بالفعل؟ '
                                          : 'Already have an account? ')
                                      : (isArabic
                                          ? 'ليس لديك حساب؟ '
                                          : "Don't have an account? "),
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: _isSubmitting ? null : _toggleMode,
                                  child: Text(
                                    _isRegisterMode
                                        ? (isArabic
                                            ? 'تسجيل الدخول'
                                            : 'Sign In')
                                        : (isArabic
                                            ? 'أنشئ حساباً'
                                            : 'Create one'),
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w600,
                                      decoration: TextDecoration.underline,
                                      decorationColor: AppColors.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;

  const _FieldLabel({required this.text});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}
