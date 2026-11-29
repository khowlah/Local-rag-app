import 'dart:convert';
import 'dart:io';

class ExtractedPage {
  final int pageNumber;
  final String text;
  final bool isEmptyOrScanned;

  ExtractedPage({
    required this.pageNumber,
    required this.text,
    required this.isEmptyOrScanned,
  });
}

class PdfExtractionResult {
  final List<ExtractedPage> pages;
  final int pageCount;
  final bool needsOcr;
  final String language;

  PdfExtractionResult({
    required this.pages,
    required this.pageCount,
    required this.needsOcr,
    required this.language,
  });
}

class PdfPageExtractor {
  Future<PdfExtractionResult> extract(File pdfFile) async {
    final bytes = await pdfFile.readAsBytes();
    final List<ExtractedPage> pages = [];

    try {
      // Decode content as latin1 to preserve raw byte sequences for stream parsing
      final rawPdf = latin1.decode(bytes);

      // Find all page objects in PDF
      final pageMatches = RegExp(r'/Type\s*/Page\b').allMatches(rawPdf);
      int estimatedPageCount = pageMatches.length;
      if (estimatedPageCount == 0) estimatedPageCount = 1;

      // Extract text streams: Search for text within stream blocks (between 'stream' and 'endstream')
      final streamRegex = RegExp(r'stream[\r\n]+(.*?)[\r\n]+endstream', dotAll: true);
      final streamMatches = streamRegex.allMatches(rawPdf).toList();

      final List<String> extractedPageTexts = [];
      String currentBuffer = '';

      for (final match in streamMatches) {
        final streamData = match.group(1) ?? '';
        final uncompressed = _tryDecompressStream(streamData);
        final pageText = _extractTextFromContentStream(uncompressed.isNotEmpty ? uncompressed : streamData);

        if (pageText.trim().isNotEmpty) {
          currentBuffer += (currentBuffer.isEmpty ? '' : '\n') + pageText.trim();
        }

        // Divide streams into pages or detect form feed
        if (currentBuffer.length > 300 || match == streamMatches.last) {
          extractedPageTexts.add(currentBuffer);
          currentBuffer = '';
        }
      }

      // If streams didn't yield text, try regex for standard PDF string literal text: (text) Tj or [(text)] TJ
      if (extractedPageTexts.isEmpty) {
        final directText = _extractDirectStrings(rawPdf);
        if (directText.isNotEmpty) {
          extractedPageTexts.add(directText);
        }
      }

      final int actualPageCount = extractedPageTexts.isNotEmpty
          ? (estimatedPageCount > extractedPageTexts.length ? estimatedPageCount : extractedPageTexts.length)
          : estimatedPageCount;

      int totalTextLength = 0;
      for (int i = 0; i < actualPageCount; i++) {
        final text = i < extractedPageTexts.length ? extractedPageTexts[i] : '';
        totalTextLength += text.trim().length;
        pages.add(ExtractedPage(
          pageNumber: i + 1,
          text: text,
          isEmptyOrScanned: text.trim().length < 15,
        ));
      }

      // If extracted text across the whole file is negligible, flag as needs OCR
      final bool needsOcr = totalTextLength < 30;
      final bool hasArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(pages.map((p) => p.text).join(' '));

      return PdfExtractionResult(
        pages: pages,
        pageCount: actualPageCount,
        needsOcr: needsOcr,
        language: hasArabic ? 'ar' : 'en',
      );
    } catch (e) {
      // Fallback
      pages.add(ExtractedPage(pageNumber: 1, text: '', isEmptyOrScanned: true));
      return PdfExtractionResult(
        pages: pages,
        pageCount: 1,
        needsOcr: true,
        language: 'ar',
      );
    }
  }

  String _tryDecompressStream(String raw) {
    try {
      final bytes = latin1.encode(raw);
      final decompressed = zlib.decode(bytes);
      return utf8.decode(decompressed, allowMalformed: true);
    } catch (_) {
      return '';
    }
  }

  String _extractTextFromContentStream(String content) {
    final StringBuffer sb = StringBuffer();

    // Look for BT ... ET (Begin Text ... End Text)
    final btEtRegex = RegExp(r'BT(.*?)ET', dotAll: true);
    for (final block in btEtRegex.allMatches(content)) {
      final blockText = block.group(1) ?? '';

      // Match string literals (some text) Tj
      final tjRegex = RegExp(r'\((.*?)\)\s*Tj');
      for (final m in tjRegex.allMatches(blockText)) {
        sb.writeln(_unescapePdfString(m.group(1) ?? ''));
      }

      // Match array strings [(some) (text)] TJ
      final arrayRegex = RegExp(r'\[(.*?)\]\s*TJ', dotAll: true);
      for (final m in arrayRegex.allMatches(blockText)) {
        final arrayContent = m.group(1) ?? '';
        final innerStrings = RegExp(r'\((.*?)\)').allMatches(arrayContent);
        final parts = innerStrings.map((s) => _unescapePdfString(s.group(1) ?? '')).join(' ');
        if (parts.trim().isNotEmpty) {
          sb.writeln(parts);
        }
      }
    }

    return sb.toString();
  }

  String _extractDirectStrings(String raw) {
    final sb = StringBuffer();
    final tjRegex = RegExp(r"\(([\u0600-\u06FFa-zA-Z0-9\s.,!?؟]{4,})\)\s*(?:Tj|'|\x22)");
    for (final m in tjRegex.allMatches(raw)) {
      sb.writeln(_unescapePdfString(m.group(1) ?? ''));
    }
    return sb.toString();
  }

  String _unescapePdfString(String input) {
    return input
        .replaceAll(r'\(', '(')
        .replaceAll(r'\)', ')')
        .replaceAll(r'\\', r'\')
        .replaceAll(r'\n', '\n')
        .replaceAll(r'\r', '')
        .replaceAll(r'\t', ' ');
  }
}
