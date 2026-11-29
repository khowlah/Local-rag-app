import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'app_settings_service.dart';

/// وحدة تحكم مشتركة لإدارة خادم FastAPI ورفع ملفات PDF والاستعلام عنها عبر التطبيق.
class RagBackendController extends ChangeNotifier {
  final AppSettingsService _settingsService;

  RagBackendController({AppSettingsService? settingsService})
      : _settingsService = settingsService ?? AppSettingsService();

  Process? _backendProcess;
  bool _disposed = false;
  bool _initialized = false;

  // حالة الخادم
  bool backendReady = false;
  bool isCheckingConnection = false;
  String baseUrl = AppSettingsService.defaultBackendUrl;

  // حالة ملف PDF
  File? selectedPdf;
  String? selectedFileName;
  bool isUploading = false;
  bool pdfUploaded = false;
  List<UploadedFileRecord> recentFiles = [];
  int totalQuestionsAsked = 0;

  // سجل المحادثة للمستند النشط
  List<ChatMessageItem> messages = [];

  // حالة الإجابة الأخيرة
  String answer = '';
  double similarity = 0.0;
  bool validated = false;
  bool isLoading = false;
  String? errorMessage;

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  Future<void> initAndStart({bool isArabic = true}) async {
    if (_initialized) return;
    _initialized = true;

    baseUrl = await _settingsService.getBackendUrl();
    recentFiles = await _settingsService.getUploadedFiles();
    totalQuestionsAsked = await _settingsService.getTotalQuestionsCount();
    _notify();
    await startBackend(isArabic: isArabic);
  }

  Future<void> refreshRecentFiles() async {
    recentFiles = await _settingsService.getUploadedFiles();
    _notify();
  }

  /// تفعيل ملف محفوظ سابقاً عند النقر عليه في الرئيسية أو المكتبة.
  Future<void> activateFile(
    UploadedFileRecord record, {
    bool isArabic = true,
  }) async {
    errorMessage = null;
    selectedFileName = record.name;
    messages = await _settingsService.getChatHistory(record.name);

    if (record.localPath.isNotEmpty) {
      final file = File(record.localPath);
      if (await file.exists()) {
        selectedPdf = file;
        if (backendReady && !pdfUploaded) {
          await uploadPdf(isArabic: isArabic);
          return;
        }
      }
    }
    _notify();
  }

  Future<void> startBackend({bool isArabic = true}) async {
    // إذا كان الخادم يعمل مسبقاً على العنوان المحدد لا نعيد تشغيله
    try {
      final probe = await http
          .get(Uri.parse('$baseUrl/status'))
          .timeout(const Duration(seconds: 1));
      if (probe.statusCode == 200) {
        backendReady = true;
        errorMessage = null;
        _notify();
        return;
      }
    } catch (_) {}

    if (kIsWeb || !Platform.isWindows) {
      debugPrint(
        'Backend auto-start is currently enabled for Windows Desktop only. '
        'Start uvicorn manually or connect via Settings.',
      );
      await waitForBackend(isArabic: isArabic);
      return;
    }

    try {
      debugPrint('Starting FastAPI backend...');

      final backendDirectory = _resolveBackendDirectory();
      if (backendDirectory == null || !await backendDirectory.exists()) {
        throw Exception(
          isArabic
              ? 'مجلد الخادم غير موجود (bac/rag-prototype).'
              : 'Backend folder was not found (bac/rag-prototype).',
        );
      }

      final venvPython =
          '${backendDirectory.path}'
          '${Platform.pathSeparator}.venv'
          '${Platform.pathSeparator}Scripts'
          '${Platform.pathSeparator}python.exe';

      final pythonExecutable =
          await File(venvPython).exists() ? venvPython : 'python';

      if (pythonExecutable == 'python') {
        debugPrint(
          'Warning: .venv not found at $venvPython, falling back to system python.',
        );
      }

      debugPrint('Backend directory: ${backendDirectory.path}');
      debugPrint('Python executable: $pythonExecutable');

      _backendProcess = await Process.start(
        pythonExecutable,
        [
          '-m',
          'uvicorn',
          'api:app',
          '--host',
          '0.0.0.0',
          '--port',
          '8000',
        ],
        workingDirectory: backendDirectory.path,
        runInShell: false,
      );

      debugPrint('FastAPI process started.');

      _backendProcess!.stdout.transform(utf8.decoder).listen((data) {
        debugPrint('BACKEND: $data');
      });

      _backendProcess!.stderr.transform(utf8.decoder).listen((data) {
        debugPrint('BACKEND ERROR: $data');
      });

      _backendProcess!.exitCode.then((code) {
        debugPrint('FastAPI process exited with code: $code');
        if (_disposed) return;

        backendReady = false;
        if (code != 0) {
          errorMessage = isArabic
              ? 'توقف خادم الذكاء الاصطناعي بشكل غير متوقع.\nرمز الخروج: $code'
              : 'RAG server stopped unexpectedly.\nExit code: $code';
        }
        _notify();
      });

      debugPrint('Waiting for FastAPI to become ready...');
      await waitForBackend(isArabic: isArabic);
    } catch (e) {
      debugPrint('Failed to start FastAPI backend: $e');
      backendReady = false;
      errorMessage = isArabic
          ? 'تعذر تشغيل خادم الذكاء الاصطناعي.\n$e'
          : 'Could not start the RAG server.\n$e';
      _notify();
    }
  }

