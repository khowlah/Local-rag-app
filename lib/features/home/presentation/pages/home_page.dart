import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/services/app_settings_service.dart';
import '../../../../core/services/rag_backend_controller.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/locale_utils.dart';
import '../../../auth/data/models/local_user.dart';
import '../../../chat/presentation/pages/chat_page.dart';

/// الصفحة الرئيسية لتطبيق «سديد» بهويتها الهادئة وتجربتها العامة لكل المستخدمين.
class HomePage extends StatefulWidget {
  final UserSession session;
  final VoidCallback onLogout;
  final VoidCallback onToggleLanguage;
  final Locale currentLocale;
  final RagBackendController backendController;
  final VoidCallback onOpenLibrary;

  const HomePage({
    super.key,
    required this.session,
    required this.onLogout,
    required this.onToggleLanguage,
    required this.currentLocale,
    required this.backendController,
    required this.onOpenLibrary,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  bool get isArabic => LocaleUtils.isArabic(widget.currentLocale);

  @override
  void initState() {
    super.initState();
    widget.backendController.addListener(_onBackendChanged);
  }

  @override
  void dispose() {
    widget.backendController.removeListener(_onBackendChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onBackendChanged() {
    if (mounted) setState(() {});
  }

  String _greetingText() {
    final hour = DateTime.now().hour;
    if (isArabic) {
      return hour < 12 ? 'صباح الخير،' : 'مساء الخير،';
    }
    return hour < 12 ? 'Good morning,' : 'Good evening,';
  }

  String _displayUserName() {
    if (widget.session.isGuest) {
      return isArabic ? 'ضيف' : 'Guest';
    }
    if (widget.session.displayName.trim().isNotEmpty) {
      return widget.session.displayName.trim();
    }
    return widget.session.identifier;
  }

  void _openAskDocument() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatPage(
          session: widget.session,
          onLogout: widget.onLogout,
          onToggleLanguage: widget.onToggleLanguage,
          currentLocale: widget.currentLocale,
          backendController: widget.backendController,
        ),
      ),
    );
  }

  Future<void> _openFileChat(UploadedFileRecord file) async {
    await widget.backendController.activateFile(file, isArabic: isArabic);
    if (!mounted) return;
    _openAskDocument();
  }

  Future<void> _handleUploadFile() async {
    final controller = widget.backendController;
    if (!controller.backendReady) {
      final picked = await controller.pickPdf(isArabic: isArabic);
      if (!mounted) return;
      if (picked) {
        _openAskDocument();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isArabic
                  ? 'الخادم المحلي قيد التجهيز، يمكنك متابعة حالة الاتصال من الإعدادات أو صفحة السؤال.'
                  : 'Local server is starting up. You can check connection in Settings or Ask Document.',
            ),
          ),
        );
      }
      return;
    }

    final message = await controller.pickAndUploadPdf(isArabic: isArabic);
    if (!mounted) return;
    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } else if (controller.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(controller.errorMessage!)),
      );
    }
  }

  void _showSoonMessage(String toolTitle) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isArabic
              ? 'أداة «$toolTitle» ستتوفر قريباً في التحديث القادم.'
              : '"$toolTitle" will be available soon in an upcoming update.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final files = widget.backendController.recentFiles;
    final query = _searchQuery.trim().toLowerCase();
    final isSearching = query.isNotEmpty;
    final filteredFiles = !isSearching
        ? files
        : files
            .where((f) => f.name.toLowerCase().contains(query))
            .toList();

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. بطاقة الترحيب العلوية + شريط البحث (بدون عداد الأيام)
                _HeroWelcomeCard(
                  greeting: _greetingText(),
                  userName: _displayUserName(),
                  searchController: _searchController,
                  searchHint:
                      isArabic ? 'ابحث في ملفاتك...' : 'Search your files...',
                  isDark: isDark,
                  onSearchChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                  onSearchSubmitted: (_) {
                    if (filteredFiles.isNotEmpty) {
                      _openFileChat(filteredFiles.first);
                    }
                  },
                ),
                const SizedBox(height: 24),

                // 2. قسم متابعة القراءة / نتائج البحث
                Row(
                  children: [
                    Text(
                      isSearching
                          ? (isArabic
                              ? 'نتائج البحث (${filteredFiles.length})'
                              : 'Search Results (${filteredFiles.length})')
                          : (isArabic ? 'متابعة القراءة' : 'Continue Reading'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 18,
                      ),
                    ),
                    const Spacer(),
                    if (isSearching)
                      TextButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _searchQuery = '';
                          });
                        },
                        child: Text(
                          isArabic ? 'مسح' : 'Clear',
                          style: TextStyle(color: colorScheme.primary),
                        ),
                      )
                    else if (files.isNotEmpty)
                      TextButton(
                        onPressed: widget.onOpenLibrary,
                        child: Text(
                          isArabic ? 'عرض الكل' : 'View All',
                          style: TextStyle(color: colorScheme.primary),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),

                if (files.isEmpty && !isSearching)
                  _EmptyFilesCard(
                    isArabic: isArabic,
                    isUploading: widget.backendController.isUploading,
                    onUploadTap: _handleUploadFile,
                  )
                else if (files.isEmpty && isSearching)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Text(
                            isArabic
                                ? 'لا توجد ملفات محفوظة للبحث فيها.'
                                : 'No saved files to search yet.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: widget.backendController.isUploading
                                ? null
                                : _handleUploadFile,
                            icon: const Icon(
                              Icons.file_upload_outlined,
                              size: 18,
                            ),
                            label: Text(
                              isArabic ? 'رفع ملف' : 'Upload File',
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (filteredFiles.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Text(
                            isArabic
                                ? 'لا توجد ملفات مطابقة لـ "$_searchQuery".'
                                : 'No files match "$_searchQuery".',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 10),
                          TextButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _searchQuery = '';
                              });
                            },
                            child: Text(
                              isArabic ? 'مسح البحث' : 'Clear Search',
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Column(
                    children: (isSearching
                            ? filteredFiles
                            : filteredFiles.take(3))
                        .map((file) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _RecentFileCard(
                          file: file,
                          onTap: () => _openFileChat(file),
                        ),
                      );
                    }).toList(),
                  ),

                const SizedBox(height: 22),

                // 3. قسم الأدوات الذكية (عام للجميع وليس للطلاب فقط)
                Text(
                  isArabic ? 'الأدوات الذكية' : 'Smart Tools',
                  style: theme.textTheme.titleMedium?.copyWith(fontSize: 18),
                ),
                const SizedBox(height: 12),

                // البطاقة الرئيسية: اسأل مستندك
                _FeaturedToolCard(
                  title: isArabic ? 'اسأل مستندك' : 'Ask Your Document',
                  subtitle: isArabic
                      ? 'محادثة ذكية مع ملفاتك'
                      : 'Smart Q&A with your files',
                  onTap: _openAskDocument,
                ),
                const SizedBox(height: 12),

                // شبكة الأدوات القادمة مطابقة للنموذج (صفّان × عمودان)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _UpcomingToolCard(
                          icon: Icons.auto_awesome_outlined,
                          iconBg: isDark
                              ? const Color(0xFF3E2D20)
                              : const Color(0xFFFBEAD9),
                          iconColor: isDark
                              ? const Color(0xFFF3B786)
                              : const Color(0xFFB56B34),
                          title: isArabic ? 'المُلخّص الذكي' : 'Smart Summary',
                          subtitle: isArabic
                              ? 'خلاصة أي ملف بنقاط'
                              : 'Key points from any file',
                          soonLabel: isArabic ? 'قريباً' : 'Soon',
                          onTap: () => _showSoonMessage(
                            isArabic ? 'المُلخّص الذكي' : 'Smart Summary',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _UpcomingToolCard(
                          icon: Icons.layers_outlined,
                          iconBg: isDark
                              ? const Color(0xFF1F2F3F)
                              : const Color(0xFFE5EFF8),
                          iconColor: isDark
                              ? const Color(0xFF8AB8E6)
                              : const Color(0xFF456D96),
                          title: isArabic ? 'بطاقات الاستذكار' : 'Flashcards',
                          subtitle: isArabic
                              ? 'راجع بالتكرار المتباعد'
                              : 'Review with spaced repetition',
                          soonLabel: isArabic ? 'قريباً' : 'Soon',
                          onTap: () => _showSoonMessage(
                            isArabic ? 'بطاقات الاستذكار' : 'Flashcards',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _UpcomingToolCard(
                          icon: Icons.checklist_rounded,
                          iconBg: isDark
                              ? const Color(0xFF1F2F3F)
                              : const Color(0xFFE5EFF8),
                          iconColor: isDark
                              ? const Color(0xFF8AB8E6)
                              : const Color(0xFF456D96),
                          title: isArabic ? 'مولّد الاختبارات' : 'Quiz Generator',
                          subtitle: isArabic
                              ? 'اختبر فهمك بسرعة'
                              : 'Test your understanding fast',
                          soonLabel: isArabic ? 'قريباً' : 'Soon',
                          onTap: () => _showSoonMessage(
                            isArabic ? 'مولّد الاختبارات' : 'Quiz Generator',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _UpcomingToolCard(
                          icon: Icons.edit_note_rounded,
                          iconBg: isDark
                              ? const Color(0xFF3E2D20)
                              : const Color(0xFFFBEAD9),
                          iconColor: isDark
                              ? const Color(0xFFF3B786)
                              : const Color(0xFFB56B34),
                          title: isArabic ? 'دفتر الملاحظات' : 'Notebook',
                          subtitle: isArabic
                              ? 'دوّن أفكارك الدراسية'
                              : 'Jot down your notes',
                          soonLabel: isArabic ? 'قريباً' : 'Soon',
                          onTap: () => _showSoonMessage(
                            isArabic ? 'دفتر الملاحظات' : 'Notebook',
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
    );
  }
}

class _HeroWelcomeCard extends StatelessWidget {
  final String greeting;
  final String userName;
  final TextEditingController searchController;
  final String searchHint;
  final bool isDark;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onSearchSubmitted;

  const _HeroWelcomeCard({
    required this.greeting,
    required this.userName,
    required this.searchController,
    required this.searchHint,
    required this.isDark,
    required this.onSearchChanged,
    required this.onSearchSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: isDark
              ? const [Color(0xFF1A3A34), Color(0xFF28554C)]
              : const [AppColors.primary, Color(0xFF3C6E63)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      greeting,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            userName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 25,
                              fontWeight: FontWeight.w700,
                              height: 1.25,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.eco_rounded,
                          color: Color(0xFFA7DFC0),
                          size: 24,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Image.asset(
                  'assets/branding/sadeed_logo.png',
                  width: 50,
                  height: 50,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: searchController,
            textInputAction: TextInputAction.search,
            onChanged: onSearchChanged,
            onSubmitted: onSearchSubmitted,
            style: TextStyle(
              color: colorScheme.onSurface,
              fontSize: 14,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: isDark ? colorScheme.surface : Colors.white,
              hintText: searchHint,
              hintStyle: TextStyle(
                color: colorScheme.onSurfaceVariant,
                fontSize: 14,
              ),
              prefixIcon: Icon(
                Icons.search_rounded,
                color: colorScheme.onSurfaceVariant,
                size: 20,
              ),
              suffixIcon: searchController.text.isNotEmpty
                  ? IconButton(
                      icon: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      onPressed: () {
                        searchController.clear();
                        onSearchChanged('');
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: BorderSide(
                  color: colorScheme.primaryContainer,
                  width: 1.5,
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyFilesCard extends StatelessWidget {
  final bool isArabic;
  final bool isUploading;
  final VoidCallback onUploadTap;

  const _EmptyFilesCard({
    required this.isArabic,
    required this.isUploading,
    required this.onUploadTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return CustomPaint(
      painter: _DashedRoundedRectPainter(
        color: colorScheme.outlineVariant,
        radius: 22,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        decoration: BoxDecoration(
          color: colorScheme.surface.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                Icons.description_outlined,
                size: 28,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              isArabic ? 'لا توجد ملفات بعد' : 'No files yet',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              isArabic
                  ? 'ارفع أول ملف PDF وابدأ بطرح أسئلتك عليه.'
                  : 'Upload your first PDF and start asking questions about it.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: isUploading ? null : onUploadTap,
              icon: isUploading
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colorScheme.onPrimary,
                      ),
                    )
                  : const Icon(Icons.file_upload_outlined, size: 19),
              label: Text(
                isUploading
                    ? (isArabic ? 'جارٍ الرفع...' : 'Uploading...')
                    : (isArabic ? 'رفع ملف' : 'Upload File'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentFileCard extends StatelessWidget {
  final UploadedFileRecord file;
  final VoidCallback onTap;

  const _RecentFileCard({
    required this.file,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final pct = (file.progress * 100).round();

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.description_outlined,
                  color: colorScheme.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      file.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: file.progress,
                              minHeight: 5,
                              backgroundColor: colorScheme.primaryContainer,
                              color: colorScheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '$pct%',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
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
      ),
    );
  }
}

class _FeaturedToolCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _FeaturedToolCard({
    required this.title,
    required this.subtitle,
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
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: colorScheme.primary,
                  size: 21,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(fontSize: 16),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: theme.textTheme.bodyMedium?.copyWith(fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UpcomingToolCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String soonLabel;
  final VoidCallback onTap;

  const _UpcomingToolCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.soonLabel,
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
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: iconBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: iconColor, size: 20),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      soonLabel,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(fontSize: 15),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedRoundedRectPainter extends CustomPainter {
  final Color color;
  final double radius;

  _DashedRoundedRectPainter({
    required this.color,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.3
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    const dashWidth = 6.0;
    const dashSpace = 5.0;

    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = math.min(distance + dashWidth, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedRectPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}
