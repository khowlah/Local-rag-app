enum QuestionType {
  multipleChoice,
  trueFalse,
  shortAnswer,
}

enum QuizDifficulty {
  easy,
  medium,
  hard,
}

class QuizEntity {
  final String id;
  final String title;
  final String? documentId;
  final DateTime createdAt;
  final QuizDifficulty difficulty;
  final int questionCount;
  final String status; // 'ready' | 'completed'
  final List<QuizQuestionEntity> questions;

  QuizEntity({
    required this.id,
    required this.title,
    this.documentId,
    required this.createdAt,
    this.difficulty = QuizDifficulty.medium,
    required this.questionCount,
    this.status = 'ready',
    this.questions = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'document_id': documentId,
      'created_at': createdAt.toUtc().toIso8601String(),
      'difficulty': difficulty.name,
      'question_count': questionCount,
      'status': status,
    };
  }

  factory QuizEntity.fromMap(Map<String, dynamic> map, {List<QuizQuestionEntity> questions = const []}) {
    return QuizEntity(
      id: map['id'] as String,
      title: map['title'] as String,
      documentId: map['document_id'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      difficulty: QuizDifficulty.values.firstWhere(
        (e) => e.name == (map['difficulty'] as String? ?? 'medium'),
        orElse: () => QuizDifficulty.medium,
      ),
      questionCount: map['question_count'] as int? ?? 0,
      status: map['status'] as String? ?? 'ready',
      questions: questions,
    );
  }
}

class QuizQuestionEntity {
  final String id;
  final String quizId;
  final String questionText;
  final QuestionType questionType;
  final String correctAnswer;
  final String explanation;
  final QuizDifficulty difficulty;
  final String? sourceChunkId;
  final int sourcePageNumber;
  final int questionOrder;
  final List<QuizOptionEntity> options;

  QuizQuestionEntity({
    required this.id,
    required this.quizId,
    required this.questionText,
    required this.questionType,
    required this.correctAnswer,
    required this.explanation,
    this.difficulty = QuizDifficulty.medium,
    this.sourceChunkId,
    this.sourcePageNumber = 1,
    required this.questionOrder,
    this.options = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'quiz_id': quizId,
      'question_text': questionText,
      'question_type': questionType.name,
      'correct_answer': correctAnswer,
      'explanation': explanation,
      'difficulty': difficulty.name,
      'source_chunk_id': sourceChunkId,
      'source_page_number': sourcePageNumber,
      'question_order': questionOrder,
    };
  }

  factory QuizQuestionEntity.fromMap(Map<String, dynamic> map, {List<QuizOptionEntity> options = const []}) {
    return QuizQuestionEntity(
      id: map['id'] as String,
      quizId: map['quiz_id'] as String,
      questionText: map['question_text'] as String,
      questionType: QuestionType.values.firstWhere(
        (e) => e.name == (map['question_type'] as String? ?? 'multipleChoice'),
        orElse: () => QuestionType.multipleChoice,
      ),
      correctAnswer: map['correct_answer'] as String,
      explanation: map['explanation'] as String? ?? '',
      difficulty: QuizDifficulty.values.firstWhere(
        (e) => e.name == (map['difficulty'] as String? ?? 'medium'),
        orElse: () => QuizDifficulty.medium,
      ),
      sourceChunkId: map['source_chunk_id'] as String?,
      sourcePageNumber: map['source_page_number'] as int? ?? 1,
      questionOrder: map['question_order'] as int? ?? 0,
      options: options,
    );
  }
}

class QuizOptionEntity {
  final String id;
  final String questionId;
  final String optionText;
  final bool isCorrect;
  final int optionOrder;

  QuizOptionEntity({
    required this.id,
    required this.questionId,
    required this.optionText,
    required this.isCorrect,
    required this.optionOrder,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'question_id': questionId,
      'option_text': optionText,
      'is_correct': isCorrect ? 1 : 0,
      'option_order': optionOrder,
    };
  }

  factory QuizOptionEntity.fromMap(Map<String, dynamic> map) {
    return QuizOptionEntity(
      id: map['id'] as String,
      questionId: map['question_id'] as String,
      optionText: map['option_text'] as String,
      isCorrect: (map['is_correct'] as int? ?? 0) == 1,
      optionOrder: map['option_order'] as int? ?? 0,
    );
  }
}

class QuizAttemptEntity {
  final String id;
  final String quizId;
  final DateTime startedAt;
  final DateTime? completedAt;
  final int totalQuestions;
  final int correctAnswers;
  final double score;
  final int durationSeconds;

