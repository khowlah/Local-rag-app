import 'dart:convert';
import 'dart:math';
import '../../domain/contracts/contracts.dart';

class LocalEmbeddingService implements EmbeddingServiceContract {
  static const int vectorDimension = 384;

  @override
  Future<void> initialize() async {
    // Ready immediately
  }

  @override
  Future<List<double>> embedText(String text) async {
    final clean = text.trim().toLowerCase();
    final vector = List<double>.filled(vectorDimension, 0.0);

    if (clean.isEmpty) return vector;

    // Tokenize into words and character n-grams (3-grams, 4-grams) for rich morphology
    final words = clean.split(RegExp(r'\s+'));
    for (int wIdx = 0; wIdx < words.length; wIdx++) {
      final word = words[wIdx];
      final weight = 1.0 + (1.0 / (wIdx + 1)); // Positional weighting

      // Word hash projection
      final wHash = _hashString(word);
      final idx1 = (wHash.abs()) % vectorDimension;
      final sign1 = (wHash % 2 == 0) ? 1.0 : -1.0;
      vector[idx1] += sign1 * weight;

      // Character n-grams for Arabic & English subwords
      if (word.length >= 3) {
        for (int i = 0; i <= word.length - 3; i++) {
          final gram = word.substring(i, i + 3);
          final gHash = _hashString(gram);
          final idx2 = (gHash.abs()) % vectorDimension;
          final sign2 = (gHash % 2 == 0) ? 0.7 : -0.7;
          vector[idx2] += sign2 * 0.5;
        }
      }
    }

    // L2 Normalize the vector so dot product equals cosine similarity
    double norm = 0.0;
    for (int i = 0; i < vectorDimension; i++) {
      norm += vector[i] * vector[i];
    }
    norm = sqrt(norm);

    if (norm > 0) {
      for (int i = 0; i < vectorDimension; i++) {
        vector[i] /= norm;
      }
    }

    return vector;
  }

  @override
  Future<List<List<double>>> embedBatch(List<String> texts) async {
    final List<List<double>> results = [];
    for (final text in texts) {
      results.add(await embedText(text));
    }
    return results;
  }

  int _hashString(String str) {
    int hash = 5381;
    final bytes = utf8.encode(str);
    for (final b in bytes) {
      hash = ((hash << 5) + hash) + b;
    }
    return hash;
  }
}
