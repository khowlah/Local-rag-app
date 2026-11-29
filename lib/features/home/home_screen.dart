import 'package:flutter/material.dart';
import '../../data/repositories/document_repository.dart';
import '../../data/repositories/achievement_repository.dart';
import '../../domain/entities/study_entity.dart';
import '../../domain/services/study_service.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onNavigateToLibrary;
  final VoidCallback onNavigateToAssistant;
  final VoidCallback onNavigateToStudy;
  final VoidCallback onNavigateToStickers;

  const HomeScreen({
    super.key,
    required this.onNavigateToLibrary,
    required this.onNavigateToAssistant,
    required this.onNavigateToStudy,
    required this.onNavigateToStickers,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final StudyService _studyService = StudyService();
  final DocumentRepository _docRepo = DocumentRepository();
  final AchievementRepository _achievementRepo = AchievementRepository();

  DailyStudySessionEntity? _dailySession;
  int _docCount = 0;
  int _dueCardsCount = 0;
  int _earnedStickersCount = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    setState(() => _isLoading = true);
    try {
      final session = await _studyService.getOrGenerateDailyDose();
      final docs = await _docRepo.getAllDocuments();
      final dueCards = await _studyService.getDueFlashcards();
      final stickers = await _achievementRepo.getAllStickers();

      setState(() {
        _dailySession = session;
        _docCount = docs.length;
        _dueCardsCount = dueCards.length;
        _earnedStickersCount = stickers.where((s) => s.isEarned).length;
        _isLoading = false;
      });
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('سديد — رفيق دراستك الشخصي'),
        centerTitle: false,
        actions: [
          IconButton(
            tooltip: 'تحديث البيانات',
            icon: const Icon(Icons.refresh),
            onPressed: _loadDashboardData,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadDashboardData,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Welcome Card
            _buildWelcomeCard(),
            const SizedBox(height: 16),

            // Daily Study Dose Card
            _buildDailyDoseCard(),
            const SizedBox(height: 16),

            // Quick Stats Row
            Row(
              children: [
                Expanded(
                  child: _buildMetricCard(
                    title: 'مكتبتي',
                    value: '$_docCount ملف',
                    icon: Icons.picture_as_pdf,
                    color: Colors.indigo,
                    onTap: widget.onNavigateToLibrary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMetricCard(
                    title: 'بطاقات مستحقة',
                    value: '$_dueCardsCount بطاقة',
                    icon: Icons.style,
                    color: Colors.deepPurple,
                    onTap: widget.onNavigateToStudy,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMetricCard(
                    title: 'ملصقاتي',
                    value: '$_earnedStickersCount مكتسب',
                    icon: Icons.emoji_events,
                    color: Colors.amber.shade800,
                    onTap: widget.onNavigateToStickers,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Quick Actions Section
            const Text(
              'الوصول السريع',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Colors.deepPurple,
                child: Icon(Icons.chat_bubble_outline, color: Colors.white),
              ),
              title: const Text('اسأل ملفاتك الدراسية'),
              subtitle: const Text('احصل على إجابات مدعومة بالمصادر وأرقام الصفحات'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              tileColor: Colors.deepPurple.shade50,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              onTap: widget.onNavigateToAssistant,
            ),
            const SizedBox(height: 10),

            ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.teal.shade700,
                child: const Icon(Icons.quiz, color: Colors.white),
              ),
              title: const Text('اختبر نفسك وراجع بذكاء'),
              subtitle: const Text('توليد اختبارات ذكية ومراجعة متباعدة للبطاقات'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              tileColor: Colors.teal.shade50,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              onTap: widget.onNavigateToStudy,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.deepPurple.shade800, Colors.indigo.shade900],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.deepPurple.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.psychology, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'أهلاً بك يا بطل 🎓',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green.shade600,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  '100% محلي بدون إنترنت',
                  style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'سديد يحول ملفاتك ومذكراتك إلى تجربة دراسة تفاعلية بالكامل دون الحاجة لأي اتصال بالإنترنت.',
            style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyDoseCard() {
    final session = _dailySession;
    final isDone = session?.status == 'completed';

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.bolt, color: Colors.amber.shade700, size: 24),
                    const SizedBox(width: 8),
                    const Text(
                      'الجرعة الدراسية اليومية',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                Chip(
                  label: Text(
                    isDone ? 'مكتملة اليوم ✨' : '3 أسئلة سريعة',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isDone ? Colors.green.shade800 : Colors.deepPurple,
                    ),
                  ),
                  backgroundColor: isDone ? Colors.green.shade50 : Colors.deepPurple.shade50,
                  side: BorderSide.none,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              isDone
                  ? 'رائع! أكملت جرعتك اليومية وأجبت عن ${session?.correctAnswers ?? 0} من ${session?.totalQuestions ?? 3} أسئلة بشكل صحيح.'
                  : '3 أسئلة مختارة من ملفاتك لتنشيط ذاكرتك وتثبيت المفاهيم الصعبة.',
              style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: widget.onNavigateToStudy,
                icon: Icon(isDone ? Icons.replay : Icons.play_arrow),
                label: Text(isDone ? 'مراجعة الأسئلة' : 'ابدأ الجرعة اليومية الآن'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
