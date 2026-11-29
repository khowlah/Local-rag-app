import 'package:flutter/material.dart';

import '../../../../core/services/app_settings_service.dart';
import '../../../../core/services/rag_backend_controller.dart';
import '../../../../core/utils/locale_utils.dart';
import '../../../auth/data/models/local_user.dart';
import '../../../chat/presentation/pages/chat_page.dart';

/// واجهة «مكتبي» لعرض جميع المستندات المرفوعة مع إمكانية فتح المحادثة أو الحذف مع تأكيد.
class LibraryPage extends StatefulWidget {
  final UserSession session;
  final VoidCallback onLogout;
  final VoidCallback onToggleLanguage;
  final Locale currentLocale;
  final RagBackendController backendController;

  const LibraryPage({
    super.key,
    required this.session,
    required this.onLogout,
    required this.onToggleLanguage,
    required this.currentLocale,
    required this.backendController,
  });

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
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

  Future<void> _handleUploadFile() async {
    final controller = widget.backendController;
    if (!controller.backendReady) {
      final picked = await controller.pickPdf(isArabic: isArabic);
      if (!mounted) return;
      if (picked) {
        _openAskPage();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isArabic
                  ? 'الخادم المحلي غير متصل حالياً. يمكنك الاتصال من الإعدادات أولاً.'
                  : 'Local server is disconnected. Please connect in Settings first.',
            ),
          ),
        );
      }
      return;
    }

    final msg = await controller.pickAndUploadPdf(isArabic: isArabic);
    if (!mounted) return;
    if (msg != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } else if (controller.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(controller.errorMessage!)),
      );
    }
  }

  void _openAskPage() {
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
    _openAskPage();
  }

  Future<void> _confirmAndDelete(UploadedFileRecord file) async {
    final colorScheme = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(isArabic ? 'تأكيد الحذف' : 'Confirm Deletion'),
          content: Text(
            isArabic
                ? 'هل أنت متأكد من حذف الملف «${file.name}» ومحادثته المحفوظة من مكتبتك؟'
                : 'Are you sure you want to delete "${file.name}" and its saved chat from your library?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(isArabic ? 'إلغاء' : 'Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.error,
                foregroundColor: colorScheme.onError,
              ),
              child: Text(isArabic ? 'حذف' : 'Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    await widget.backendController.deleteFile(file.name);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isArabic
              ? 'تم حذف «${file.name}» من مكتبتك.'
              : 'Deleted "${file.name}" from your library.',
        ),
      ),
    );
  }

  String _formatSize(int bytes) {
    if (bytes <= 0) return isArabic ? '0 ك.ب' : '0 KB';
    if (bytes < 1024) return isArabic ? '1 ك.ب' : '1 KB';
    if (bytes < 1024 * 1024) {
      final kb = (bytes / 1024).round();
      return isArabic ? '$kb ك.ب' : '$kb KB';
    }
    final mb = (bytes / (1024 * 1024)).toStringAsFixed(1);
    return isArabic ? '$mb م.ب' : '$mb MB';
  }

  String _formatDate(DateTime date) {
    final y = date.year;
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y/$m/$d';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final files = widget.backendController.recentFiles;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // رأس الصفحة مطابق للصورة: العنوان + عدد الملفات + زر الرفع الدائري
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isArabic ? 'مكتبي' : 'My Library',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontSize: 26,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isArabic
                                ? '${files.length} ملف محفوظ على جهازك'
                                : '${files.length} files saved on your device',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Material(
                      color: colorScheme.primary,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: widget.backendController.isUploading
                            ? null
                            : _handleUploadFile,
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: widget.backendController.isUploading
                              ? Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: colorScheme.onPrimary,
                                  ),
                                )
                              : Icon(
                                  Icons.file_upload_outlined,
                                  color: colorScheme.onPrimary,
                                  size: 22,
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // قائمة المستندات أو حالة الفراغ
                Expanded(
                  child: files.isEmpty
                      ? Center(
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(28),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 64,
                                    height: 64,
                                    decoration: BoxDecoration(
                                      color: colorScheme.primaryContainer,
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    child: Icon(
                                      Icons.library_books_outlined,
                                      size: 30,
                                      color: colorScheme.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    isArabic
                                        ? 'لا توجد مستندات بعد'
                                        : 'No documents yet',
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    isArabic
                                        ? 'اضغط على زر الرفع لإضافة أول ملف PDF إلى مكتبتك.'
                                        : 'Tap the upload button to add your first PDF to your library.',
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                  const SizedBox(height: 18),
                                  FilledButton.icon(
                                    onPressed:
                                        widget.backendController.isUploading
                                            ? null
                                            : _handleUploadFile,
                                    icon: const Icon(
                                      Icons.file_upload_outlined,
                                      size: 19,
                                    ),
                                    label: Text(
                                      isArabic ? 'رفع ملف' : 'Upload File',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      : ListView.separated(
                          itemCount: files.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final file = files[index];
                            return _LibraryDocumentCard(
                              file: file,
                              sizeLabel: _formatSize(file.sizeBytes),
                              dateLabel: _formatDate(file.uploadedAt),
                              isArabic: isArabic,
                              onChatTap: () => _openFileChat(file),
                              onDeleteTap: () => _confirmAndDelete(file),
                            );
                          },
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

class _LibraryDocumentCard extends StatelessWidget {
  final UploadedFileRecord file;
  final String sizeLabel;
  final String dateLabel;
  final bool isArabic;
  final VoidCallback onChatTap;
  final VoidCallback onDeleteTap;

  const _LibraryDocumentCard({
    required this.file,
    required this.sizeLabel,
    required this.dateLabel,
    required this.isArabic,
    required this.onChatTap,
    required this.onDeleteTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onChatTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              // أيقونة المستند
              Container(
                width: 48,
                height: 48,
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
              const SizedBox(width: 12),

              // اسم الملف والحجم والتاريخ
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      file.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textDirection: TextDirection.ltr,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$sizeLabel · $dateLabel',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              // زر المحادثة
              IconButton(
                tooltip: isArabic ? 'محادثة المستند' : 'Chat with Document',
                icon: Icon(
                  Icons.chat_bubble_outline_rounded,
                  size: 20,
                  color: colorScheme.onSurfaceVariant,
                ),
                onPressed: onChatTap,
              ),

              // زر الحذف
              IconButton(
                tooltip: isArabic ? 'حذف المستند' : 'Delete Document',
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 20,
                  color: colorScheme.onSurfaceVariant,
                ),
                onPressed: onDeleteTap,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