  QuizAttemptEntity({
    required this.id,
    required this.quizId,
    required this.startedAt,
    this.completedAt,
    required this.totalQuestions,
    required this.correctAnswers,
    required this.score,
    this.durationSeconds = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'quiz_id': quizId,
      'started_at': startedAt.toUtc().toIso8601String(),
      'completed_at': completedAt?.toUtc().toIso8601String(),
      'total_questions': totalQuestions,
      'correct_answers': correctAnswers,
      'score': score,
      'duration_seconds': durationSeconds,
    };
  }

  factory QuizAttemptEntity.fromMap(Map<String, dynamic> map) {
    return QuizAttemptEntity(
      id: map['id'] as String,
      quizId: map['quiz_id'] as String,
      startedAt: DateTime.parse(map['started_at'] as String),
      completedAt: map['completed_at'] != null
          ? DateTime.parse(map['completed_at'] as String)
          : null,
      totalQuestions: map['total_questions'] as int? ?? 0,
      correctAnswers: map['correct_answers'] as int? ?? 0,
      score: (map['score'] as num? ?? 0.0).toDouble(),
      durationSeconds: map['duration_seconds'] as int? ?? 0,
    );
  }
}

class QuizAnswerEntity {
  final String id;
  final String attemptId;
  final String questionId;
  final String selectedAnswer;
  final bool isCorrect;
  final DateTime answeredAt;

  QuizAnswerEntity({
    required this.id,
    required this.attemptId,
    required this.questionId,
    required this.selectedAnswer,
    required this.isCorrect,
    required this.answeredAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'attempt_id': attemptId,
      'question_id': questionId,
      'selected_answer': selectedAnswer,
      'is_correct': isCorrect ? 1 : 0,
      'answered_at': answeredAt.toUtc().toIso8601String(),
    };
  }

  factory QuizAnswerEntity.fromMap(Map<String, dynamic> map) {
    return QuizAnswerEntity(
      id: map['id'] as String,
      attemptId: map['attempt_id'] as String,
      questionId: map['question_id'] as String,
      selectedAnswer: map['selected_answer'] as String,
      isCorrect: (map['is_correct'] as int? ?? 0) == 1,
      answeredAt: DateTime.parse(map['answered_at'] as String),
    );
  }
}

class FlashcardEntity {
  final String id;
  final String? documentId;
  final String? sourceChunkId;
  final String frontText;
  final String backText;
  final int sourcePageNumber;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int intervalDays;
  final int repetitions;
  final double easeFactor;
  final DateTime nextReviewAt;

  FlashcardEntity({
    required this.id,
    this.documentId,
    this.sourceChunkId,
    required this.frontText,
    required this.backText,
    this.sourcePageNumber = 1,
    required this.createdAt,
    required this.updatedAt,
    this.intervalDays = 1,
    this.repetitions = 0,
    this.easeFactor = 2.5,
    required this.nextReviewAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'document_id': documentId,
      'source_chunk_id': sourceChunkId,
      'front_text': frontText,
      'back_text': backText,
      'source_page_number': sourcePageNumber,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
      'interval_days': intervalDays,
      'repetitions': repetitions,
      'ease_factor': easeFactor,
      'next_review_at': nextReviewAt.toUtc().toIso8601String(),
    };
  }

  factory FlashcardEntity.fromMap(Map<String, dynamic> map) {
    return FlashcardEntity(
      id: map['id'] as String,
      documentId: map['document_id'] as String?,
      sourceChunkId: map['source_chunk_id'] as String?,
      frontText: map['front_text'] as String,
      backText: map['back_text'] as String,
      sourcePageNumber: map['source_page_number'] as int? ?? 1,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      intervalDays: map['interval_days'] as int? ?? 1,
      repetitions: map['repetitions'] as int? ?? 0,
      easeFactor: (map['ease_factor'] as num? ?? 2.5).toDouble(),
      nextReviewAt: DateTime.parse(map['next_review_at'] as String),
    );
  }
}

class FlashcardReview {
  final String id;
  final String flashcardId;
  final DateTime reviewedAt;
  final int recallRating;
  final int previousInterval;
  final int nextInterval;
  final DateTime nextReviewAt;
  final bool wasCorrect;

