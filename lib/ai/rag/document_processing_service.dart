import 'dart:io';
import 'package:uuid/uuid.dart';
import '../../core/storage/local_storage_service.dart';
import '../../data/repositories/achievement_repository.dart';
import '../../data/repositories/document_repository.dart';
import '../../domain/contracts/contracts.dart';
import '../../domain/entities/achievement_entity.dart';
import '../../domain/entities/document_entity.dart';
import '../embeddings/local_embedding_service.dart';
import 'local_vector_store.dart';
import 'pdf_page_extractor.dart';
import 'text_chunker.dart';

class DocumentProcessingService implements DocumentProcessingContract {
  final DocumentRepository _docRepo;
  final LocalStorageService _storageService;
  final PdfPageExtractor _extractor;
  final TextChunker _chunker;
  final LocalEmbeddingService _embeddingService;
  final LocalVectorStore _vectorStore;
  final AchievementRepository _achievementRepo;
  final Uuid _uuid = const Uuid();

  DocumentProcessingService({
    DocumentRepository? docRepo,
    LocalStorageService? storageService,
    PdfPageExtractor? extractor,
    TextChunker? chunker,
    LocalEmbeddingService? embeddingService,
    LocalVectorStore? vectorStore,
    AchievementRepository? achievementRepo,
  })  : _docRepo = docRepo ?? DocumentRepository(),
        _storageService = storageService ?? LocalStorageService(),
        _extractor = extractor ?? PdfPageExtractor(),
        _chunker = chunker ?? const TextChunker(),
        _embeddingService = embeddingService ?? LocalEmbeddingService(),
        _vectorStore = vectorStore ?? LocalVectorStore(),
        _achievementRepo = achievementRepo ?? AchievementRepository();

  @override
  Future<DocumentEntity> importDocument(File sourceFile, {String? customTitle}) async {
    final fileName = sourceFile.uri.pathSegments.last;
    final title = customTitle ?? fileName.replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '');
    final docId = _uuid.v4();

    // 1. Save locally to app storage
    final savedFile = await _storageService.saveDocumentLocally(sourceFile, '${docId}_$fileName');
    final checksum = await _storageService.calculateChecksum(savedFile);
    final fileSize = await savedFile.length();

    final doc = DocumentEntity(
      id: docId,
      title: title,
      originalFileName: fileName,
      localPath: savedFile.path,
      fileSize: fileSize,
      checksum: checksum,
      processingStatus: ProcessingStatus.pending,
      createdAt: DateTime.now().toUtc(),
      updatedAt: DateTime.now().toUtc(),
    );

