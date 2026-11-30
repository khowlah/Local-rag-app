import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../core/utils/arabic_text_normalizer.dart';
import '../../domain/contracts/contracts.dart';
import '../../domain/entities/document_entity.dart';
import 'offline_dialogue_engine.dart';

class LocalLLMService implements LLMServiceContract {
  String? serverUrl; // Optional local/dev server endpoint
  bool _initialized = false;

  LocalLLMService({this.serverUrl});

  @override
  Future<void> initialize() async {
    _initialized = true;
  }

  @override
  Future<bool> isReady() async => _initialized;

  @override
  Future<String> generate({
    required String prompt,
    ExplanationStyle style = ExplanationStyle.simple,
  }) async {
    // 1. Try local dev HTTP endpoint if configured and available
    if (serverUrl != null && serverUrl!.isNotEmpty) {
      try {
        final response = await http
            .post(
              Uri.parse('$serverUrl/ask'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({'question': prompt}),
            )
            .timeout(const Duration(seconds: 4));

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          if (data['answer'] != null && data['answer'].toString().isNotEmpty) {
            return _formatStyle(data['answer'].toString(), style);
          }
        }
      } catch (_) {
        // Fallback to offline generation
      }
    }

    // 2. Offline Deterministic Synthesis Engine
    // Synthesizes grounded answer directly from prompt context
    return _synthesizeOfflineAnswer(prompt, style);
  }

  String _synthesizeOfflineAnswer(String prompt, ExplanationStyle style) {
    // Extract question if present
    final questionMatch = RegExp(r'Question:\s*\n(.*?)(?=\n\nAnswer:|$)', dotAll: true).firstMatch(prompt);
    final question = questionMatch != null ? questionMatch.group(1)?.trim() ?? '' : '';

    // Extract context block from prompt
    final contextMatch = RegExp(r'Context:\s*\n(.*?)(?=\n\nQuestion:|$)', dotAll: true).firstMatch(prompt);
    final rawContext = contextMatch != null ? contextMatch.group(1) ?? '' : prompt;
    final context = ArabicTextNormalizer.fix(rawContext);

    if (context.trim().isEmpty) {
      return 'لم أتمكن من العثور على معلومات كافية في المستند للإجابة عن هذا السؤال بدقة وموثوقية.';
    }

    return OfflineDialogueEngine.synthesizeGroundedAnswer(
      question: question,
      context: context,
      results: const [],
      style: style,
    );
  }

  String _formatStyle(String baseAnswer, ExplanationStyle style) {
    switch (style) {
      case ExplanationStyle.simple:
        return 'بشكل مبسط ومباشر:\n$baseAnswer';
      case ExplanationStyle.beginner:
        return 'شرح للمبتدئين:\n$baseAnswer\n\n💡 فكرة توضيحية: المفهوم هنا يشبه القواعد الأساسية التي يُبنى عليها الموضوع خطوة بخطوة.';
      case ExplanationStyle.realLifeExample:
        return '$baseAnswer\n\n🌟 مثال واقعي: لتخيل ذلك، فكر فيه كترتيب الأوراق في ملف منظم، حيث تجد كل معلومة في موضعها المناسب عند الحاجة.';
      case ExplanationStyle.stepByStep:
        final parts = baseAnswer.split(RegExp(r'[,،.؛]')).where((p) => p.trim().length > 5).toList();
        if (parts.length >= 2) {
          final buffer = StringBuffer('الشرح خطوة بخطوة:\n');
          for (int i = 0; i < parts.length; i++) {
            buffer.writeln('${i + 1}. ${parts[i].trim()}');
          }
          return buffer.toString().trim();
        }
        return 'الخطوات الرئيسية:\n1. ${baseAnswer.trim()}';
      case ExplanationStyle.summarize:
        return 'ملخص الفكرة المستفادة:\n• ${baseAnswer.trim()}';
      case ExplanationStyle.compare:
        return 'مقارنة وتحليل من المستند:\n$baseAnswer\n\n(يظهر من النص ترابط المفاهيم المذكورة أعلاه في تحقيق الهدف التعليمي).';
    }
  }
}
