import 'package:flutter/material.dart';
import '../../core/utils/arabic_text_normalizer.dart';
import '../../data/repositories/document_repository.dart';
import '../../data/repositories/study_repository.dart';
import '../../domain/entities/document_entity.dart';
import '../../domain/entities/study_entity.dart';
import '../../domain/services/study_service.dart';

class SmartStudyScreen extends StatefulWidget {
  const SmartStudyScreen({super.key});

  @override
  State<SmartStudyScreen> createState() => _SmartStudyScreenState();
}

class _SmartStudyScreenState extends State<SmartStudyScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final StudyService _studyService = StudyService();
  final DocumentRepository _docRepo = DocumentRepository();
  final StudyRepository _studyRepo = StudyRepository();

  List<DocumentEntity> _documents = [];
  List<QuizEntity> _quizzes = [];
  List<FlashcardEntity> _flashcards = [];
  DailyStudySessionEntity? _dailySession;

  // Active Quiz State
  QuizEntity? _activeQuiz;
  final Map<String, String> _userAnswers = {};
  QuizAttemptEntity? _lastAttempt;
  bool _isGenerating = false;

  // Flashcard Flip State
  int _currentCardIndex = 0;
  bool _isCardFlipped = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadAllStudyData();
  }

  Future<void> _loadAllStudyData() async {
    final docs = await _docRepo.getAllDocuments();
    final quizzes = await _studyRepo.getAllQuizzes();
    final cards = await _studyService.getDueFlashcards();
    final allCards = await _studyRepo.getAllFlashcards();
    final daily = await _studyService.getOrGenerateDailyDose();

    if (mounted) {
      setState(() {
        _documents = docs.where((d) => d.processingStatus == ProcessingStatus.completed).toList();
        _quizzes = quizzes;
        _flashcards = cards.isNotEmpty ? cards : allCards;
        _dailySession = daily;
      });
    }
  }

  Future<void> _generateQuiz(String docId) async {
    setState(() => _isGenerating = true);
    try {
      final quiz = await _studyService.generateQuiz(documentId: docId, questionCount: 4);
      await _loadAllStudyData();
      setState(() {
        _activeQuiz = quiz;
        _userAnswers.clear();
        _lastAttempt = null;
        _isGenerating = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isGenerating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر إنشاء الاختبار: $e')),
        );
      }
    }
  }

  Future<void> _submitActiveQuiz() async {
    if (_activeQuiz == null) return;
    final attempt = await _studyService.submitQuizAttempt(
      quizId: _activeQuiz!.id,
      userAnswers: _userAnswers,
      durationSeconds: 60,
    );
    await _loadAllStudyData();
    setState(() {
      _lastAttempt = attempt;
    });
  }

  Future<void> _generateFlashcards(String docId) async {
    setState(() => _isGenerating = true);
    try {
      await _studyService.generateFlashcards(documentId: docId, count: 6);
      await _loadAllStudyData();
      setState(() {
        _currentCardIndex = 0;
        _isCardFlipped = false;
        _isGenerating = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم توليد البطاقات التعليمية بنجاح!')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isGenerating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('حدث خطأ: $e')),
        );
      }
    }
  }

  Future<void> _rateCard(int rating) async {
    if (_flashcards.isEmpty || _currentCardIndex >= _flashcards.length) return;
    final card = _flashcards[_currentCardIndex];
    await _studyService.reviewFlashcard(flashcardId: card.id, rating: rating);

    setState(() {
      _isCardFlipped = false;
      if (_currentCardIndex < _flashcards.length - 1) {
        _currentCardIndex++;
      } else {
        _currentCardIndex = 0;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('أحسنت! أكملت مراجعة هذه المجموعة.')),
        );
      }
    });
    await _loadAllStudyData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('اختبر نفسك وراجع بذكاء'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.quiz), text: 'الاختبارات'),
            Tab(icon: Icon(Icons.style), text: 'البطاقات'),
            Tab(icon: Icon(Icons.bolt), text: 'الجرعة اليومية'),
          ],
        ),
      ),
      body: _isGenerating
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('جارٍ استخراج الأسئلة من ملفاتك الدراسية محلياً...'),
                ],
              ),
            )
          : TabBarView(
              controller: _tabController,
              children: [
                _buildQuizzesTab(),
                _buildFlashcardsTab(),
                _buildDailyDoseTab(),
              ],
            ),
    );
  }

  // ================= Quizzes Tab =================
  Widget _buildQuizzesTab() {
    if (_activeQuiz != null) {
      return _buildActiveQuizView();
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          elevation: 2,
          color: Colors.deepPurple.shade50,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.auto_awesome, color: Colors.deepPurple),
                    SizedBox(width: 8),
                    Text(
                      'إنشاء اختبار جديد من مستنداتك',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'يتم توليد أسئلة اختيار من متعدد وصح وخطأ مع تصحيح فوري وتوضيح الصفحة المصدر.',
                  style: TextStyle(fontSize: 12, color: Colors.black87),
                ),
                const SizedBox(height: 12),
                if (_documents.isEmpty)
                  const Text('يرجى استيراد ملف PDF في مكتبتي أولاً لتتمكن من إنشاء اختبار.',
                      style: TextStyle(color: Colors.red, fontSize: 12))
                else
                  DropdownButtonFormField<String>(
                    decoration: InputDecoration(
                      labelText: 'اختر المستند الدراسي',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: Colors.white,
                      isDense: true,
                    ),
                    items: _documents.map((d) {
                      return DropdownMenuItem(value: d.id, child: Text(d.title));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) _generateQuiz(val);
                    },
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text('الاختبارات السابقة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        if (_quizzes.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text('لا توجد اختبارات سابقة بعد.'),
            ),
          )
        else
          ..._quizzes.map((q) => Card(
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.quiz_outlined)),
                  title: Text(q.title),
                  subtitle: Text('${q.questionCount} أسئلة • الحالة: ${q.status == "completed" ? "مكتمل" : "جاهز"}'),
                  trailing: TextButton(
                    onPressed: () {
                      setState(() {
                        _activeQuiz = q;
                        _userAnswers.clear();
                        _lastAttempt = null;
                      });
                    },
                    child: const Text('بدء الحل'),
                  ),
                ),
              )),
      ],
    );
  }

  Widget _buildActiveQuizView() {
    final quiz = _activeQuiz!;
    final attempt = _lastAttempt;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  quiz.title,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => setState(() => _activeQuiz = null),
              ),
            ],
          ),
          if (attempt != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: attempt.score >= 70 ? Colors.green.shade50 : Colors.amber.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: attempt.score >= 70 ? Colors.green : Colors.amber),
              ),
              child: Column(
                children: [
                  Text(
                    'النتيجة النهائية: ${attempt.score.toStringAsFixed(1)}%',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: attempt.score >= 70 ? Colors.green.shade900 : Colors.amber.shade900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'أجبت بشكل صحيح عن ${attempt.correctAnswers} من إجمالي ${attempt.totalQuestions} أسئلة.',
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          ...quiz.questions.map((q) => _buildQuizQuestionItem(q)),
          const SizedBox(height: 20),
          if (attempt == null)
            FilledButton.icon(
              onPressed: _userAnswers.length < quiz.questions.length ? null : _submitActiveQuiz,
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('تصحيح الإجابات وحفظ النتيجة'),
            )
          else
            OutlinedButton(
              onPressed: () => setState(() => _activeQuiz = null),
              child: const Text('العودة لقائمة الاختبارات'),
            ),
        ],
      ),
    );
  }

  Widget _buildQuizQuestionItem(QuizQuestionEntity q) {
    final isSubmitted = _lastAttempt != null;
    final selected = _userAnswers[q.id];

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 12,
                  child: Text('${q.questionOrder + 1}', style: const TextStyle(fontSize: 11)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    ArabicTextNormalizer.fix(q.questionText),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...q.options.map((opt) {
              final isChosen = selected == opt.optionText;
              Color? tileColor;
              if (isSubmitted) {
                if (opt.isCorrect) {
                  tileColor = Colors.green.shade100;
                } else if (isChosen && !opt.isCorrect) {
                  tileColor = Colors.red.shade100;
                }
              }

              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                decoration: BoxDecoration(
                  color: tileColor,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isChosen ? Colors.deepPurple : Colors.grey.shade300,
                  ),
                ),
                child: RadioListTile<String>(
                  value: opt.optionText,
                  groupValue: selected,
                  title: Text(opt.optionText, style: const TextStyle(fontSize: 13)),
                  dense: true,
                  onChanged: isSubmitted
                      ? null
                      : (val) {
                          if (val != null) setState(() => _userAnswers[q.id] = val);
                        },
                ),
              );
            }),
            if (isSubmitted) ...[
              const Divider(),
              Text(
                ArabicTextNormalizer.fix(q.explanation),
                style: TextStyle(fontSize: 12, color: Colors.indigo.shade900),
              ),
              const SizedBox(height: 4),
              Text(
                'الصفحة المصدر: صفحة ${q.sourcePageNumber}',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade600, fontWeight: FontWeight.bold),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ================= Flashcards Tab =================
  Widget _buildFlashcardsTab() {
    if (_flashcards.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.style_outlined, size: 56, color: Colors.deepPurple),
              const SizedBox(height: 12),
              const Text('لا توجد بطاقات تعليمية بعد', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text('اختر مستنداً من مكتبتك لتوليد بطاقات مراجعة متباعدة تلقائياً.', textAlign: TextAlign.center),
              const SizedBox(height: 16),
              if (_documents.isNotEmpty)
                FilledButton.icon(
                  onPressed: () => _generateFlashcards(_documents.first.id),
                  icon: const Icon(Icons.add),
                  label: Text('توليد بطاقات من "${_documents.first.title}"'),
                ),
            ],
          ),
        ),
      );
    }

    final card = _flashcards[_currentCardIndex];

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('بطاقة ${_currentCardIndex + 1} من ${_flashcards.length}'),
              if (_documents.isNotEmpty)
                TextButton.icon(
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('توليد المزيد'),
                  onPressed: () => _generateFlashcards(_documents.first.id),
                ),
            ],
          ),
          const SizedBox(height: 12),
          // Flip Card Box
          Expanded(
            child: InkWell(
              onTap: () => setState(() => _isCardFlipped = !_isCardFlipped),
              borderRadius: BorderRadius.circular(20),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: _isCardFlipped
                        ? [Colors.teal.shade800, Colors.teal.shade600]
                        : [Colors.deepPurple.shade900, Colors.deepPurple.shade700],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 10, offset: const Offset(0, 4)),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Chip(
                      label: Text(
                        _isCardFlipped ? 'الإجابة والشرح' : 'السؤال والمفهوم',
                        style: const TextStyle(color: Colors.white, fontSize: 11),
                      ),
                      backgroundColor: Colors.white.withValues(alpha: 0.2),
                      side: BorderSide.none,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      ArabicTextNormalizer.fix(_isCardFlipped ? card.backText : card.frontText),
                      style: const TextStyle(color: Colors.white, fontSize: 18, height: 1.5),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'اضغط على البطاقة لقلبها 🔄',
                      style: TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Recall Rating Buttons
          if (_isCardFlipped) ...[
            const Text('مدى تذكرك للمعلومة (نظام التكرار المتباعد):', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildRatingButton(1, 'صعب جداً', Colors.red),
                _buildRatingButton(3, 'متوسط', Colors.amber.shade800),
                _buildRatingButton(5, 'ممتاز وسهل', Colors.green),
              ],
            ),
          ] else
            const Text('اقرأ السؤال وحاول تذكره، ثم اقلب البطاقة للتقييم.', style: TextStyle(color: Colors.grey, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildRatingButton(int rating, String label, Color color) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color),
      ),
      onPressed: () => _rateCard(rating),
      child: Text('$rating ⭐ $label'),
    );
  }

  // ================= Daily Dose Tab =================
  Widget _buildDailyDoseTab() {
    final session = _dailySession;
    if (session == null || session.questions.isEmpty) {
      return const Center(child: Text('لا توجد جرعة دراسية لليوم.'));
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: Colors.amber.shade50,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(Icons.bolt, color: Colors.amber.shade900),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'جلسة اليوم (${session.sessionDate}) — تهدف لتثبيت المعلومات ومراجعة المفاهيم السابقة.',
                    style: TextStyle(fontSize: 12, color: Colors.brown.shade900),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        ...session.questions.map((q) => Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('سؤال ${q.questionOrder + 1}: ${q.questionText}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 8),
                    ...q.options.map((opt) => ListTile(
                          title: Text(opt, style: const TextStyle(fontSize: 13)),
                          leading: const Icon(Icons.circle_outlined, size: 16),
                          dense: true,
                          onTap: () async {
                            await _studyService.completeDailyDoseQuestion(
                              sessionId: session.id,
                              questionId: q.id,
                              userAnswer: opt,
                            );
                            await _loadAllStudyData();
                          },
                        )),
                    const Divider(),
                    Text('التفسير والمصدر: ${q.explanation} (صفحة ${q.sourcePageNumber})',
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade700)),
                  ],
                ),
              ),
            )),
      ],
    );
  }
}
