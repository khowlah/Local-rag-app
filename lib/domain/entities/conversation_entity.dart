class ConversationEntity {
  final String id;
  final String title;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isArchived;
  final List<String> documentIds;

  ConversationEntity({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    this.isArchived = false,
    this.documentIds = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
      'is_archived': isArchived ? 1 : 0,
    };
  }

  factory ConversationEntity.fromMap(Map<String, dynamic> map, {List<String> documentIds = const []}) {
    return ConversationEntity(
      id: map['id'] as String,
      title: map['title'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      isArchived: (map['is_archived'] as int? ?? 0) == 1,
      documentIds: documentIds,
    );
  }
}

class MessageEntity {
  final String id;
  final String conversationId;
  final String role; // 'user' | 'assistant' | 'system'
  final String content;
  final String status; // 'sent' | 'processing' | 'completed' | 'error'
  final DateTime createdAt;
  final String? errorMessage;
  final List<MessageSourceEntity> sources;

  MessageEntity({
    required this.id,
    required this.conversationId,
    required this.role,
    required this.content,
    this.status = 'completed',
    required this.createdAt,
    this.errorMessage,
    this.sources = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'conversation_id': conversationId,
      'role': role,
      'content': content,
      'status': status,
      'created_at': createdAt.toUtc().toIso8601String(),
      'error_message': errorMessage,
    };
  }

  factory MessageEntity.fromMap(Map<String, dynamic> map, {List<MessageSourceEntity> sources = const []}) {
    return MessageEntity(
      id: map['id'] as String,
      conversationId: map['conversation_id'] as String,
      role: map['role'] as String,
      content: map['content'] as String,
      status: map['status'] as String? ?? 'completed',
      createdAt: DateTime.parse(map['created_at'] as String),
      errorMessage: map['error_message'] as String?,
      sources: sources,
    );
  }
}

class MessageSourceEntity {
  final String id;
  final String messageId;
  final String chunkId;
  final String documentId;
  final String documentTitle;
  final int pageNumber;
  final double relevanceScore;
  final String? quotedText;

  MessageSourceEntity({
    required this.id,
    required this.messageId,
    required this.chunkId,
    required this.documentId,
    this.documentTitle = '',
    required this.pageNumber,
    required this.relevanceScore,
    this.quotedText,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'message_id': messageId,
      'chunk_id': chunkId,
      'document_id': documentId,
      'page_number': pageNumber,
      'relevance_score': relevanceScore,
      'quoted_text': quotedText,
    };
  }

  factory MessageSourceEntity.fromMap(Map<String, dynamic> map, {String documentTitle = ''}) {
    return MessageSourceEntity(
      id: map['id'] as String,
      messageId: map['message_id'] as String,
      chunkId: map['chunk_id'] as String,
      documentId: map['document_id'] as String,
      documentTitle: documentTitle,
      pageNumber: map['page_number'] as int? ?? 1,
      relevanceScore: (map['relevance_score'] as num? ?? 0.0).toDouble(),
      quotedText: map['quoted_text'] as String?,
    );
  }
}
