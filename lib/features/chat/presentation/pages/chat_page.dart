import 'package:flutter/material.dart';

import '../../../../core/services/app_settings_service.dart';
import '../../../../core/services/rag_backend_controller.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/locale_utils.dart';
import '../../../auth/data/models/local_user.dart';

/// واجهة المحادثة مع المستندات (اسأل مستندك) مطابقة للتصميم المرجعي مع دعم كامل للرفع والاستعلام.
class ChatPage extends StatefulWidget {
  final UserSession? session;
  final VoidCallback? onLogout;
  final VoidCallback onToggleLanguage;
  final Locale currentLocale;
  final RagBackendController? backendController;

  const ChatPage({
    super.key,
    this.session,
    this.onLogout,
    required this.onToggleLanguage,
    required this.currentLocale,
    this.backendController,
  });

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController _questionController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late final RagBackendController _controller;
  late final bool _ownsController;

  bool get isArabic => LocaleUtils.isArabic(widget.currentLocale);

  @override
  void initState() {
    super.initState();
    if (widget.backendController != null) {
      _controller = widget.backendController!;
      _ownsController = false;
    } else {
      _controller = RagBackendController();
      _ownsController = true;
      _controller.initAndStart(isArabic: isArabic);
    }
    _controller.addListener(_onControllerChanged);
    _questionController.addListener(_onInputChanged);
  }

  void _onControllerChanged() {
    if (!mounted) return;
    setState(() {});
    _scrollToBottom();
  }

  void _onInputChanged() {
    if (mounted) setState(() {});
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _questionController.removeListener(_onInputChanged);
    if (_ownsController) {
      _controller.dispose();
    }
    _questionController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _handleUploadPdf() async {
    final message = await _controller.uploadPdf(isArabic: isArabic);
    if (message != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  Future<void> _handlePickAndUpload() async {
    final picked = await _controller.pickPdf(isArabic: isArabic);
    if (!picked || !mounted) return;
    if (_controller.backendReady) {
      await _handleUploadPdf();
    }
  }

  Future<void> _sendQuestion([String? presetQuestion]) async {
    final text = (presetQuestion ?? _questionController.text).trim();
    if (text.isEmpty) return;

    if (!_controller.pdfUploaded || !_controller.backendReady) {
      if (presetQuestion != null) {
        _questionController.text = presetQuestion;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            !_controller.backendReady
                ? (isArabic
                    ? 'خادم الذكاء الاصطناعي غير جاهز بعد.'
                    : 'RAG server is not ready yet.')
                : (isArabic
                    ? 'يرجى اختيار ورفع ملف PDF أولاً.'
                    : 'Please pick and upload a PDF first.'),
          ),
        ),
      );
      return;
    }

    _questionController.clear();
    await _controller.askQuestion(text, isArabic: isArabic);
  }

  void _showServerSettingsDialog() {
    final controller = TextEditingController(text: _controller.baseUrl);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(isArabic ? 'إعدادات الخادم' : 'Server Settings'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isArabic
                    ? 'أدخل عنوان الـ API (يفيد عند تشغيل التطبيق على الهاتف وربطه بالكمبيوتر عبر الـ Wi-Fi أو السحابة):'
                    : 'Enter the API URL (useful when running on a mobile device or cloud):',
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  labelText: 'API Base URL',
                  hintText: 'http://192.168.1.50:8000',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(isArabic ? 'إلغاء' : 'Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(context);
                _controller.connectToUrl(
                  controller.text,
                  isArabic: isArabic,
                );
              },
              child: Text(isArabic ? 'حفظ وإعادة الاتصال' : 'Save & Reconnect'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;

    final headerTitle = _controller.selectedFileName ??
        (isArabic ? 'اسأل مستندك' : 'Ask Your Document');
    final canSend = _controller.pdfUploaded &&
        !_controller.isLoading &&
        _controller.backendReady &&
        _questionController.text.trim().isNotEmpty;

    final suggestions = isArabic
        ? const [
            'لخّص القسم الأول',
            'ما أهم التعريفات؟',
            'اشرح الفكرة الرئيسية',
          ]
        : const [
            'Summarize the first section',
            'What are the key terms?',
            'Explain the main idea',
          ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              headerTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textDirection: TextDirection.ltr,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface,
              ),
            ),
            Text(
              isArabic
                  ? 'إجابات من ملفاتك فقط'
                  : 'Answers from your files only',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w400,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: isArabic ? 'اختيار أو تغيير ملف PDF' : 'Select PDF',
            icon: const Icon(Icons.upload_file_outlined, size: 21),
            onPressed: _controller.isUploading ? null : _handlePickAndUpload,
          ),
          IconButton(
            tooltip: isArabic ? 'إعدادات الخادم' : 'Server Settings',
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.dns_outlined, size: 21),
                Positioned(
                  top: -2,
                  right: -2,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _controller.backendReady
                          ? AppColors.success
                          : AppColors.warning,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
            onPressed: _showServerSettingsDialog,
          ),
          const SizedBox(width: 4),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: borderColor),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // شريط تنبيه خفيف عند انتظار الخادم أو وجود خطأ أو أثناء الرفع
            if (!_controller.backendReady ||
                _controller.isUploading ||
                _controller.errorMessage != null)
              _StatusBanner(
                backendReady: _controller.backendReady,
                isUploading: _controller.isUploading,
                errorMessage: _controller.errorMessage,
                isArabic: isArabic,
                onRetry: () => _controller.waitForBackend(isArabic: isArabic),
              ),

            // منطقة المحادثة أو شاشة الترحيب بالمستند
            Expanded(
              child: _controller.messages.isEmpty
                  ? _EmptyChatView(
                      isArabic: isArabic,
                      suggestions: suggestions,
                      pdfUploaded: _controller.pdfUploaded,
                      selectedFileName: _controller.selectedFileName,
                      backendReady: _controller.backendReady,
                      isUploading: _controller.isUploading,
                      onSuggestionTap: (prompt) => _sendQuestion(prompt),
                      onPickPdf: () => _controller.pickPdf(isArabic: isArabic),
                      onUploadPdf: _handleUploadPdf,
                    )
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                      itemCount: _controller.messages.length +
                          (_controller.isLoading ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == _controller.messages.length) {
                          return _ThinkingBubble(isArabic: isArabic);
                        }
                        return _ChatBubble(
                          message: _controller.messages[index],
                          isArabic: isArabic,
                        );
                      },
                    ),
            ),