  FlashcardReview({
    required this.id,
    required this.flashcardId,
    required this.reviewedAt,
    required this.recallRating,
    required this.previousInterval,
    required this.nextInterval,
    required this.nextReviewAt,
    this.wasCorrect = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'flashcard_id': flashcardId,
      'reviewed_at': reviewedAt.toUtc().toIso8601String(),
      'recall_rating': recallRating,
      'previous_interval': previousInterval,
      'next_interval': nextInterval,
      'next_review_at': nextReviewAt.toUtc().toIso8601String(),
      'was_correct': wasCorrect ? 1 : 0,
    };
  }

  factory FlashcardReview.fromMap(Map<String, dynamic> map) {
    return FlashcardReview(
      id: map['id'] as String,
      flashcardId: map['flashcard_id'] as String,
      reviewedAt: DateTime.parse(map['reviewed_at'] as String),
      recallRating: map['recall_rating'] as int,
      previousInterval: map['previous_interval'] as int,
      nextInterval: map['next_interval'] as int,
      nextReviewAt: DateTime.parse(map['next_review_at'] as String),
      wasCorrect: (map['was_correct'] as int? ?? 1) == 1,
    );
  }
}

class DailyStudySessionEntity {
  final String id;
  final String sessionDate; // YYYY-MM-DD
  final String status; // 'pending' | 'completed'
  final DateTime createdAt;
  final DateTime? completedAt;
  final int totalQuestions;
  final int correctAnswers;
  final List<DailyStudyQuestionEntity> questions;

  DailyStudySessionEntity({
    required this.id,
    required this.sessionDate,
    this.status = 'pending',
    required this.createdAt,
    this.completedAt,
    required this.totalQuestions,
    this.correctAnswers = 0,
    this.questions = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'session_date': sessionDate,
      'status': status,
      'created_at': createdAt.toUtc().toIso8601String(),
      'completed_at': completedAt?.toUtc().toIso8601String(),
      'total_questions': totalQuestions,
      'correct_answers': correctAnswers,
    };
  }

  factory DailyStudySessionEntity.fromMap(Map<String, dynamic> map, {List<DailyStudyQuestionEntity> questions = const []}) {
    return DailyStudySessionEntity(
      id: map['id'] as String,
      sessionDate: map['session_date'] as String,
      status: map['status'] as String? ?? 'pending',
      createdAt: DateTime.parse(map['created_at'] as String),
      completedAt: map['completed_at'] != null
          ? DateTime.parse(map['completed_at'] as String)
          : null,
      totalQuestions: map['total_questions'] as int? ?? 0,
      correctAnswers: map['correct_answers'] as int? ?? 0,
      questions: questions,
    );
  }
}

class DailyStudyQuestionEntity {
  final String id;
  final String sessionId;
  final String questionText;
  final QuestionType questionType;
  final String correctAnswer;
  final String explanation;
  final String? sourceChunkId;
  final int sourcePageNumber;
  final int questionOrder;
  final List<String> options;

  DailyStudyQuestionEntity({
    required this.id,
    required this.sessionId,
    required this.questionText,
    required this.questionType,
    required this.correctAnswer,
    required this.explanation,
    this.sourceChunkId,
    this.sourcePageNumber = 1,
    required this.questionOrder,
    this.options = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'session_id': sessionId,
      'question_text': questionText,
      'question_type': questionType.name,
      'correct_answer': correctAnswer,
      'explanation': explanation,
      'source_chunk_id': sourceChunkId,
      'source_page_number': sourcePageNumber,
      'question_order': questionOrder,
      'options_json': options.join('|||'),
    };
  }

  factory DailyStudyQuestionEntity.fromMap(Map<String, dynamic> map) {
    final optionsStr = map['options_json'] as String? ?? '';
    return DailyStudyQuestionEntity(
      id: map['id'] as String,
      sessionId: map['session_id'] as String,
      questionText: map['question_text'] as String,
      questionType: QuestionType.values.firstWhere(
        (e) => e.name == (map['question_type'] as String? ?? 'multipleChoice'),
        orElse: () => QuestionType.multipleChoice,
      ),
      correctAnswer: map['correct_answer'] as String,
      explanation: map['explanation'] as String? ?? '',
      sourceChunkId: map['source_chunk_id'] as String?,
      sourcePageNumber: map['source_page_number'] as int? ?? 1,
      questionOrder: map['question_order'] as int? ?? 0,
      options: optionsStr.isNotEmpty ? optionsStr.split('|||') : const [],
    );
  }
}
