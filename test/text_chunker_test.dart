import 'package:flutter_test/flutter_test.dart';
import 'package:rag_pdf_app/ai/rag/text_chunker.dart';

void main() {
  group('TextChunker Tests', () {
    test('Chunks Arabic text and preserves page attribution', () {
      const chunker = TextChunker(chunkSize: 100, chunkOverlap: 20);

      final pages = [
        {
          'pageNumber': 1,
          'pageId': 'p1',
          'text': 'هذا هو المفهوم الأول في الدرس. يحتوي على تفاصيل هامة وشرح دقيق للغاية.',
        },
        {
          'pageNumber': 2,
          'pageId': 'p2',
          'text': 'في الصفحة الثانية نناقش المعادلة الرياضية والنتائج المستخلصة من التجربة العملية.',
        },
      ];

      final chunks = chunker.chunkPages(pages);

      expect(chunks.isNotEmpty, isTrue);
      expect(chunks.first.pageStart, equals(1));
      expect(chunks.first.pageEnd, equals(1));
      expect(chunks.first.content.contains('المفهوم الأول'), isTrue);

      final secondPageChunk = chunks.firstWhere((c) => c.pageStart == 2);
      expect(secondPageChunk.content.contains('الصفحة الثانية'), isTrue);
    });

    test('Handles empty and whitespace pages gracefully', () {
      const chunker = TextChunker();
      final pages = [
        {'pageNumber': 1, 'pageId': 'p1', 'text': '   '},
        {'pageNumber': 2, 'pageId': 'p2', 'text': ''},
      ];

      final chunks = chunker.chunkPages(pages);
      expect(chunks.isEmpty, isTrue);
    });
  });
}
