import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../core/utils/arabic_text_normalizer.dart';
import '../../ai/rag/document_processing_service.dart';
import '../../data/repositories/document_repository.dart';
import '../../domain/entities/document_entity.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final DocumentRepository _docRepo = DocumentRepository();
  final DocumentProcessingService _processingService = DocumentProcessingService();

  List<DocumentEntity> _documents = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String? _processingStatusText;
  double _processingProgress = 0.0;
  bool _isImporting = false;

  @override
  void initState() {
    super.initState();
    _loadDocuments();
  }

  Future<void> _loadDocuments() async {
    setState(() => _isLoading = true);
    final docs = await _docRepo.getAllDocuments();
    if (mounted) {
      setState(() {
        _documents = docs;
        _isLoading = false;
      });
    }
  }

  Future<void> _pickAndImportPdf() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (result == null || result.files.isEmpty || result.files.single.path == null) {
        return;
      }

      final file = File(result.files.single.path!);

      setState(() {
        _isImporting = true;
        _processingStatusText = 'جارٍ نسخ وحفظ الملف محلياً...';
        _processingProgress = 0.1;
      });

      final importedDoc = await _processingService.importDocument(file);
      await _loadDocuments();

      await _processingService.processDocument(
        importedDoc.id,
        onProgress: (progress, status) {
          if (mounted) {
            setState(() {
              _processingProgress = progress;
              _processingStatusText = status;
            });
          }
        },
      );

      await _loadDocuments();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم استيراد ومعالجة الملف بنجاح!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('حدث خطأ أثناء الاستيراد: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isImporting = false;
          _processingStatusText = null;
        });
      }
    }
  }

  Future<void> _reprocessDocument(DocumentEntity doc) async {
    setState(() {
      _isImporting = true;
      _processingStatusText = 'جارٍ إعادة معالجة ${doc.title}...';
      _processingProgress = 0.2;
    });

    await _processingService.reprocessDocument(
      doc.id,
      onProgress: (prog, stat) {
        if (mounted) {
          setState(() {
            _processingProgress = prog;
            _processingStatusText = stat;
          });
        }
      },
    );

    await _loadDocuments();
    if (mounted) {
      setState(() => _isImporting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تمت إعادة المعالجة بنجاح!')),
      );
    }
  }

  Future<void> _deleteDocument(DocumentEntity doc) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: Text('هل أنت متأكد من رغبتك في حذف ملف "${doc.title}" وكافة المقاطع المرتبطة به؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف نهائي'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _processingService.deleteDocument(doc.id);
      await _loadDocuments();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حذف المستند بنجاح.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _documents.where((d) {
      return d.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          d.originalFileName.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('مكتبتي الدراسية'),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            icon: const Icon(Icons.refresh),
            onPressed: _loadDocuments,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isImporting ? null : _pickAndImportPdf,
        icon: const Icon(Icons.add),
        label: const Text('إضافة ملف PDF'),
      ),
      body: Column(
        children: [
          // Import Progress Banner
          if (_isImporting)
            Container(
              padding: const EdgeInsets.all(12),
              color: Colors.deepPurple.shade50,
              child: Column(
                children: [
                  Row(
                    children: [
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _processingStatusText ?? 'جارٍ المعالجة...',
                          style: TextStyle(fontSize: 13, color: Colors.deepPurple.shade900),
                        ),
                      ),
                      Text('${(_processingProgress * 100).toInt()}%'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(value: _processingProgress),
                ],
              ),
            ),

          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'البحث في مستنداتي...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                isDense: true,
              ),
              onChanged: (val) => setState(() => _searchQuery = val),
            ),
          ),

          // Documents List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                    ? _buildEmptyState()
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (ctx, idx) => _buildDocumentCard(filtered[idx]),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentCard(DocumentEntity doc) {
    final sizeKb = (doc.fileSize / 1024).toStringAsFixed(1);

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: _getStatusColor(doc.processingStatus).withValues(alpha: 0.15),
                  child: Icon(Icons.picture_as_pdf, color: _getStatusColor(doc.processingStatus)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ArabicTextNormalizer.fix(doc.title),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${doc.pageCount} صفحة • $sizeKb KB • لغة: ${doc.language == "ar" ? "عربي" : "إنجليزي"}',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                _buildStatusChip(doc.processingStatus),
              ],
            ),
            if (doc.processingError != null && doc.processingError!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, size: 16, color: Colors.red.shade800),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        doc.processingError!,
                        style: TextStyle(fontSize: 11, color: Colors.red.shade900),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const Divider(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () => _reprocessDocument(doc),
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('إعادة المعالجة'),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'حذف المستند',
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () => _deleteDocument(doc),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusChip(ProcessingStatus status) {
    final color = _getStatusColor(status);
    final text = _getStatusLabel(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }

  Color _getStatusColor(ProcessingStatus status) {
    switch (status) {
      case ProcessingStatus.completed:
        return Colors.green.shade700;
      case ProcessingStatus.processing:
        return Colors.blue.shade700;
      case ProcessingStatus.needsOcr:
        return Colors.orange.shade800;
      case ProcessingStatus.failed:
        return Colors.red.shade700;
      case ProcessingStatus.pending:
        return Colors.grey.shade700;
    }
  }

  String _getStatusLabel(ProcessingStatus status) {
    switch (status) {
      case ProcessingStatus.completed:
        return 'جاهز للاستعلام';
      case ProcessingStatus.processing:
        return 'جارٍ المعالجة';
      case ProcessingStatus.needsOcr:
        return 'يحتاج OCR';
      case ProcessingStatus.failed:
        return 'فشلت المعالجة';
      case ProcessingStatus.pending:
        return 'قيد الانتظار';
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.folder_open, size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          const Text(
            'مكتبتك فارغة حالياً',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            'اضغط على زر "إضافة ملف PDF" بالأسفل لبدء استيراده ومعالجته محلياً.',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
