import 'package:uuid/uuid.dart';
import '../../core/utils/arabic_text_normalizer.dart';
import '../../data/repositories/conversation_repository.dart';
import '../../domain/contracts/contracts.dart';
import '../../domain/entities/conversation_entity.dart';
import '../../domain/entities/document_entity.dart';
import '../embeddings/local_embedding_service.dart';
import '../llm/local_llm_service.dart';
import '../llm/offline_dialogue_engine.dart';
import 'local_vector_store.dart';

class RAGService implements RAGServiceContract {
  final ConversationRepository _convRepo;
  final LocalVectorStore _vectorStore;
  final LocalEmbeddingService _embeddingService;
  final LocalLLMService _llmService;
  final Uuid _uuid = const Uuid();

  RAGService({
    ConversationRepository? convRepo,
    LocalVectorStore? vectorStore,
    LocalEmbeddingService? embeddingService,
    LocalLLMService? llmService,
  })  : _convRepo = convRepo ?? ConversationRepository(),
        _vectorStore = vectorStore ?? LocalVectorStore(),
        _embeddingService = embeddingService ?? LocalEmbeddingService(),
        _llmService = llmService ?? LocalLLMService();

  @override
  Future<List<MessageSourceEntity>> retrieveSources(String question, {List<String>? documentIds}) async {
    final queryEmbedding = await _embeddingService.embedText(question);
    final results = await _vectorStore.searchSimilar(
      queryEmbedding,
      queryText: question,
      topK: 3,
      threshold: 0.15,
      documentIds: documentIds,
    );

    return results.map((r) => MessageSourceEntity(
      id: _uuid.v4(),
      messageId: '', // To be filled when message is created
      chunkId: r['chunk_id'] as String,
      documentId: r['document_id'] as String,
      documentTitle: r['document_title'] as String? ?? '',
      pageNumber: r['page_start'] as int,
      relevanceScore: (r['score'] as double),
      quotedText: r['content'] as String,
    )).toList();
  }

  @override
  Future<MessageEntity> askQuestion({
    required String conversationId,
    required String question,
    List<String>? documentIds,
    ExplanationStyle style = ExplanationStyle.simple,
  }) async {
    // 1. Fetch previous messages to support conversational memory & follow-ups
    final previousMessages = await _convRepo.getMessagesForConversation(conversationId);
    String? lastAssistantMessage;
    String? lastSourceContext;
    String? lastUserQuestion;

    for (int i = previousMessages.length - 1; i >= 0; i--) {
      final msg = previousMessages[i];
      if (lastAssistantMessage == null && msg.role == 'assistant') {
        lastAssistantMessage = msg.content;
        if (msg.sources.isNotEmpty) {
          lastSourceContext = msg.sources
              .map((s) => ArabicTextNormalizer.fix(s.quotedText ?? ''))
              .where((t) => t.isNotEmpty)
              .join('\n\n');
        }
      }
      if (lastUserQuestion == null && msg.role == 'user') {
        final msgIntent = OfflineDialogueEngine.classifyIntent(msg.content);
        if (msgIntent == DialogIntent.documentQuery) {
          lastUserQuestion = msg.content;
        }
      }
      if (lastAssistantMessage != null && lastUserQuestion != null) break;
    }

    // Save user question message
    final userMsg = MessageEntity(
      id: _uuid.v4(),
      conversationId: conversationId,
      role: 'user',
      content: question,
      createdAt: DateTime.now().toUtc(),
    );
    await _convRepo.insertMessage(userMsg);

    // 2. Check if this is a conversational intent (greeting, frustration, small talk, clarification, etc.)
    final conversationalReply = OfflineDialogueEngine.handleConversational(
      question,
      previousAssistantMessage: lastAssistantMessage,
      previousContext: lastSourceContext,
      lastUserQuestion: lastUserQuestion,
      style: style,
    );

    if (conversationalReply != null) {
      final convMsg = MessageEntity(
        id: _uuid.v4(),
        conversationId: conversationId,
        role: 'assistant',
        content: conversationalReply,
        status: 'completed',
        createdAt: DateTime.now().toUtc(),
        sources: const [],
      );
      await _convRepo.insertMessage(convMsg);
      return convMsg;
    }

    // 3. Enrich follow-up queries with the previous topic so retrieval stays on target
    final intent = OfflineDialogueEngine.classifyIntent(
      question,
      hasHistory: lastUserQuestion != null || lastAssistantMessage != null,
    );
    final effectiveQuery = (intent == DialogIntent.followUp && lastUserQuestion != null)
        ? '$lastUserQuestion $question'
        : question;

    // 4. Retrieve relevant chunks with hybrid search (lexical + synonym + vector)
    final queryEmbedding = await _embeddingService.embedText(effectiveQuery);
    final results = await _vectorStore.searchSimilar(
      queryEmbedding,
      queryText: effectiveQuery,
      topK: 3,
      threshold: 0.20,
      documentIds: documentIds,
    );

    // 5. Fallback check: if no evidence found
    if (results.isEmpty) {
      final fallbackMsg = MessageEntity(
        id: _uuid.v4(),
        conversationId: conversationId,
        role: 'assistant',
        content: 'دورت في المستندات المرفقة بس ما لقيت معلومة واضحة تطابق «$question».\n\nجرب تكتب كلمة مفتاحية من الدرس نفسه (مثلاً اسم المفهوم أو المصطلح)، أو تأكد إن الملف الصحيح مرفق ومحدد في الأعلى! 😊',
        status: 'completed',
        createdAt: DateTime.now().toUtc(),
        sources: const [],
      );
      await _convRepo.insertMessage(fallbackMsg);
      return fallbackMsg;
    }

    // 4. Construct grounded prompt
    final buffer = StringBuffer('Context:\n');
    for (final r in results) {
      final docTitle = ArabicTextNormalizer.fix(r['document_title'] as String? ?? '');
      final chunkContent = ArabicTextNormalizer.fix(r['content'] as String? ?? '');
      buffer.writeln('[المستند: $docTitle - صفحة: ${r['page_start']}]');
      buffer.writeln(chunkContent);
      buffer.writeln();
    }
    buffer.writeln('\nQuestion:\n$question\n\nAnswer:');

    // 5. Generate LLM Answer
    final rawAnswer = await _llmService.generate(
      prompt: buffer.toString(),
      style: style,
    );
    final answerText = ArabicTextNormalizer.fix(rawAnswer);

    final assistantMsgId = _uuid.v4();
    final sources = results.map((r) => MessageSourceEntity(
      id: _uuid.v4(),
      messageId: assistantMsgId,
      chunkId: r['chunk_id'] as String,
      documentId: r['document_id'] as String,
      documentTitle: ArabicTextNormalizer.fix(r['document_title'] as String? ?? ''),
      pageNumber: r['page_start'] as int,
      relevanceScore: (r['score'] as double),
      quotedText: ArabicTextNormalizer.fix(r['content'] as String? ?? '').takeSnippet(180),
    )).toList();

    final assistantMsg = MessageEntity(
      id: assistantMsgId,
      conversationId: conversationId,
      role: 'assistant',
      content: answerText,
      status: 'completed',
      createdAt: DateTime.now().toUtc(),
      sources: sources,
    );

    await _convRepo.insertMessage(assistantMsg);
    return assistantMsg;
  }
}

extension StringSnippetExtension on String {
  String takeSnippet(int maxChars) {
    if (length <= maxChars) return this;
    return '${substring(0, maxChars)}...';
  }
}
