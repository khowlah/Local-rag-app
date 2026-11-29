import 'package:uuid/uuid.dart';
import '../../data/repositories/conversation_repository.dart';
import '../../domain/contracts/contracts.dart';
import '../../domain/entities/conversation_entity.dart';
import '../../domain/entities/document_entity.dart';
import '../embeddings/local_embedding_service.dart';
import '../llm/local_llm_service.dart';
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
    // 1. Save user question message
    final userMsg = MessageEntity(
      id: _uuid.v4(),
      conversationId: conversationId,
      role: 'user',
      content: question,
      createdAt: DateTime.now().toUtc(),
    );
    await _convRepo.insertMessage(userMsg);

    // 2. Retrieve relevant chunks
    final queryEmbedding = await _embeddingService.embedText(question);
    final results = await _vectorStore.searchSimilar(
      queryEmbedding,
      topK: 3,
      threshold: 0.15,
      documentIds: documentIds,
    );

    // 3. Fallback check: if no evidence found
    if (results.isEmpty) {
      final fallbackMsg = MessageEntity(
        id: _uuid.v4(),
        conversationId: conversationId,
        role: 'assistant',
        content: 'لم أتمكن من العثور على معلومات كافية في مستنداتك للإجابة عن هذا السؤال بدقة. يرجى التأكد من أن المستند المرفق يحتوي على هذا الموضوع.',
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
      buffer.writeln('[المستند: ${r['document_title']} - صفحة: ${r['page_start']}]');
      buffer.writeln(r['content']);
      buffer.writeln();
    }
    buffer.writeln('\nQuestion:\n$question\n\nAnswer:');

    // 5. Generate LLM Answer
    final answerText = await _llmService.generate(
      prompt: buffer.toString(),
      style: style,
    );

    final assistantMsgId = _uuid.v4();
    final sources = results.map((r) => MessageSourceEntity(
      id: _uuid.v4(),
      messageId: assistantMsgId,
      chunkId: r['chunk_id'] as String,
      documentId: r['document_id'] as String,
      documentTitle: r['document_title'] as String? ?? '',
      pageNumber: r['page_start'] as int,
      relevanceScore: (r['score'] as double),
      quotedText: (r['content'] as String).takeSnippet(180),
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
