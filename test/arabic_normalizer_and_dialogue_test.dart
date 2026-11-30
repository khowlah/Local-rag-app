import 'package:flutter_test/flutter_test.dart';
import 'package:rag_pdf_app/ai/llm/offline_dialogue_engine.dart';
import 'package:rag_pdf_app/core/utils/arabic_linguistics.dart';
import 'package:rag_pdf_app/core/utils/arabic_text_normalizer.dart';
import 'package:rag_pdf_app/domain/entities/document_entity.dart';

void main() {
  group('ArabicTextNormalizer Tests', () {
    test('Fixes visually reversed Arabic lines and presentation forms', () {
      const reversed = 'ةزهجأا نم ىلع يف بتكلا';
      final fixed = ArabicTextNormalizer.fix(reversed);
      expect(fixed, contains('في'));
      expect(fixed, contains('على'));
      expect(fixed, contains('من'));
    });

    test('Fixes swapped Lam-Alef ligatures and tatweel', () {
      const broken = 'اإلنســان و األعضــاء و اآلن عىل إىل';
      final fixed = ArabicTextNormalizer.fix(broken);
      expect(fixed, equals('الإنسان و الأعضاء و الآن على إلى'));
    });

    test('Is idempotent on normal Arabic, bullets, and keycap emojis', () {
      const normal = '1️⃣ الخلية هي وحدة البناء الأساسية في جسم الإنسان.\n'
          '• تتكون الأنسجة من خلايا متشابهة.\n'
          '3️⃣ تعمل الأعضاء معاً في أجهزة الجسم.';
      final once = ArabicTextNormalizer.fix(normal);
      final twice = ArabicTextNormalizer.fix(once);
      expect(once, equals(normal));
      expect(twice, equals(once));
      expect(once.contains('⃣️3'), isFalse);
    });
  });

  group('OfflineDialogueEngine Tests', () {
    test('Handles frustration/banter like "هل انت غبي" without hitting RAG', () {
      final intent = OfflineDialogueEngine.classifyIntent('هل انت غبي');
      expect(intent, equals(DialogIntent.frustration));

      final reply = OfflineDialogueEngine.handleConversational(
        'هل انت غبي',
        lastUserQuestion: 'ما هي الخلية',
      );
      expect(reply, isNotNull);
      expect(reply, contains('ما هي الخلية'));
    });

    test('Handles small talk and greetings warmly', () {
      expect(OfflineDialogueEngine.classifyIntent('كيف حالك؟'), equals(DialogIntent.smallTalk));
      final reply = OfflineDialogueEngine.handleConversational('كيف حالك؟');
      expect(reply, isNotNull);
      expect(reply!.isNotEmpty, isTrue);
    });

    test('Simplifies previous context cleanly on "مافهمت"', () {
      final reply = OfflineDialogueEngine.handleConversational(
        'مافهمت',
        lastUserQuestion: 'ما هي الخلية؟',
        previousContext: '[المستند: العلوم - صفحة: 138]\nالخلية هي أصغر وحدة في المخلوق الحي. تنتظم الخلايا المتشابهة معاً لتكوين الأنسجة.',
      );
      expect(reply, isNotNull);
      expect(reply, contains('أولاً:'));
      expect(reply, isNot(contains('[المستند:')));
    });

    test('Ranks definition sentences first in synthesizeGroundedAnswer', () {
      final answer = OfflineDialogueEngine.synthesizeGroundedAnswer(
        question: 'ما هي الخلية؟',
        context: '[المستند: العلوم - صفحة: 138]\n'
            'نرى في الحديقة عصافير كثيرة.\n'
            'الخلية هي وحدة البناء الأساسية في جسم المخلوق الحي.\n'
            'تنتظم الخلايا المتشابهة في أنسجة.',
        results: const [],
        style: ExplanationStyle.simple,
      );
      expect(answer, isNot(contains('[المستند:')));
      expect(answer, contains('الخلية هي وحدة البناء الأساسية'));
    });
  });

  group('ArabicLinguistics Stop-Word Tests', () {
    test('Returns empty expansion for pure stop-word queries like "هل انت"', () {
      final terms = ArabicLinguistics.expandQuery('هل انت');
      expect(terms, isEmpty);
    });

    test('Expands content words properly', () {
      final terms = ArabicLinguistics.expandQuery('ما هي الخلية؟');
      expect(terms, isNotEmpty);
      expect(terms.any((t) => t.contains('خلي')), isTrue);
    });
  });
}