  Future<void> waitForBackend({bool isArabic = true}) async {
    const int maxAttempts = 60;
    isCheckingConnection = true;
    _notify();

    for (int attempt = 1; attempt <= maxAttempts; attempt++) {
      if (_disposed) return;
      try {
        debugPrint('Checking backend... $attempt/$maxAttempts');

        final response = await http
            .get(Uri.parse('$baseUrl/status'))
            .timeout(const Duration(seconds: 2));

        if (response.statusCode == 200) {
          debugPrint('FastAPI is READY!');
          backendReady = true;
          isCheckingConnection = false;
          errorMessage = null;
          _notify();
          return;
        }
      } catch (_) {
        debugPrint('Backend not ready yet...');
      }

      await Future.delayed(const Duration(seconds: 1));
    }

    backendReady = false;
    isCheckingConnection = false;
    errorMessage = isArabic
        ? 'لم يستجب خادم الذكاء الاصطناعي في الوقت المحدد.\nتأكد من عنوان السيرفر والاتصال.'
        : 'RAG server did not become ready.\nPlease check the backend URL and connection.';
    _notify();
  }

  /// فحص فوري للاتصال بعنوان خادم محدد (يستخدم من الإعدادات).
  Future<bool> connectToUrl(String newUrl, {bool isArabic = true}) async {
    final trimmed = newUrl.trim();
    if (trimmed.isNotEmpty) {
      baseUrl = trimmed;
      await _settingsService.setBackendUrl(trimmed);
    }

    backendReady = false;
    isCheckingConnection = true;
    errorMessage = null;
    _notify();

    try {
      final response = await http
          .get(Uri.parse('$baseUrl/status'))
          .timeout(const Duration(seconds: 3));

      if (response.statusCode == 200) {
        backendReady = true;
        errorMessage = null;
        return true;
      }
      backendReady = false;
      errorMessage = isArabic
          ? 'تعذر الاتصال بالخادم (رمز ${response.statusCode}).'
          : 'Server returned status ${response.statusCode}.';
      return false;
    } catch (e) {
      backendReady = false;
      errorMessage = isArabic
          ? 'تعذر الاتصال بالخادم على العنوان:\n$baseUrl'
          : 'Could not reach server at:\n$baseUrl';
      return false;
    } finally {
      isCheckingConnection = false;
      _notify();
    }
  }

  Future<bool> pickPdf({bool isArabic = true}) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (result == null || result.files.isEmpty) return false;

      final path = result.files.single.path;
      if (path == null) {
        errorMessage = isArabic
            ? 'تعذر الوصول إلى الملف المحدد.'
            : 'Could not access the selected file.';
        _notify();
        return false;
      }

