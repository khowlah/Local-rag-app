import '../../core/utils/arabic_text_normalizer.dart';

class ChunkData {
  final String content;
  final int pageStart;
  final int pageEnd;
  final String? pageId;

  ChunkData({
    required this.content,
    required this.pageStart,
    required this.pageEnd,
    this.pageId,
  });
}

class TextChunker {
  final int chunkSize;
  final int chunkOverlap;

  const TextChunker({
    this.chunkSize = 500,
    this.chunkOverlap = 100,
  });

  /// Chunks text page-by-page to guarantee 100% accurate page attribution
  List<ChunkData> chunkPages(List<Map<String, dynamic>> pages) {
    final List<ChunkData> allChunks = [];

    for (final page in pages) {
      final int pageNumber = page['pageNumber'] as int;
      final String pageId = page['pageId'] as String;
      final String text = ArabicTextNormalizer.fix((page['text'] as String).trim());

      if (text.isEmpty) continue;

      // If page text is within chunk size, keep it as one coherent chunk
      if (text.length <= chunkSize) {
        allChunks.add(ChunkData(
          content: text,
          pageStart: pageNumber,
          pageEnd: pageNumber,
          pageId: pageId,
        ));
        continue;
      }

      // Break page into paragraphs or sentences
      final segments = _splitIntoSegments(text);
      String currentChunk = '';

      for (final segment in segments) {
        if ((currentChunk.length + segment.length) > chunkSize && currentChunk.isNotEmpty) {
          allChunks.add(ChunkData(
            content: currentChunk.trim(),
            pageStart: pageNumber,
            pageEnd: pageNumber,
            pageId: pageId,
          ));

          // Overlap: keep the last portion
          if (currentChunk.length > chunkOverlap) {
            currentChunk = currentChunk.substring(currentChunk.length - chunkOverlap);
          }
        }
        currentChunk += (currentChunk.isEmpty ? '' : ' ') + segment;
      }

      if (currentChunk.trim().isNotEmpty) {
        allChunks.add(ChunkData(
          content: currentChunk.trim(),
          pageStart: pageNumber,
          pageEnd: pageNumber,
          pageId: pageId,
        ));
      }
    }

    return allChunks;
  }

  List<String> _splitIntoSegments(String text) {
    // Split by paragraphs first, then by sentence terminators (both Arabic and English)
    final lines = text.split(RegExp(r'\n+'));
    final List<String> segments = [];

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;

      // Split by Arabic and English punctuation: . ! ? ؟
      final sentences = trimmed.split(RegExp(r'(?<=[.!?؟])\s+'));
      for (final s in sentences) {
        final st = s.trim();
        if (st.isNotEmpty) segments.add(st);
      }
    }

    return segments.isNotEmpty ? segments : [text];
  }
}
