import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../core/utils/arabic_text_normalizer.dart';
import '../../ai/rag/document_processing_service.dart';
import '../../ai/rag/rag_service.dart';
import '../../data/repositories/conversation_repository.dart';
import '../../data/repositories/document_repository.dart';
import '../../domain/entities/conversation_entity.dart';
import '../../domain/entities/document_entity.dart';

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final ConversationRepository _convRepo = ConversationRepository();
  final DocumentRepository _docRepo = DocumentRepository();
  final DocumentProcessingService _processingService = DocumentProcessingService();
  final RAGService _ragService = RAGService();

  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final Uuid _uuid = const Uuid();

  List<ConversationEntity> _allConversations = [];
  ConversationEntity? _currentConversation;
  List<MessageEntity> _messages = [];
  List<DocumentEntity> _documents = [];

  String? _selectedDocumentId; // null = all documents
  ExplanationStyle _selectedStyle = ExplanationStyle.simple;

  bool _isLoading = false;
  bool _isAttachingFile = false;
  String? _attachStatusText;
  double _attachProgress = 0.0;

  @override
  void initState() {
    super.initState();
    _initAssistant();
  }

  Future<void> _initAssistant() async {
    final docs = await _docRepo.getAllDocuments();
    final convs = await _convRepo.getAllConversations();

    ConversationEntity activeConv;
    if (convs.isNotEmpty) {
      activeConv = convs.first;
    } else {
      activeConv = ConversationEntity(
        id: _uuid.v4(),
        title: 'محادثة دراسية جديدة',
        createdAt: DateTime.now().toUtc(),
        updatedAt: DateTime.now().toUtc(),
      );
      await _convRepo.createConversation(activeConv);
      convs.add(activeConv);
    }

    final messages = await _convRepo.getMessagesForConversation(activeConv.id);
    final linkedDocIds = await _convRepo.getDocumentIdsForConversation(activeConv.id);

    if (mounted) {
      setState(() {
        _documents = docs.where((d) => d.processingStatus == ProcessingStatus.completed).toList();
        _allConversations = convs;
        _currentConversation = activeConv;
        _messages = messages;
        _selectedDocumentId = linkedDocIds.isNotEmpty ? linkedDocIds.first : null;
      });
    }
  }

  Future<void> _switchConversation(ConversationEntity conv) async {
    final messages = await _convRepo.getMessagesForConversation(conv.id);
    final linkedDocIds = await _convRepo.getDocumentIdsForConversation(conv.id);

    if (mounted) {
      setState(() {
        _currentConversation = conv;
        _messages = messages;
        _selectedDocumentId = linkedDocIds.isNotEmpty ? linkedDocIds.first : null;
      });
      _scrollToBottom();
    }
  }

  Future<void> _createNewConversation() async {
    final newConv = ConversationEntity(
      id: _uuid.v4(),
      title: 'محادثة جديدة ${_allConversations.length + 1}',
      createdAt: DateTime.now().toUtc(),
      updatedAt: DateTime.now().toUtc(),
    );

    await _convRepo.createConversation(newConv);
    final convs = await _convRepo.getAllConversations();

    if (mounted) {
      setState(() {
        _allConversations = convs;
        _currentConversation = newConv;
        _messages = [];
        _selectedDocumentId = null;
      });
    }
  }

  Future<void> _deleteConversation(ConversationEntity conv) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف المحادثة'),
        content: Text('هل أنت متأكد من رغبتك في حذف "${conv.title}"؟ سيتم حذف كافة الرسائل المرتبطة بها.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    await _convRepo.deleteConversation(conv.id);
    final convs = await _convRepo.getAllConversations();

    if (mounted) {
      if (convs.isEmpty) {
        await _createNewConversation();
      } else {
        setState(() {
          _allConversations = convs;
          if (_currentConversation?.id == conv.id) {
            _currentConversation = convs.first;
          }
        });
        if (_currentConversation != null) {
          await _switchConversation(_currentConversation!);
        }
      }
    }
  }

  Future<void> _renameConversation(ConversationEntity conv) async {
    final controller = TextEditingController(text: conv.title);
    final newTitle = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تعديل اسم المحادثة'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'اسم المحادثة',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );

    if (newTitle == null || newTitle.isEmpty || newTitle == conv.title) return;

    await _convRepo.updateConversationTitle(conv.id, newTitle);
    final convs = await _convRepo.getAllConversations();

    if (mounted) {
      setState(() {
        _allConversations = convs;
        if (_currentConversation?.id == conv.id) {
          _currentConversation = convs.firstWhere((c) => c.id == conv.id);
        }
      });
    }
  }

  Future<void> _pickAndAttachFile() async {
    if (_currentConversation == null || _isAttachingFile) return;

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (result == null || result.files.single.path == null) return;

      setState(() {
        _isAttachingFile = true;
        _attachProgress = 0.1;
        _attachStatusText = 'جارٍ حفظ الملف في جهازك...';
      });

      final pickedFile = File(result.files.single.path!);
      final doc = await _processingService.importDocument(pickedFile);

      await _processingService.processDocument(
        doc.id,
        onProgress: (prog, stat) {
          if (mounted) {
            setState(() {
              _attachProgress = prog;
              _attachStatusText = stat;
            });
          }
        },
      );

      // Link document to current conversation
      await _convRepo.linkDocumentToConversation(_currentConversation!.id, doc.id);

      // Reload documents and update state
      final docs = await _docRepo.getAllDocuments();
      final completedDocs = docs.where((d) => d.processingStatus == ProcessingStatus.completed).toList();

      // If conversation has default title, rename it after this document
      if (_currentConversation!.title.startsWith('محادثة جديدة') || _currentConversation!.title == 'محادثة دراسية جديدة') {
        final autoTitle = 'محادثة: ${doc.title}';
        await _convRepo.updateConversationTitle(_currentConversation!.id, autoTitle);
      }
      final convs = await _convRepo.getAllConversations();

      if (mounted) {
        setState(() {
          _documents = completedDocs;
          _allConversations = convs;
          _selectedDocumentId = doc.id;
          if (_currentConversation != null) {
            _currentConversation = convs.firstWhere(
              (c) => c.id == _currentConversation!.id,
              orElse: () => _currentConversation!,
            );
          }
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.deepPurple,
            content: Text('تم إرفاق ملف "${doc.title}" بنجاح! يمكنك سؤالي عنه الآن.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('حدث خطأ أثناء إرفاق الملف: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isAttachingFile = false;
          _attachStatusText = null;
        });
      }
    }
  }

  Future<void> _sendMessage() async {
    final question = _textController.text.trim();
    if (question.isEmpty || _currentConversation == null || _isLoading) return;

    _textController.clear();
    setState(() => _isLoading = true);

    try {
      final docIds = _selectedDocumentId != null ? [_selectedDocumentId!] : null;
      await _ragService.askQuestion(
        conversationId: _currentConversation!.id,
        question: question,
        documentIds: docIds,
        style: _selectedStyle,
      );

      final updatedMessages = await _convRepo.getMessagesForConversation(_currentConversation!.id);
      final convs = await _convRepo.getAllConversations();

      if (mounted) {
        setState(() {
          _messages = updatedMessages;
          _allConversations = convs;
          _isLoading = false;
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('حدث خطأ أثناء الإجابة: $e')),
        );
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentTitle = _currentConversation?.title ?? 'المساعد الدراسي';

    return Scaffold(
      drawer: _buildSidebarDrawer(),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              ArabicTextNormalizer.fix(currentTitle),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const Text(
              'شات بوت دراسي محلي (100% أوفلاين)',
              style: TextStyle(fontSize: 10, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'محادثة جديدة',
            icon: const Icon(Icons.add_comment_outlined),
            onPressed: _createNewConversation,
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter & Style Bar
          _buildFilterBar(),

          // Chat Messages View
          Expanded(
            child: _messages.isEmpty && !_isLoading
                ? _buildEmptyChatState()
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    itemCount: _messages.length + (_isLoading ? 1 : 0),
                    itemBuilder: (ctx, idx) {
                      if (idx == _messages.length && _isLoading) {
                        return _buildThinkingBubble();
                      }
                      return _buildMessageBubble(_messages[idx]);
                    },
                  ),
          ),

          // Message Input Field with Direct Attachment Button
          _buildMessageInputField(),
        ],
      ),
    );
  }

  Widget _buildSidebarDrawer() {
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            // Drawer Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.deepPurple.shade700, Colors.deepPurple.shade900],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.auto_stories, color: Colors.white, size: 24),
                      ),
                      const SizedBox(width: 12),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'سديد AI',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                          ),
                          Text(
                            'مساعدك الدراسي الأوفلاين',
                            style: TextStyle(color: Colors.white70, fontSize: 11),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.deepPurple.shade900,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.add, size: 20),
                      label: const Text('محادثة جديدة', style: TextStyle(fontWeight: FontWeight.bold)),
                      onPressed: () {
                        Navigator.pop(context);
                        _createNewConversation();
                      },
                    ),
                  ),
                ],
              ),
            ),

            // Header for conversations list
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  const Icon(Icons.history, size: 16, color: Colors.grey),
                  const SizedBox(width: 6),
                  Text(
                    'سجل المحادثات (${_allConversations.length})',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey.shade700),
                  ),
                ],
              ),
            ),

            const Divider(height: 1),

            // Conversations List
            Expanded(
              child: _allConversations.isEmpty
                  ? const Center(child: Text('لا توجد محادثات سابقة'))
                  : ListView.builder(
                      itemCount: _allConversations.length,
                      itemBuilder: (ctx, idx) {
                        final conv = _allConversations[idx];
                        final isSelected = conv.id == _currentConversation?.id;

                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: isSelected ? Colors.deepPurple.shade50 : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                            border: isSelected ? Border.all(color: Colors.deepPurple.shade200) : null,
                          ),
                          child: ListTile(
                            dense: true,
                            leading: Icon(
                              isSelected ? Icons.chat_bubble : Icons.chat_bubble_outline,
                              color: isSelected ? Colors.deepPurple : Colors.grey.shade600,
                              size: 18,
                            ),
                            title: Text(
                              ArabicTextNormalizer.fix(conv.title),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                color: isSelected ? Colors.deepPurple.shade900 : Colors.black87,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: PopupMenuButton<String>(
                              icon: const Icon(Icons.more_vert, size: 16),
                              onSelected: (val) {
                                if (val == 'rename') {
                                  _renameConversation(conv);
                                } else if (val == 'delete') {
                                  _deleteConversation(conv);
                                }
                              },
                              itemBuilder: (ctx) => [
                                const PopupMenuItem(
                                  value: 'rename',
                                  child: Row(
                                    children: [
                                      Icon(Icons.edit_outlined, size: 16),
                                      SizedBox(width: 8),
                                      Text('تعديل الاسم', style: TextStyle(fontSize: 12)),
                                    ],
                                  ),
                                ),
                                const PopupMenuItem(
                                  value: 'delete',
                                  child: Row(
                                    children: [
                                      Icon(Icons.delete_outline, size: 16, color: Colors.red),
                                      SizedBox(width: 8),
                                      Text('حذف', style: TextStyle(fontSize: 12, color: Colors.red)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            onTap: () {
                              Navigator.pop(context);
                              _switchConversation(conv);
                            },
                          ),
                        );
                      },
                    ),
            ),

            // Footer info
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: Colors.grey.shade200)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.offline_bolt, size: 14, color: Colors.green.shade600),
                  const SizedBox(width: 6),
                  Text(
                    'يعمل محلياً 100% دون إنترنت',
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.menu_book, size: 18, color: Colors.deepPurple),
              const SizedBox(width: 6),
              const Text('المستند:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String?>(
                    value: _selectedDocumentId,
                    isDense: true,
                    isExpanded: true,
                    style: const TextStyle(fontSize: 12, color: Colors.black87),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('جميع المستندات المعالجة 📚'),
                      ),
                      ..._documents.map((d) => DropdownMenuItem<String?>(
                            value: d.id,
                            child: Text(ArabicTextNormalizer.fix(d.title), maxLines: 1, overflow: TextOverflow.ellipsis),
                          )),
                    ],
                    onChanged: (val) => setState(() => _selectedDocumentId = val),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Explanation Styles Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ExplanationStyle.values.map((style) {
                final isSelected = _selectedStyle == style;
                return Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: ChoiceChip(
                    label: Text(style.labelArabic),
                    selected: isSelected,
                    onSelected: (val) {
                      if (val) setState(() => _selectedStyle = style);
                    },
                    labelStyle: TextStyle(
                      fontSize: 11,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      color: isSelected ? Colors.white : Colors.black87,
                    ),
                    selectedColor: Colors.deepPurple,
                    visualDensity: VisualDensity.compact,
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(MessageEntity message) {
    final isUser = message.role == 'user';

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.85),
            decoration: BoxDecoration(
              color: isUser ? Colors.deepPurple : Colors.grey.shade100,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: Radius.circular(isUser ? 16 : 4),
                bottomRight: Radius.circular(isUser ? 4 : 16),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: SelectableText(
              ArabicTextNormalizer.fix(message.content),
              style: TextStyle(
                color: isUser ? Colors.white : Colors.black87,
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ),

          // Message Sources
          if (!isUser && message.sources.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.amber.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.source, size: 14, color: Colors.amber.shade900),
                      const SizedBox(width: 6),
                      Text(
                        'المصادر المستند إليها (${message.sources.length}):',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Colors.amber.shade900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ...message.sources.map((src) => Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('• ', style: TextStyle(color: Colors.amber.shade900)),
                            Expanded(
                              child: Text(
                                '${src.documentTitle.isNotEmpty ? ArabicTextNormalizer.fix(src.documentTitle) : "المستند"} — صفحة ${src.pageNumber} (تطابق ${(src.relevanceScore * 100).toStringAsFixed(0)}%)',
                                style: TextStyle(fontSize: 11, color: Colors.brown.shade800),
                              ),
                            ),
                          ],
                        ),
                      )),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildThinkingBubble() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.deepPurple.shade400),
                ),
                const SizedBox(width: 8),
                const Text(
                  'سديد يفحص المستندات ويصيغ الإجابة...',
                  style: TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageInputField() {
    DocumentEntity? attachedDoc;
    if (_selectedDocumentId != null) {
      try {
        attachedDoc = _documents.firstWhere((d) => d.id == _selectedDocumentId);
      } catch (_) {
        attachedDoc = null;
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade300)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Uploading progress banner
            if (_isAttachingFile)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: Colors.deepPurple.shade50,
                child: Row(
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(value: _attachProgress, strokeWidth: 2.5),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _attachStatusText ?? 'جارٍ معالجة الملف...',
                        style: TextStyle(fontSize: 12, color: Colors.deepPurple.shade900, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),

            // Attached Document Active Chip
            if (!_isAttachingFile && attachedDoc != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                color: Colors.deepPurple.shade50,
                child: Row(
                  children: [
                    Icon(Icons.picture_as_pdf, size: 16, color: Colors.deepPurple.shade700),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'مرتبط بـ: ${ArabicTextNormalizer.fix(attachedDoc.title)} (${attachedDoc.pageCount} ص)',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.deepPurple.shade900),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    InkWell(
                      onTap: () => setState(() => _selectedDocumentId = null),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(Icons.close, size: 14, color: Colors.grey),
                      ),
                    ),
                  ],
                ),
              ),

            // Input Row with Direct Attachment Button (📎)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  // Attachment Button 📎
                  IconButton(
                    tooltip: 'إرفاق ملف PDF لهذه المحادثة',
                    icon: Icon(
                      Icons.attach_file,
                      color: _isAttachingFile ? Colors.grey : Colors.deepPurple,
                    ),
                    onPressed: _isAttachingFile || _isLoading ? null : _pickAndAttachFile,
                  ),

                  // Text Field
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      maxLines: 3,
                      minLines: 1,
                      decoration: InputDecoration(
                        hintText: attachedDoc != null
                            ? 'اسأل عن محتوى "${ArabicTextNormalizer.fix(attachedDoc.title)}" ...'
                            : 'اكتب سؤالك حول كتبك ومذكراتك...',
                        hintStyle: const TextStyle(fontSize: 13),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        isDense: true,
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 6),

                  // Send Button
                  IconButton.filled(
                    icon: const Icon(Icons.send),
                    onPressed: _isLoading ? null : _sendMessage,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyChatState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.deepPurple.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.auto_stories, size: 48, color: Colors.deepPurple.shade700),
            ),
            const SizedBox(height: 16),
            const Text(
              'أهلاً بك في سديد!',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'شات بوت دراسي ذكي يعمل على جهازك 100% دون إنترنت.\nاضغط على أيقونة المشبك 📎 بالأسفل لإرفاق كتاب أو مذكرة وابدأ بسؤالي عنها فوراً!',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.5),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              icon: const Icon(Icons.attach_file),
              label: const Text('إرفاق ملف PDF للبدء'),
              onPressed: _isAttachingFile || _isLoading ? null : _pickAndAttachFile,
            ),
          ],
        ),
      ),
    );
  }
}
