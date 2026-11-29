import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:rag_pdf_app/ai/embeddings/local_embedding_service.dart';

void main() {
  group('LocalEmbeddingService Tests', () {
    final service = LocalEmbeddingService();

    test('Generates 384-dimensional normalized vector', () async {
      final vector = await service.embedText('الذكاء الاصطناعي والمستندات الدراسية');

      expect(vector.length, equals(384));

      // Check L2 normalization (sum of squares should be ~ 1.0)
      double norm = 0.0;
      for (final v in vector) {
        norm += v * v;
      }
      expect(sqrt(norm), closeTo(1.0, 0.01));
    });

    test('Identical texts produce cosine similarity of 1.0', () async {
      final v1 = await service.embedText('كتاب الفيزياء الحديثة');
      final v2 = await service.embedText('كتاب الفيزياء الحديثة');

      double dotProduct = 0.0;
      for (int i = 0; i < 384; i++) {
        dotProduct += v1[i] * v2[i];
      }

      expect(dotProduct, closeTo(1.0, 0.001));
    });

    test('Different texts produce lower cosine similarity than identical texts', () async {
      final v1 = await service.embedText('مفهوم الاحتمالات والإحصاء في الرياضيات');
      final v2 = await service.embedText('مفهوم الاحتمالات والإحصاء في الرياضيات التطبيقية');
      final v3 = await service.embedText('تاريخ العمارة في العصور الوسطى الأوروبية');

      double dotSim12 = 0.0;
      double dotSim13 = 0.0;
      for (int i = 0; i < 384; i++) {
        dotSim12 += v1[i] * v2[i];
        dotSim13 += v1[i] * v3[i];
      }

      expect(dotSim12 > dotSim13, isTrue);
    });
  });
}