    await _docRepo.insertDocument(doc);
    return doc;
  }

  @override
  Future<void> processDocument(String documentId, {void Function(double progress, String status)? onProgress}) async {
    final doc = await _docRepo.getDocumentById(documentId);
    if (doc == null) return;

    onProgress?.call(0.1, 'جارٍ استخراج الصفحات...');
    final file = File(doc.localPath);
    if (!await file.exists()) {
      await _docRepo.updateDocument(DocumentEntity(
        id: doc.id,
        title: doc.title,
        originalFileName: doc.originalFileName,
        localPath: doc.localPath,
        fileSize: doc.fileSize,
        checksum: doc.checksum,
        processingStatus: ProcessingStatus.failed,
        processingError: 'الملف غير موجود في الذاكرة المحلية.',
        createdAt: doc.createdAt,
        updatedAt: DateTime.now().toUtc(),
      ));
      return;
    }

    // 2. Extraction
    final extraction = await _extractor.extract(file);
    final List<DocumentPageEntity> pageEntities = [];

    for (final ep in extraction.pages) {
      pageEntities.add(DocumentPageEntity(
        id: _uuid.v4(),
        documentId: doc.id,
        pageNumber: ep.pageNumber,
        extractedText: ep.text,
        extractionStatus: ep.isEmptyOrScanned ? 'scanned_or_empty' : 'success',
        createdAt: DateTime.now().toUtc(),
      ));
    }
    await _docRepo.insertPages(pageEntities);

    if (extraction.needsOcr) {
      await _docRepo.updateDocument(DocumentEntity(
        id: doc.id,
        title: doc.title,
        originalFileName: doc.originalFileName,
        localPath: doc.localPath,
        fileSize: doc.fileSize,
        checksum: doc.checksum,
        pageCount: extraction.pageCount,
        language: extraction.language,
        processingStatus: ProcessingStatus.needsOcr,
        processingError: 'الملف ممسوح ضوئياً ويحتوي على صور فقط (يحتاج OCR).',
        needsOcr: true,
        extractedTextAvailable: false,
        createdAt: doc.createdAt,
        updatedAt: DateTime.now().toUtc(),
        lastProcessedAt: DateTime.now().toUtc(),
      ));
      onProgress?.call(1.0, 'الملف يحتاج إلى تقنية التعرف الضوئي (OCR).');
      return;
    }

    onProgress?.call(0.4, 'جارٍ تقسيم المستند إلى مقاطع دلالية...');

    // 3. Chunking
    final pagesMapList = pageEntities.map((p) => {
      'pageNumber': p.pageNumber,
      'pageId': p.id,
      'text': p.extractedText,
    }).toList();

    final chunksData = _chunker.chunkPages(pagesMapList);
    onProgress?.call(0.6, 'جارٍ استخراج المتجهات الدلالية...');

    // 4. Embedding
    final List<DocumentChunkEntity> chunkEntities = [];
    for (int i = 0; i < chunksData.length; i++) {
      final cd = chunksData[i];
      final embedding = await _embeddingService.embedText(cd.content);

      chunkEntities.add(DocumentChunkEntity(
        id: _uuid.v4(),
        documentId: doc.id,
        pageId: cd.pageId,
        chunkIndex: i,
        content: cd.content,
        pageStart: cd.pageStart,
        pageEnd: cd.pageEnd,
        embedding: embedding,
        createdAt: DateTime.now().toUtc(),
      ));
    }

    // 5. Save to Vector Store & DB
    await _vectorStore.saveChunks(chunkEntities);

    // Update document status to completed
    await _docRepo.updateDocument(DocumentEntity(
      id: doc.id,
      title: doc.title,
      originalFileName: doc.originalFileName,
      localPath: doc.localPath,
      fileSize: doc.fileSize,
      checksum: doc.checksum,
      pageCount: extraction.pageCount,
      language: extraction.language,
      processingStatus: ProcessingStatus.completed,
      extractedTextAvailable: true,
      needsOcr: false,
      createdAt: doc.createdAt,
      updatedAt: DateTime.now().toUtc(),
      lastProcessedAt: DateTime.now().toUtc(),
    ));

    // Record Achievement Event
    await _achievementRepo.recordEvent(AchievementEventEntity(
      id: _uuid.v4(),
      eventType: 'knowledgeExplorer',
      referenceId: doc.id,
      eventDetails: 'تم استيراد ومعالجة ملف ${doc.title} بنجاح.',
      createdAt: DateTime.now().toUtc(),
    ));

    onProgress?.call(1.0, 'اكتملت المعالجة بنجاح!');
  }

  @override
  Future<void> deleteDocument(String documentId) async {
    final doc = await _docRepo.getDocumentById(documentId);
    if (doc != null) {
      await _storageService.deleteLocalFile(doc.localPath);
    }
    await _vectorStore.deleteByDocumentId(documentId);
    await _docRepo.deleteDocument(documentId);
  }

  @override
  Future<void> reprocessDocument(String documentId, {void Function(double progress, String status)? onProgress}) async {
    await _vectorStore.deleteByDocumentId(documentId);
    await processDocument(documentId, onProgress: onProgress);
  }
}
