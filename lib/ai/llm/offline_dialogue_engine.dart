import '../../core/utils/arabic_linguistics.dart';
import '../../core/utils/arabic_text_normalizer.dart';
import '../../domain/entities/document_entity.dart';

enum DialogIntent {
  greeting,
  identity,
  gratitude,
  farewell,
  frustration,
  smallTalk,
  clarification,
  exampleRequest,
  summarize,
  followUp,
  documentQuery,
}

class OfflineDialogueEngine {
  static final RegExp _docTagRegex = RegExp(r'\[المستند:[^\]]*\]\s*');

  /// Detects the user's conversational intent in natural Arabic (MSA & dialects).
  static DialogIntent classifyIntent(String input, {bool hasHistory = false}) {
    final norm = ArabicLinguistics.normalize(input)
        .replaceAll(RegExp(r'[؟?!.,،؛:]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (norm.isEmpty) return DialogIntent.smallTalk;

    // 1. Frustration / Criticism / Banter ("هل انت غبي", "ما تفهم", "كلامك ملخبط", "ركز")
    const frustrationPhrases = [
      'غبي', 'تستهبل', 'تستعبط', 'ما تفهم', 'ماتفهم', 'مو فاهم علي',
      'ما عندك سالفه', 'ملخبط', 'خربوطي', 'كلام فاضي', 'وش ذا', 'ايش هذا',
      'مو هذا', 'مش هذا', 'ركز', 'انتبه', 'صحصح', 'وش جاب', 'ليش كذا',
      'تكلم عربي', 'جوابك غلط', 'اجابتك غلط', 'غلطان', 'مخرف', 'ضائع',
    ];
    for (final p in frustrationPhrases) {
      if (norm.contains(p)) {
        return DialogIntent.frustration;
      }
    }

    // 2. Farewell
    const farewellPhrases = [
      'مع السلامه', 'باي', 'وداعا', 'اشوفك بعدين', 'تصبح على خير', 'في امان الله', 'يلا سلام',
    ];
    for (final p in farewellPhrases) {
      if (norm == p || norm.startsWith(p)) {
        return DialogIntent.farewell;
      }
    }

    // 3. Gratitude / Praise
    const gratitudePhrases = [
      'شكرا', 'مشكور', 'يعطيك العافيه', 'جزاك الله', 'تسلم', 'ما قصرت',
      'الله يسعدك', 'ممتاز', 'رهيب', 'كفو', 'احسنت', 'برافو', 'عظيم',
    ];
    for (final p in gratitudePhrases) {
      if (norm == p || norm.startsWith(p) || norm.contains(p)) {
        return DialogIntent.gratitude;
      }
    }

    // 4. Greeting
    const greetingPhrases = [
      'مرحبا', 'اهلا', 'اهلين', 'السلام عليكم', 'وعليكم السلام',
      'صباح الخير', 'مساء الخير', 'هلا', 'حيالله', 'يا هلا', 'سلام',
      'هاي', 'الو',
    ];
    for (final p in greetingPhrases) {
      if (norm == p || norm.startsWith('$p ')) {
        return DialogIntent.greeting;
      }
    }

    // 5. Identity / Capabilities
    if (norm.contains('من انت') ||
        norm.contains('ما هو اسمك') ||
        norm.contains('وش اسمك') ||
        norm.contains('وش تسوي') ||
        norm.contains('ايش تسوي') ||
        norm.contains('كيف تساعدني') ||
        norm.contains('وظيفتك') ||
        norm.contains('تشتغل بدون نت') ||
        norm.contains('اوفلاين')) {
      return DialogIntent.identity;
    }

    // 6. Friendly small talk
    const smallTalkPhrases = [
      'كيف حالك', 'شلونك', 'وش اخبارك', 'شخبارك', 'اخبارك', 'عامل ايه',
      'ازيك', 'موجود', 'تسمعني', 'صاحي', 'تحبني', 'طفشان', 'ملل',
      'ممكن نتكلم', 'ابي اسولف', 'ممكن سؤال', 'عندي سؤال', 'تقدر تساعدني',
    ];
    for (final p in smallTalkPhrases) {
      if (norm.contains(p)) {
        return DialogIntent.smallTalk;
      }
    }
    if (norm == 'تمام' || norm == 'طيب' || norm == 'اوكي' || norm == 'زين' || norm == 'حلو' || norm == 'ماشي') {
      return DialogIntent.smallTalk;
    }

    // 7. Clarification / "ما فهمت"
    const clarificationPhrases = [
      'ما فهمت', 'مافهمت', 'ماني فاهم', 'مو فاهم', 'مش فاهم', 'ما استوعبت',
      'وضح اكثر', 'وضحلي', 'بسطها', 'بشكل ابسط', 'بطريقه اسهل', 'اسهل',
      'اشرح ثاني', 'اعد الشرح', 'عيد الشرح', 'ما وضحت', 'صعب',
    ];
    for (final p in clarificationPhrases) {
      if (norm.contains(p)) {
        return DialogIntent.clarification;
      }
    }

    // 8. Example request
    if (norm.contains('اعطني مثال') ||
        norm.contains('عطني مثال') ||
        norm.contains('هات مثال') ||
        norm.contains('مثل ايش') ||
        norm.contains('مثال عليه') ||
        norm.contains('مثال عليها') ||
        norm == 'مثال' ||
        norm.startsWith('يعني ايش') ||
        norm.startsWith('يعني وش')) {
      return DialogIntent.exampleRequest;
    }

    // 9. Summarization request
    if (norm.startsWith('لخص') ||
        norm.startsWith('تلخيص') ||
        norm == 'الخلاصه' ||
        norm == 'الموجز' ||
        norm.contains('اعطني الزبده') ||
        norm.contains('اهم النقاط') ||
        norm.contains('باختصار')) {
      return DialogIntent.summarize;
    }

    // 10. Context-dependent follow-up (when user refers to previous answer)
    if (hasHistory) {
      const followUpCues = [
        'اشرحها', 'فسرها', 'كمل', 'المزيد', 'تفاصيل اكثر', 'تعمق',
        'وش وظيفتها', 'وش وظيفته', 'وش فايدتها', 'وش فايدته', 'ليش', 'لماذا',
        'كيف يعني', 'وبعدين', 'طيب والباقي',
      ];
      for (final p in followUpCues) {
        if (norm == p || norm.startsWith('$p ') || norm.contains(p)) {
          return DialogIntent.followUp;
        }
      }
      // Very short question without nouns (e.g. "كيف؟", "متى؟")
      if (norm.split(' ').length <= 2 && ArabicLinguistics.expandQuery(input).isEmpty) {
        return DialogIntent.followUp;
      }
    }

    return DialogIntent.documentQuery;
  }

  /// Generates a friendly, context-aware conversational response without hitting RAG when inappropriate.
  static String? handleConversational(
    String userQuery, {
    String? previousAssistantMessage,
    String? previousContext,
    String? lastUserQuestion,
    ExplanationStyle style = ExplanationStyle.simple,
  }) {
    final hasHistory =
        (previousAssistantMessage != null && previousAssistantMessage.trim().isNotEmpty) ||
        (previousContext != null && previousContext.trim().isNotEmpty);

    final intent = classifyIntent(userQuery, hasHistory: hasHistory);

    switch (intent) {
      case DialogIntent.greeting:
        return 'يا هلا ومرحباً بك! 👋\nأنا «سديد»، رفيقك الذكي للدراسة وأعمل معك 100% أوفلاين على جهازك.\n\nتقدر تسألني عن أي درس في ملفاتك، أو تطلب مني أبسط لك فكرة، أو حتى تسولف معي إذا احتجت مساعدة. وش نبدأ فيه اليوم؟';

      case DialogIntent.identity:
        return 'أنا «سديد» 🤖، مساعدك الدراسي المحلي الذي يعمل بالكامل على جهازك بدون إنترنت لحماية خصوصيتك.\n\nأقدر أساعدك في:\n• الإجابة عن أسئلتك من كتبك ومذكراتك الـ PDF مع رقم الصفحة.\n• تبسيط أي فقرة ما فهمتها وشرحها خطوة بخطوة.\n• تلخيص الدروس واستخراج أهم النقاط والأمثلة.';

      case DialogIntent.gratitude:
        return 'العفو يا بطل! 🌟 يسعدني إني قدرت أساعدك.\nلو حاب نكمل على نفس الموضوع أو عندك سؤال جديد في الكتاب، أنا جاهز!';

      case DialogIntent.farewell:
        return 'في أمان الله! 👋 بالتوفيق في دراستك، وأنا موجود هنا متى ما احتجتني.';

      case DialogIntent.frustration:
        final topicNote = (lastUserQuestion != null && lastUserQuestion.trim().isNotEmpty)
            ? '\n\nلاحظت إننا كنا نتكلم عن: «$lastUserQuestion».'
            : '';
        return 'حقك عليّ ولا تزعل! 😅 واضح إني ما فهمت قصدك صح أو إن النص اللي طلع من الملف كان مشوشاً.$topicNote\n\nأنا أعمل محلياً بدون إنترنت، فأحياناً أحتاجك تحدد لي الكلمة المفتاحية أو اسم الدرس بالضبط عشان أركز عليه.\nاكتب لي سؤالك من جديد بكلمات واضحة (مثلاً: «اشرح الخلية» أو «ما هي الشبكة الغذائية؟»)، وأبشر بإجابة مرتبة وواضحة!';

      case DialogIntent.smallTalk:
        final norm = ArabicLinguistics.normalize(userQuery);
        if (norm.contains('حال') || norm.contains('شلون') || norm.contains('اخبار')) {
          return 'الحمد لله بأفضل حال، وجاهز أذاكر معك! 😊 أنت كيف حالك وكيف ماشية دراستك؟\nإذا عندك أي سؤال في الكتاب أو حاب نراجع صفحة معينة، اكتب لي.';
        }
        if (norm.contains('طفشان') || norm.contains('ملل')) {
          return 'لا تشيل هم، المذاكرة تصير أخف لما نقسمها لخطوات صغيرة! 💡\nاختر موضوعاً واحداً من الكتاب وخلنا نبسطه سوا في دقيقتين.';
        }
        return 'أبشر! أنا معك وجاهز اسمعك. 😊 اكتب لي سؤالك أو الموضوع اللي حاب نفهمه سوا.';

      case DialogIntent.clarification:
        final sourceText = (previousContext != null && previousContext.trim().isNotEmpty)
            ? previousContext
            : (previousAssistantMessage ?? '');
        if (sourceText.trim().isNotEmpty) {
          return _simplifyAndRephrase(sourceText, topic: lastUserQuestion);
        }
        return 'ولا يهمك! 😊 اكتب لي المفهوم أو السؤال اللي ما اتضح لك، وراح أشرحه لك بأسلوب بسيط جداً ومباشر.';

      case DialogIntent.exampleRequest:
        final sourceText = (previousContext != null && previousContext.trim().isNotEmpty)
            ? previousContext
            : (previousAssistantMessage ?? '');
        if (sourceText.trim().isNotEmpty) {
          return _extractOrBuildExample(sourceText, topic: lastUserQuestion);
        }
        return 'أكيد! بس قولي عن أي موضوع تبغى المثال (مثلاً: «اعطني مثال على النسيج» أو «مثال على الشبكة الغذائية»)؟';

      case DialogIntent.summarize:
        final sourceText = (previousContext != null && previousContext.trim().isNotEmpty)
            ? previousContext
            : (previousAssistantMessage ?? '');
        if (sourceText.trim().isNotEmpty) {
          return _generateBulletSummary(sourceText);
        }
        return null; // Let RAG search the document if no prior context

      case DialogIntent.followUp:
      case DialogIntent.documentQuery:
        return null; // Handled by RAG pipeline
    }
  }

  /// Synthesizes grounded document answers into clean, question-focused conversational Arabic.
  static String synthesizeGroundedAnswer({
    required String question,
    required String context,
    required List<Map<String, dynamic>> results,
    ExplanationStyle style = ExplanationStyle.simple,
  }) {
    final cleanContext = ArabicTextNormalizer.fix(context)
        .replaceAll(_docTagRegex, '')
        .trim();

    final rawSentences = cleanContext
        .split(RegExp(r'(?<=[.!?؟\n])\s+'))
        .map((s) => s.trim())
        .where((s) => _isReadableSentence(s))
        .toList();

    if (rawSentences.isEmpty) {
      return 'لقيت هذا النص في المستند:\n\n$cleanContext';
    }

    // Rank sentences by relevance to the user's question
    final rankedSentences = _rankSentencesForQuestion(question, rawSentences);
    final topSentences = rankedSentences.take(4).toList();
    final mainIdea = topSentences.first;

    final buffer = StringBuffer();

    switch (style) {
      case ExplanationStyle.simple:
        buffer.writeln('بكل بساطة، بناءً على الكتاب:');
        buffer.writeln(mainIdea);
        if (topSentences.length > 1) {
          buffer.writeln('\nنقاط إضافية مهمة:');
          for (int i = 1; i < topSentences.length; i++) {
            buffer.writeln('• ${topSentences[i]}');
          }
        }
        buffer.writeln('\nلو حاب أبسطها أكثر أو أعطيك مثالاً عليها، قولي! 😊');
        break;

      case ExplanationStyle.stepByStep:
        buffer.writeln('إليك الشرح خطوة بخطوة:');
        for (int i = 0; i < topSentences.length; i++) {
          buffer.writeln('${i + 1}. ${topSentences[i]}');
        }
        break;

      case ExplanationStyle.summarize:
        buffer.writeln('ملخص الفكرة في أهم النقاط:');
        for (final s in topSentences) {
          buffer.writeln('• $s');
        }
        break;

      case ExplanationStyle.beginner:
        buffer.writeln('خلنا نبدأ من الأساس:');
        buffer.writeln(mainIdea);
        if (topSentences.length > 1) {
          buffer.writeln('\n💡 باختصار: ${topSentences[1]}');
        }
        break;

      case ExplanationStyle.realLifeExample:
        buffer.writeln(mainIdea);
        final exampleSentence = _findExampleSentence(rawSentences);
        if (exampleSentence != null && exampleSentence != mainIdea) {
          buffer.writeln('\n🌟 مثال من الدرس:\n$exampleSentence');
        } else if (topSentences.length > 1) {
          buffer.writeln('\n• ${topSentences[1]}');
        }
        break;

      case ExplanationStyle.compare:
        buffer.writeln('أبرز النقاط والمقارنة من المستند:');
        for (final s in topSentences) {
          buffer.writeln('— $s');
        }
        break;
    }

    return buffer.toString().trim();
  }

  static bool _isReadableSentence(String s) {
    if (s.length < 14) return false;
    // Filter out pure page numbers or symbol-heavy noise
    final arabicOrLatin = RegExp(r'[\u0621-\u064AA-Za-z]').allMatches(s).length;
    return arabicOrLatin >= 8 && (arabicOrLatin / s.length) >= 0.45;
  }

  static List<String> _rankSentencesForQuestion(String question, List<String> sentences) {
    final queryTerms = ArabicLinguistics.expandQuery(question);
    final normQ = ArabicLinguistics.normalize(question);
    final isDefinitionQ = normQ.startsWith('ما ') ||
        normQ.startsWith('ماهي') ||
        normQ.startsWith('ماهو') ||
        normQ.contains('عرف') ||
        normQ.contains('معني') ||
        normQ.contains('مفهوم');

    final scored = <MapEntry<String, double>>[];
    for (int i = 0; i < sentences.length; i++) {
      final s = sentences[i];
      double score = 0.0;

      if (queryTerms.isNotEmpty) {
        score += ArabicLinguistics.scoreText(queryTerms, s) * 10.0;
      }

      if (isDefinitionQ) {
        final normS = ArabicLinguistics.normalize(s);
        if (normS.contains(' هي ') ||
            normS.contains(' هو ') ||
            normS.contains('يتكون') ||
            normS.contains('تتكون') ||
            normS.contains('وحده') ||
            normS.contains('يعرف') ||
            normS.contains('عباره عن')) {
          score += 2.0;
        }
      }

      // Slight positional preference for earlier sentences on ties
      score += (sentences.length - i) * 0.01;
      scored.add(MapEntry(s, score));
    }

    scored.sort((a, b) => b.value.compareTo(a.value));
    return scored.map((e) => e.key).toList();
  }

  static String? _findExampleSentence(List<String> sentences) {
    for (final s in sentences) {
      final norm = ArabicLinguistics.normalize(s);
      if (norm.contains('مثال') || norm.contains('مثل ') || norm.contains('كال')) {
        return s;
      }
    }
    return null;
  }

  static String _simplifyAndRephrase(String previousText, {String? topic}) {
    final clean = ArabicTextNormalizer.fix(previousText)
        .replaceAll(_docTagRegex, '')
        .replaceAll(RegExp(r'^(بكل بساطة.*?|بناءً على.*?|إليك الشرح.*?|ملخص الفكرة.*?|أبشر ولا تشيل هم.*?)\n', multiLine: true), '')
        .replaceAll('لو حاب أبسطها أكثر أو أعطيك مثالاً عليها، قولي! 😊', '')
        .replaceAll('إذا كنت تريد مثالاً إضافياً أو جزءاً محدداً لشرحه، فقط اسألني وسأوضحه لك فوراً!', '')
        .replaceAll(RegExp(r'[•—💡🌟🤖👋😊😅]|^[0-9]️⃣\s*|^[0-9]+\.\s*', multiLine: true), '')
        .trim();

    final parts = clean
        .split(RegExp(r'(?<=[.!?؟\n])\s+'))
        .map((s) => s.trim())
        .where((s) => _isReadableSentence(s))
        .toList();

    final buffer = StringBuffer();
    if (topic != null && topic.trim().isNotEmpty) {
      buffer.writeln('ولا يهمك! خلني أبسط لك موضوع «${topic.trim()}» بطريقة أسهل:');
    } else {
      buffer.writeln('ولا يهمك! خلني أوضح الفكرة السابقة بشكل أبسط:');
    }
    buffer.writeln();

    if (parts.length >= 2) {
      buffer.writeln('أولاً: ${parts[0]}');
      buffer.writeln('ثانياً: ${parts[1]}');
      if (parts.length >= 3) {
        buffer.writeln('وباختصار: ${parts[2]}');
      }
    } else if (parts.length == 1) {
      buffer.writeln('الفكرة الأساسية هي:\n${parts.first}');
    } else {
      buffer.writeln(clean);
    }

    buffer.writeln('\nتحب أعطيك مثالاً عليها من الدرس، أو تسأل عن كلمة معينة؟');
    return buffer.toString().trim();
  }

  static String _extractOrBuildExample(String sourceText, {String? topic}) {
    final clean = ArabicTextNormalizer.fix(sourceText)
        .replaceAll(_docTagRegex, '')
        .trim();

    final sentences = clean
        .split(RegExp(r'(?<=[.!?؟\n])\s+'))
        .map((s) => s.trim())
        .where((s) => _isReadableSentence(s))
        .toList();

    final example = _findExampleSentence(sentences);
    if (example != null) {
      return '🌟 هذا مثال واضح ورد في الدرس:\n$example\n\nهل صارت الفكرة أوضح الآن؟';
    }

    if (sentences.isNotEmpty) {
      final topicLabel = (topic != null && topic.trim().isNotEmpty) ? 'عن «$topic»' : 'من النص';
      return 'أقرب توضيح عملي $topicLabel هو:\n• ${sentences.first}\n\nإذا حاب نربطها بجزئية ثانية في الكتاب قولي!';
    }

    return 'اذكر لي اسم المفهوم الذي تريد مثالاً عليه وسأبحث لك عنه في المستند فوراً!';
  }

  static String _generateBulletSummary(String context) {
    final clean = ArabicTextNormalizer.fix(context)
        .replaceAll(_docTagRegex, '')
        .trim();
    final sentences = clean
        .split(RegExp(r'(?<=[.!?؟\n])\s+'))
        .map((s) => s.trim())
        .where((s) => _isReadableSentence(s))
        .take(5)
        .toList();

    if (sentences.isEmpty) {
      return 'خلاصة النص:\n$clean';
    }

    final buffer = StringBuffer('خلاصة أهم النقاط:\n');
    for (final s in sentences) {
      buffer.writeln('• $s');
    }
    return buffer.toString().trim();
  }
}