            // شريط كتابة السؤال في الأسفل مطابق للنموذج
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                border: Border(top: BorderSide(color: borderColor)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _questionController,
                      enabled: _controller.pdfUploaded &&
                          !_controller.isLoading &&
                          _controller.backendReady,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendQuestion(),
                      decoration: InputDecoration(
                        hintText: !_controller.backendReady
                            ? (isArabic
                                ? 'في انتظار جاهزية الخادم...'
                                : 'Waiting for server...')
                            : _controller.pdfUploaded
                                ? (isArabic
                                    ? 'اكتب سؤالك...'
                                    : 'Type your question...')
                                : (isArabic
                                    ? 'ارفع ملف PDF لتتمكن من السؤال...'
                                    : 'Upload a PDF to start asking...'),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 13,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Material(
                    color: canSend
                        ? colorScheme.primary
                        : colorScheme.primary.withValues(alpha: 0.35),
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: canSend ? () => _sendQuestion() : null,
                      child: SizedBox(
                        width: 46,
                        height: 46,
                        child: _controller.isLoading
                            ? Padding(
                                padding: const EdgeInsets.all(13),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: colorScheme.onPrimary,
                                ),
                              )
                            : Icon(
                                Icons.send_rounded,
                                size: 20,
                                color: colorScheme.onPrimary,
                              ),
                      ),
                    ),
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

class _StatusBanner extends StatelessWidget {
  final bool backendReady;
  final bool isUploading;
  final String? errorMessage;
  final bool isArabic;
  final VoidCallback onRetry;

  const _StatusBanner({
    required this.backendReady,
    required this.isUploading,
    required this.errorMessage,
    required this.isArabic,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasError = errorMessage != null && errorMessage!.isNotEmpty;

    final bgColor = hasError
        ? colorScheme.errorContainer
        : colorScheme.primaryContainer.withValues(alpha: 0.55);
    final fgColor =
        hasError ? colorScheme.onErrorContainer : colorScheme.onSurface;

    final text = isUploading
        ? (isArabic ? 'جارٍ رفع وتحليل المستند...' : 'Uploading & analyzing PDF...')
        : hasError
            ? errorMessage!
            : (isArabic
                ? 'في انتظار جاهزية خادم الذكاء الاصطناعي...'
                : 'Starting RAG server...');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      color: bgColor,
      child: Row(
        children: [
          Icon(
            hasError
                ? Icons.error_outline
                : (isUploading
                    ? Icons.cloud_upload_outlined
                    : Icons.hourglass_top_rounded),
            size: 18,
            color: hasError ? colorScheme.error : colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.5, color: fgColor),
            ),
          ),
          if (!backendReady && !isUploading)
            TextButton(
              onPressed: onRetry,
              child: Text(isArabic ? 'إعادة' : 'Retry'),
            ),
        ],
      ),
    );
  }
}

