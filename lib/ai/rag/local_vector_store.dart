import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import '../../core/utils/arabic_linguistics.dart';
import '../../domain/contracts/contracts.dart';
import '../../domain/entities/document_entity.dart';

class LocalVectorStore implements VectorStoreContract {
  final AppDatabase _dbHelper;
  LocalVectorStore({AppDatabase? dbHelper}) : _dbHelper = dbHelper ?? AppDatabase();

  @override
  Future<void> saveChunks(List<DocumentChunkEntity> chunks) async {
    final db = await _dbHelper.database;
    final batch = db.batch();

    for (final chunk in chunks) {
      batch.insert('document_chunks', chunk.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);

      if (chunk.embedding.isNotEmpty) {
        batch.insert('chunk_embeddings', {
          'chunk_id': chunk.id,
          'document_id': chunk.documentId,
          'embedding_data': jsonEncode(chunk.embedding),
          'dimension': chunk.embedding.length,
          'created_at': DateTime.now().toUtc().toIso8601String(),
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<List<Map<String, dynamic>>> searchSimilar(
    List<double> queryEmbedding, {
    String? queryText,
    int topK = 3,
    double threshold = 0.20,
    List<String>? documentIds,
  }) async {
    final db = await _dbHelper.database;

    final Set<String> expandedQueryTerms = (queryText != null && queryText.trim().isNotEmpty)
        ? ArabicLinguistics.expandQuery(queryText)
        : const {};

    // Fetch chunk embeddings
    String query = 'SELECT ce.chunk_id, ce.document_id, ce.embedding_data, dc.content, dc.page_start, dc.page_end, d.title as doc_title '
        'FROM chunk_embeddings ce '
        'JOIN document_chunks dc ON ce.chunk_id = dc.id '
        'JOIN documents d ON ce.document_id = d.id ';

    List<dynamic> args = [];
    if (documentIds != null && documentIds.isNotEmpty) {
      final placeholders = List.filled(documentIds.length, '?').join(',');
      query += 'WHERE ce.document_id IN ($placeholders) ';
      args.addAll(documentIds);
    }

    final rows = await db.rawQuery(query, args);
    final List<Map<String, dynamic>> scoredChunks = [];

    for (final row in rows) {
      final String rawEmbedding = row['embedding_data'] as String;
      final List<dynamic> parsed = jsonDecode(rawEmbedding);
      final List<double> chunkVector = parsed.map((e) => (e as num).toDouble()).toList();
      final String content = row['content'] as String;

      final vectorSim = _cosineSimilarity(queryEmbedding, chunkVector);
      final lexicalSim = expandedQueryTerms.isNotEmpty
          ? ArabicLinguistics.scoreText(expandedQueryTerms, content)
          : 0.0;

      // Hybrid combination of vector similarity and Arabic synonym/lexical matching
      final hybridScore = expandedQueryTerms.isNotEmpty
          ? (vectorSim * 0.35) + (lexicalSim * 0.65)
          : vectorSim;

      final finalScore = hybridScore > vectorSim ? hybridScore : vectorSim;

      // Require either lexical evidence (or high vector similarity when no lexical terms)
      // to avoid returning unrelated pages from 3-gram hash collisions.
      final bool isRelevant = expandedQueryTerms.isNotEmpty
          ? ((lexicalSim > 0.0 && finalScore >= threshold) || vectorSim >= 0.38)
          : (vectorSim >= 0.35);

      if (isRelevant) {
        scoredChunks.add({
          'chunk_id': row['chunk_id'] as String,
          'document_id': row['document_id'] as String,
          'document_title': row['doc_title'] as String,
          'content': content,
          'page_start': row['page_start'] as int,
          'page_end': row['page_end'] as int,
          'score': finalScore,
        });
      }
    }

    // Sort descending by score
    scoredChunks.sort((a, b) => (b['score'] as double).compareTo(a['score'] as double));

    return scoredChunks.take(topK).toList();
  }

  @override
  Future<void> deleteByDocumentId(String documentId) async {
    final db = await _dbHelper.database;
    await db.delete('chunk_embeddings', where: 'document_id = ?', whereArgs: [documentId]);
    await db.delete('document_chunks', where: 'document_id = ?', whereArgs: [documentId]);
  }

  double _cosineSimilarity(List<double> v1, List<double> v2) {
    if (v1.length != v2.length || v1.isEmpty) return 0.0;
    double dotProduct = 0.0;
    for (int i = 0; i < v1.length; i++) {
      dotProduct += v1[i] * v2[i];
    }
    return dotProduct; // Already normalized
  }
}