      selectedPdf = File(path);
      selectedFileName = result.files.single.name;
      pdfUploaded = false;
      answer = '';
      similarity = 0.0;
      validated = false;
      errorMessage = null;
      messages = await _settingsService.getChatHistory(selectedFileName!);
      _notify();
      return true;
    } catch (e) {
      errorMessage = isArabic
          ? 'تعذر اختيار ملف PDF.\n$e'
          : 'Could not select the PDF.\n$e';
      _notify();
      return false;
    }
  }

  /// اختيار ورفع الملف مباشرة (يستخدم من زر رفع ملف في الصفحة الرئيسية).
  Future<String?> pickAndUploadPdf({bool isArabic = true}) async {
    final picked = await pickPdf(isArabic: isArabic);
    if (!picked) return null;
    return uploadPdf(isArabic: isArabic);
  }

  Future<String?> uploadPdf({bool isArabic = true}) async {
    if (!backendReady) {
      errorMessage = isArabic
          ? 'خادم الذكاء الاصطناعي غير جاهز بعد. يرجى الانتظار.'
          : 'RAG server is not ready yet. Please wait.';
      _notify();
      return null;
    }

    if (selectedPdf == null) {
      errorMessage = isArabic
          ? 'يرجى اختيار ملف PDF أولاً.'
          : 'Please choose a PDF first.';
      _notify();
      return null;
    }

    isUploading = true;
    errorMessage = null;
    pdfUploaded = false;
    _notify();

    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/upload'),
      );

      request.files.add(
        await http.MultipartFile.fromPath(
          'file',
          selectedPdf!.path,
          filename: selectedFileName,
        ),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        pdfUploaded = true;
        errorMessage = null;

        final fileSize = await selectedPdf!.length();
        final chunksCount = (data['chunks'] as num?)?.toInt() ?? 0;
        await _settingsService.recordUploadedFile(
          filename: selectedFileName ?? 'document.pdf',
          localPath: selectedPdf!.path,
          sizeBytes: fileSize,
          chunks: chunksCount,
        );
        recentFiles = await _settingsService.getUploadedFiles();

        _notify();
        return isArabic
            ? 'تم رفع وتحليل المستند بنجاح! ($chunksCount مقطع دلالي)'
            : 'PDF uploaded successfully. $chunksCount chunks created.';
      } else {
        String message;
        try {
          final data = jsonDecode(response.body);
          message = data['detail'] ??
              (isArabic ? 'فشل رفع الملف.' : 'Upload failed.');
        } catch (_) {
          message = isArabic
              ? 'فشل رفع الملف: رمز ${response.statusCode}'
              : 'Upload failed: ${response.statusCode}';
        }
        errorMessage = message;
        return null;
      }
    } catch (e) {
      errorMessage = isArabic
          ? 'تعذر الاتصال بخادم الذكاء الاصطناعي.\n$e'
          : 'Could not connect to the RAG server.\n$e';
      return null;
    } finally {
      isUploading = false;
      _notify();
    }
  }

  Future<void> askQuestion(String rawQuestion, {bool isArabic = true}) async {
    final question = rawQuestion.trim();

    if (question.isEmpty) {
      errorMessage =
          isArabic ? 'يرجى كتابة سؤال أولاً.' : 'Please enter a question.';
      _notify();
      return;
    }

    if (!backendReady) {
      errorMessage = isArabic
          ? 'خادم الذكاء الاصطناعي غير جاهز بعد.'
          : 'RAG server is not ready yet.';
      _notify();
      return;
    }

    if (!pdfUploaded) {
      errorMessage = isArabic
          ? 'يرجى رفع وتحليل ملف PDF أولاً.'
          : 'Please upload a PDF first.';
      _notify();
      return;
    }

    isLoading = true;
    errorMessage = null;
    answer = '';
    similarity = 0.0;
    validated = false;

    final userMsg = ChatMessageItem(
      text: question,
      isUser: true,
      timestamp: DateTime.now(),
    );
    messages = [...messages, userMsg];
    _notify();

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/ask'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'question': question}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        answer = data['answer'] ?? '';
        similarity = (data['similarity'] ?? 0.0).toDouble();
        validated = data['validated'] ?? false;

        final botMsg = ChatMessageItem(
          text: answer,
          isUser: false,
          similarity: similarity,
          validated: validated,
          timestamp: DateTime.now(),
        );
        messages = [...messages, botMsg];

        if (selectedFileName != null) {
          await _settingsService.saveChatHistory(selectedFileName!, messages);
          await _settingsService.incrementFileProgress(selectedFileName!);
          recentFiles = await _settingsService.getUploadedFiles();
        }
        totalQuestionsAsked = await _settingsService.incrementQuestionsCount();
      } else {
        errorMessage = isArabic
            ? 'خطأ من الخادم: ${response.statusCode}\n${response.body}'
            : 'Server error: ${response.statusCode}\n${response.body}';
      }
    } catch (e) {
      errorMessage = isArabic
          ? 'تعذر الاتصال بخادم الذكاء الاصطناعي.\n$e'
          : 'Could not connect to the RAG server.\n$e';
    } finally {
      isLoading = false;
      _notify();
    }
  }

  /// حذف ملف محفوظ من المكتبة وسجل محادثته.
  Future<void> deleteFile(String filename) async {
    await _settingsService.deleteUploadedFile(filename);
    recentFiles = await _settingsService.getUploadedFiles();

    if (selectedFileName == filename) {
      selectedPdf = null;
      selectedFileName = null;
      pdfUploaded = false;
      messages = [];
      answer = '';
      similarity = 0.0;
      validated = false;
    }
    _notify();
  }

  void clearLocalDocumentState() {
    selectedPdf = null;
    selectedFileName = null;
    pdfUploaded = false;
    recentFiles = [];
    totalQuestionsAsked = 0;
    messages = [];
    answer = '';
    similarity = 0.0;
    validated = false;
    errorMessage = null;
    _notify();
  }

  Directory? _resolveBackendDirectory() {
    var current = Directory.current;
    for (var i = 0; i < 6; i++) {
      final candidate = Directory(
        '${current.path}${Platform.pathSeparator}bac${Platform.pathSeparator}rag-prototype',
      );
      if (candidate.existsSync()) {
        return candidate;
      }
      final parent = current.parent;
      if (parent.path == current.path) break;
      current = parent;
    }
    return null;
  }

  @override
  void dispose() {
    _disposed = true;
    _backendProcess?.kill();
    super.dispose();
  }
}