class _EmptyChatView extends StatelessWidget {
  final bool isArabic;
  final List<String> suggestions;
  final bool pdfUploaded;
  final String? selectedFileName;
  final bool backendReady;
  final bool isUploading;
  final ValueChanged<String> onSuggestionTap;
  final VoidCallback onPickPdf;
  final VoidCallback onUploadPdf;

  const _EmptyChatView({
    required this.isArabic,
    required this.suggestions,
    required this.pdfUploaded,
    required this.selectedFileName,
    required this.backendReady,
    required this.isUploading,
    required this.onSuggestionTap,
    required this.onPickPdf,
    required this.onUploadPdf,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.smart_toy_outlined,
                size: 30,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              isArabic ? 'ماذا تريد أن تعرف؟' : 'What would you like to know?',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(fontSize: 18),
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 10,
              children: suggestions.map((label) {
                return OutlinedButton(
                  onPressed: () => onSuggestionTap(label),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: colorScheme.surface,
                    foregroundColor: colorScheme.onSurface,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 11,
                    ),
                  ),
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                );
              }).toList(),
            ),
            if (!pdfUploaded) ...[
              const SizedBox(height: 24),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        OutlinedButton.icon(
                          onPressed: isUploading ? null : onPickPdf,
                          icon: const Icon(Icons.picture_as_pdf_outlined),
                          label: Text(
                            selectedFileName ??
                                (isArabic ? 'اختر ملف PDF' : 'Choose PDF'),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(height: 10),
                        FilledButton.icon(
                          onPressed: selectedFileName == null ||
                                  isUploading ||
                                  !backendReady
                              ? null
                              : onUploadPdf,
                          icon: const Icon(Icons.cloud_upload_outlined),
                          label: Text(
                            isUploading
                                ? (isArabic ? 'جارٍ التحليل...' : 'Uploading...')
                                : (isArabic
                                    ? 'رفع وتحليل المستند'
                                    : 'Upload PDF'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  final ChatMessageItem message;
  final bool isArabic;

  const _ChatBubble({
    required this.message,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    if (message.isUser) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: colorScheme.primary,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            message.text,
            style: TextStyle(
              color: colorScheme.onPrimary,
              fontSize: 14.5,
              height: 1.5,
            ),
          ),
        ),
      );
    }

    final similarity = message.similarity ?? 0.0;
    final validated = message.validated ?? false;

    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        constraints: const BoxConstraints(maxWidth: 460),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SelectableText(
                  message.text,
                  style: theme.textTheme.bodyLarge?.copyWith(fontSize: 15),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: validated
                            ? (isDark
                                ? AppColors.darkPrimaryContainer
                                : AppColors.successContainer)
                            : (isDark
                                ? const Color(0xFF3E3018)
                                : AppColors.warningContainer),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        validated
                            ? (isArabic ? 'تم التحقق دلالياً' : 'Validated')
                            : (isArabic ? 'قيد التحقق' : 'Unverified'),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: validated
                              ? (isDark
                                  ? AppColors.darkOnPrimaryContainer
                                  : AppColors.onSuccessContainer)
                              : (isDark
                                  ? const Color(0xFFFDE68A)
                                  : AppColors.onWarningContainer),
                        ),
                      ),
                    ),
                    Chip(
                      visualDensity: VisualDensity.compact,
                      avatar: Icon(
                        Icons.analytics_outlined,
                        size: 15,
                        color: colorScheme.primary,
                      ),
                      label: Text(
                        isArabic
                            ? 'التطابق: ${(similarity * 100).toStringAsFixed(1)}%'
                            : 'Similarity: ${(similarity * 100).toStringAsFixed(1)}%',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ThinkingBubble extends StatelessWidget {
  final bool isArabic;

  const _ThinkingBubble({required this.isArabic});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                isArabic
                    ? 'جارٍ البحث في المستند...'
                    : 'Searching the document...',
                style: TextStyle(
                  fontSize: 13.5,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
