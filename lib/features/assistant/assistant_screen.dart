import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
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
  final RAGService _ragService = RAGService();
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final Uuid _uuid = const Uuid();

  List<DocumentEntity> _documents = [];
  String? _selectedDocumentId; // null = all documents
  ExplanationStyle _selectedStyle = ExplanationStyle.simple;

  ConversationEntity? _currentConversation;
  List<MessageEntity> _messages = [];
  bool _isLoading = false;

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
    }

    final messages = await _convRepo.getMessagesForConversation(activeConv.id);

    if (mounted) {
      setState(() {
        _documents = docs.where((d) => d.processingStatus == ProcessingStatus.completed).toList();
        _currentConversation = activeConv;
        _messages = messages;
      });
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
      if (mounted) {
        setState(() {
          _messages = updatedMessages;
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('المساعد الدراسي'),
        actions: [
          IconButton(
            tooltip: 'محادثة جديدة',
            icon: const Icon(Icons.add_comment_outlined),
            onPressed: () async {
              final newConv = ConversationEntity(
                id: _uuid.v4(),
                title: 'جلسة دراسة ${_messages.length + 1}',
                createdAt: DateTime.now().toUtc(),
                updatedAt: DateTime.now().toUtc(),
              );
              await _convRepo.createConversation(newConv);
              setState(() {
                _currentConversation = newConv;
                _messages = [];
              });
            },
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

          // Message Input Field
          _buildMessageInputField(),
        ],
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
                            child: Text(d.title, maxLines: 1, overflow: TextOverflow.ellipsis),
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
              message.content,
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
                                '${src.documentTitle.isNotEmpty ? src.documentTitle : "المستند"} — صفحة ${src.pageNumber} (تطابق ${(src.relevanceScore * 100).toStringAsFixed(0)}%)',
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
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.deepPurple.shade50,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Row(
              children: [
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 10),
                Text(
                  'جارٍ قراءة المستند واستخراج الإجابة الموثقة...',
                  style: TextStyle(fontSize: 12, color: Colors.deepPurple),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageInputField() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade300)),
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _textController,
                maxLines: 3,
                minLines: 1,
                decoration: InputDecoration(
                  hintText: 'اكتب سؤالك حول محتوى المستند...',
                  hintStyle: const TextStyle(fontSize: 13),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  isDense: true,
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              icon: const Icon(Icons.send),
              onPressed: _isLoading ? null : _sendMessage,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyChatState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.question_answer_outlined, size: 56, color: Colors.deepPurple.shade200),
            const SizedBox(height: 14),
            const Text(
              'اسأل سديد عن أي معلومة في ملفاتك',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'سديد يجيبك حصراً من محتوى كتبك ومذكراتك مع توضيح رقم الصفحة والمصدر دون أي اتصال بالإنترنت.',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600, height: 1.4),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
