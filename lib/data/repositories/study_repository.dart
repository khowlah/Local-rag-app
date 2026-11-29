import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import '../../domain/entities/study_entity.dart';

class StudyRepository {
  final AppDatabase _dbHelper;
  StudyRepository({AppDatabase? dbHelper}) : _dbHelper = dbHelper ?? AppDatabase();

  // --- Quizzes ---
  Future<void> saveQuiz(QuizEntity quiz) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.insert('quizzes', quiz.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      for (final q in quiz.questions) {
        await txn.insert('quiz_questions', q.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
        for (final opt in q.options) {
          await txn.insert('quiz_options', opt.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }
    });
  }

  Future<List<QuizEntity>> getAllQuizzes({String? documentId}) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> quizMaps;
    if (documentId != null) {
      quizMaps = await db.query('quizzes', where: 'document_id = ?', whereArgs: [documentId], orderBy: 'created_at DESC');
    } else {
      quizMaps = await db.query('quizzes', orderBy: 'created_at DESC');
    }

    final List<QuizEntity> list = [];
    for (final q in quizMaps) {
      final questions = await getQuestionsForQuiz(q['id'] as String);
      list.add(QuizEntity.fromMap(q, questions: questions));
    }
    return list;
  }

  Future<List<QuizQuestionEntity>> getQuestionsForQuiz(String quizId) async {
    final db = await _dbHelper.database;
    final qMaps = await db.query(
      'quiz_questions',
      where: 'quiz_id = ?',
      whereArgs: [quizId],
      orderBy: 'question_order ASC',
    );

    final List<QuizQuestionEntity> questions = [];
    for (final qm in qMaps) {
      final optMaps = await db.query(
        'quiz_options',
        where: 'question_id = ?',
        whereArgs: [qm['id']],
        orderBy: 'option_order ASC',
      );
      final options = optMaps.map((om) => QuizOptionEntity.fromMap(om)).toList();
      questions.add(QuizQuestionEntity.fromMap(qm, options: options));
    }
    return questions;
  }

  Future<void> recordQuizAttempt(QuizAttemptEntity attempt, List<QuizAnswerEntity> answers) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.insert('quiz_attempts', attempt.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      for (final a in answers) {
        await txn.insert('quiz_answers', a.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await txn.update(
        'quizzes',
        {'status': 'completed'},
        where: 'id = ?',
        whereArgs: [attempt.quizId],
      );
    });
  }

  // --- Flashcards ---
  Future<void> insertFlashcards(List<FlashcardEntity> cards) async {
    final db = await _dbHelper.database;
    final batch = db.batch();
    for (final c in cards) {
      batch.insert('flashcards', c.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  Future<List<FlashcardEntity>> getAllFlashcards({String? documentId}) async {
    final db = await _dbHelper.database;
    final results = documentId != null
        ? await db.query('flashcards', where: 'document_id = ?', whereArgs: [documentId], orderBy: 'created_at DESC')
        : await db.query('flashcards', orderBy: 'created_at DESC');
    return results.map((m) => FlashcardEntity.fromMap(m)).toList();
  }

  Future<List<FlashcardEntity>> getDueFlashcards() async {
    final db = await _dbHelper.database;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final results = await db.query(
      'flashcards',
      where: 'next_review_at <= ?',
      whereArgs: [nowIso],
      orderBy: 'next_review_at ASC',
    );
    return results.map((m) => FlashcardEntity.fromMap(m)).toList();
  }

  Future<void> updateFlashcardReview(FlashcardEntity card, FlashcardReview review) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.update('flashcards', card.toMap(), where: 'id = ?', whereArgs: [card.id]);
      await txn.insert('flashcard_reviews', review.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  // --- Daily Study Sessions ---
  Future<DailyStudySessionEntity?> getDailySession(String sessionDate) async {
    final db = await _dbHelper.database;
    final sessionMaps = await db.query('daily_study_sessions', where: 'session_date = ?', whereArgs: [sessionDate]);
    if (sessionMaps.isEmpty) return null;

    final s = sessionMaps.first;
    final qMaps = await db.query(
      'daily_study_questions',
      where: 'session_id = ?',
      whereArgs: [s['id']],
      orderBy: 'question_order ASC',
    );
    final questions = qMaps.map((qm) => DailyStudyQuestionEntity.fromMap(qm)).toList();
    return DailyStudySessionEntity.fromMap(s, questions: questions);
  }

  Future<void> saveDailySession(DailyStudySessionEntity session) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.insert('daily_study_sessions', session.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      for (final q in session.questions) {
        await txn.insert('daily_study_questions', q.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  Future<void> updateDailySession(DailyStudySessionEntity session) async {
    final db = await _dbHelper.database;
    await db.update('daily_study_sessions', session.toMap(), where: 'id = ?', whereArgs: [session.id]);
  }
}
