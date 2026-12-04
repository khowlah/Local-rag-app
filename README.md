<div align="center">

  <img src="assets/branding/banner.svg" alt="Sadeed (سديد) — Offline AI Study Companion Banner" width="100%">

  <br/><br/>

  <img src="assets/branding/sadeed_logo.jpg" alt="Sadeed Official Logo" width="110" style="border-radius: 22px;" />

  <h1>سديد (Sadeed / Sadid) — رفيق دراستك الذكي أوفلاين 100%</h1>
  <p>
    <strong>100% On-Device Arabic &amp; English AI Study Companion • Hybrid Neural RAG Engine • Offline OCR • SM-2 Spaced Repetition</strong><br/>
    <em>منظومة ذكاء اصطناعي محلية متكاملة تعمل بالكامل على الجهاز بدون إنترنت أو خوادم سحابية — تجمع بين Flutter و<code>llama.cpp</code> ونماذج <code>GGUF</code> والبحث الدلالي الهجين والتكرار المتباعد</em>
  </p>

  <p align="center">
    <a href="#-نظرة-عامة--overview"><img src="https://img.shields.io/badge/Flutter-3.x_%7C_Dart_3.11+-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter & Dart" /></a>
    <a href="#-المرحلة-6-الاستدلال-اللغوي-المحلي-gguf-وصمام-الأمان"><img src="https://img.shields.io/badge/Inference-llama.cpp_(llamadart)-7952DE?style=for-the-badge&logo=cplusplus&logoColor=white" alt="llama.cpp via llamadart" /></a>
    <a href="#-المرحلة-2-التضمين-الدلالي-ثنائي-المسار-384-d"><img src="https://img.shields.io/badge/Embeddings-Multilingual--E5--Small_%2B_BM25-FF6F00?style=for-the-badge&logo=huggingface&logoColor=white" alt="Multilingual E5 + BM25" /></a>
    <a href="#-المرحلة-1-استيعاب-المستندات-وإصلاح-العربية-و-ocr"><img src="https://img.shields.io/badge/PDF_%26_OCR-Syncfusion_%2B_PDFium_%2B_Tesseract-266549?style=for-the-badge&logo=adobeacrobatreader&logoColor=white" alt="PDF and Tesseract OCR" /></a>
    <a href="#-قاعدة-البيانات-العلائقية-23-جدولا-ونظام-الدراسة-sm-2"><img src="https://img.shields.io/badge/Storage-SQLite_(23_Tables)-003B57?style=for-the-badge&logo=sqlite&logoColor=white" alt="SQLite 23 Tables" /></a>
    <a href="#-المختبر-البحثي-في-python-bacrag-prototype"><img src="https://img.shields.io/badge/Research_Lab-FastAPI_%2B_PyTorch-009688?style=for-the-badge&logo=fastapi&logoColor=white" alt="FastAPI Lab" /></a>
  </p>

  <p align="center">
    <a href="#-نظرة-عامة--overview">نظرة عامة</a> •
    <a href="#-المعمارية-الهندسية-للمشروع-clean-architecture">المعمارية</a> •
    <a href="#-تشريح-العقل-الذكي-كيف-يفكر-ويجيب-سديد">العقل الذكي</a> •
    <a href="#-حزمة-الأدوات-والتقنيات-tech-stack">الأدوات والتقنيات</a> •
    <a href="#-كتالوج-النماذج-وإدارة-التنزيل-المستأنف">النماذج والتنزيل</a> •
    <a href="#-قاعدة-البيانات-العلائقية-23-جدولا-ونظام-الدراسة-sm-2">قاعدة البيانات وSM-2</a> •
    <a href="#-هيكل-المشروع-الكامل-project-structure">الهيكل</a> •
    <a href="#-التشغيل-والاختبارات-quick-start--verification">التشغيل والاختبارات</a>
  </p>

</div>

---

## 📌 نظرة عامة | Overview

### العربية
**سديد (Sadeed)** هو تطبيق دراسة ذكي ورفيق معرفي يعمل **محلياً بالكامل على الجهاز (100% On-Device & Offline)**، مصمم خصيصاً لتمكين الطلاب والباحثين من فهم ملفات الـ PDF العربية والإنجليزية، ومناقشتها، وتوليد اختبارات وبطاقات مراجعة منها دون أن يغادر أي حرف جهاز المستخدم.

يرتكز المشروع على مبدأين هندسيين صارمين:
1. **خصوصية مطلقة واستقلالية كاملة**: لا يعتمد التطبيق الإنتاجي (`lib/`) على أي API سحابي أو خادم خارجي أثناء الاستخراج أو الفهرسة أو المحادثة؛ فكل من **نموذج التضمين العصبي** و**النموذج اللغوي (GGUF)** و**محرك الـ OCR** و**قاعدة البيانات المتجهية** تعمل محلياً على الجهاز (Android وDesktop). الإنترنت مطلوب فقط — وبشكل اختياري — عند رغبة المستخدم في تنزيل أوزان النماذج من Hugging Face لأول مرة.
2. **معالجة متخصصة للغة العربية**: صُمم خط الأنابيب ليعالج تحديات اللغة العربية في ملفات الـ PDF (النصوص المعكوسة بصرياً، محارف العرض `Presentation Forms-B`، اللام-ألف، التطويل، التشكيل، واللهجات العربية)، مع دعم ثنائي اللغة (`RTL` عربي افتراضي + `LTR` إنجليزي).

### English
**Sadeed** is a privacy-first, 100% offline-capable AI study companion built with **Flutter & Dart** and powered natively on-device by **`llama.cpp` (`llamadart`)**. It combines coordinate-aware PDF extraction, offline Arabic/English OCR (**PDFium + Tesseract**), a dual-path **384-d hybrid retrieval engine** (**Multilingual-E5-Small + BM25Okapi + Arabic stemming** inside Dart Isolates), 3-tier conversation memory, post-generation citation guardrails, and an **SM-2 spaced repetition** study engine backed by a 23-table **SQLite** database. An optional **FastAPI + PyTorch** prototype & evaluation suite resides separately under `bac/rag-prototype/`.

---

## 🏛️ المعمارية الهندسية للمشروع (Clean Architecture)

يتبع التطبيق فصلاً طبقياً نظيفاً يضمن استبدال أي محرك ذكاء اصطناعي أو تخزين دون التأثير على واجهة المستخدم:

<div align="center">
  <img src="assets/branding/architecture.svg" alt="Sadeed Full System Architecture" width="100%">
</div>

| الطبقة | المسار | المسؤولية الهندسية |
|:---|:---|:---|
| **1. طبقة العرض (Presentation)** | `lib/features/` | واجهات **Material 3** (`HomeScreen`, `LibraryScreen`, `AssistantScreen`, `SmartStudyScreen`, `AchievementsScreen`, `SplashOverlayShell`, `SettingsSheet`, `ModelManagerSheet`)، ونظام التصميم المركزي (`SadeedTheme`)، وعارض الماركداون المخصص (`SadeedMarkdownView`)، والتوطين الثنائي (`SadeedStrings`). |
| **2. طبقة العقل الذكي (AI & RAG Engine)** | `lib/ai/` | استيعاب المستندات وOCR (`rag/`)، التضمين العصبي والهاش (`embeddings/`)، تشغيل نماذج GGUF، تصنيف النوايا، إدارة النماذج، وصمام الأمان (`llm/`). |
| **3. طبقة النطاق (Domain)** | `lib/domain/` | العقود والواجهات المجردة (`contracts.dart`: `DocumentProcessingContract`, `VectorStoreContract`, `EmbeddingServiceContract`, `LLMServiceContract`, `RAGServiceContract`, `StudyServiceContract`, `AchievementServiceContract`)، الكيانات (`entities/`)، وخدمات الدراسة والإنجازات (`study_service.dart`, `achievement_service.dart`). |
| **4. طبقة البيانات (Data)** | `lib/data/repositories/` | مستودعات الوصول الموحد لقاعدة البيانات (`DocumentRepository`, `ConversationRepository`, `StudyRepository`, `AchievementRepository`). |
| **5. الطبقة الأساسية والمنصة (Core & Platform)** | `lib/core/`, `android/`, `windows/` | قاعدة بيانات SQLite (`AppDatabase`)، التخزين المحلي وبصمات الملفات (`LocalStorageService`)، محرك العربية (`ArabicTextNormalizer`, `ArabicLinguistics`)، وإعدادات Android (`minSdk >= 24`, `largeHeap="true"`, `Java 17`). |
| **6. المختبر البحثي (اختياري)** | `bac/rag-prototype/` | خادم FastAPI + PyTorch + Transformers لتجارب الـ RAG، وقياس الأداء (`evaluate_qwen_baseline.py`)، واختبار المهارات التربوية العشر. |

---

## 🧠 تشريح «العقل الذكي» — كيف يفكر ويجيب سديد؟

لا يعمل سديد كواجهة إرسال عشوائية لـ LLM؛ بل يمر كل ملف وكل سؤال عبر **خط أنابيب إدراكي من 6 مراحل مترابطة** مصممة للعمل بكفاءة عالية على ذاكرة الأجهزة المتوسطة مع تقليل الهلوسة:

```mermaid
flowchart TD
    Q["سؤال الطالب + معرف المحادثة"] --> MEM["1. بناء لقطة الذاكرة الثلاثية\nConversationContextManager.buildSnapshot"]
    MEM --> INTENT["2. تصنيف النية الهجين\nOfflineDialogueEngine.classifyIntentSemantic\n(قواعد الكلمات الكاملة + تشابه E5)"]
    INTENT --> ORCH["3. منسق الاستعلامات\nQueryOrchestrator.plan"]

    ORCH -->|"محادثة عامة / تحية / امتنان / متابعة عامة"| GENERAL["ResponseMode.general\n(تخطي البحث في الملفات)"]
    ORCH -->|"مقارنة أو تعليل معقد"| SUBQ["تفكيك الاستعلام لـ Sub-Queries\n+ توسيع المتابعة عبر activeTopic"]
    ORCH -->|"سؤال مستندي أو متابعة مستندية"| SEARCH

    SUBQ --> SEARCH["4. البحث الهجين في Isolate.run\nLocalVectorStore.searchSimilar"]
    SEARCH --> EMB["تضمين السؤال (384-d)\nE5-Small ('query: ') أو Feature Hashing"]
    SEARCH --> LEX["BM25Okapi (k1=1.5, b=0.75)\n+ التجذيع العربي + المرادفات"]
    EMB --> FUSE["الدمج الهجين (0.45 Vec + 0.55 Lex)\n+ توسيع المقاطع بالجيران (chunk ± 1)"]
    LEX --> FUSE

    FUSE --> MODE{"تحديد وضع الإجابة\nResponseMode"}
    MODE -->|"نتائج مطابقة"| DOCMODE["documentGrounded (temp=0.15)\nأو hybrid (temp=0.45)"]
    MODE -->|"لا نتائج + طلب صريح من الملف"| NFMODE["notFoundInDocument"]
    MODE -->|"لا نتائج + سؤال عام"| GENERAL

    GENERAL --> BUDGET["5. موزع ميزانية التوكنز ومُركّب الرسائل\nLocalLLMService._buildChatMessages\n(55% سياق المستند / >=45% تاريخ + olderHits)"]
    DOCMODE --> BUDGET
    NFMODE --> BUDGET

    BUDGET --> RUNTIME{"هل يوجد نموذج GGUF منزّل؟"}
    RUNTIME -->|"نعم"| LLAMA["6. LlamadartInferenceAdapter\n(llama.cpp FFI • Streaming • topP=0.9 • penalty=1.15)"]
    RUNTIME -->|"لا (وضع صفر-أعطال)"| FALLBACK["OfflineDialogueEngine\nتوليف استخلاصي ذكي أو حوار تفاعلي"]

    LLAMA --> GUARD["ResponseGuardrail.sanitize\nحذف التكرار + التحقق من [صفحة X] أمام allowedPageNumbers"]
    GUARD --> PERSIST["حفظ الرسالة والمصادر + تحديث rollingSummary وactiveTopic وkeyEntities"]
    FALLBACK --> PERSIST
```

---

### المرحلة 1: استيعاب المستندات، إصلاح النصوص العربية، والـ OCR أوفلاين
تُدار عبر `DocumentProcessingService` و`PdfPageExtractor` و`TesseractPdfOcrService` و`TextChunker`:

1. **الاستيراد والتحقق (`importDocument`)**:
   - الحد الأقصى للملف **50 ميجابايت** و**500 صفحة**.
   - نسخ الملف لمجلد التطبيق المحلي (`sadid_documents`) وحساب بصمة **SHA-256** عبر `crypto`.
2. **استخراج النصوص مزدوج المحرك داخل `Isolate.run`**:
   - **المحرك الأساسي (`syncfusion_flutter_pdf`)**: استخراج `TextLine` مع الإحداثيات الهندسية، ثم تجميعها عبر `_assembleLinesInReadingOrder` إلى صفوف بصرية (`rowTolerance = 6.0`) وترتيب القطع داخل كل صف **من اليمين لليسار (RTL)** للأسطر العربية و**(LTR)** للاتينية.
   - **المحرك الاحتياطي (Raw PDF Stream Parser)**: عند تلف ترويسات PDF، يحاول فك ضغط مجاري `FlateDecode` باستخدام `zlib.decode` واستخلاص نصوص `BT...ET` و`Tj` و`TJ`.
3. **تطبيع وإصلاح النصوص العربية (`ArabicTextNormalizer.fix`)**:
   - تحويل محارف العرض العربية (`Arabic Presentation Forms-B`: `0xFB50–0xFEFF`) إلى Unicode القياسي.
   - إصلاح أشكال اللام-ألف المكسورة، وإزالة التطويل غير اللازم، وكشف وعكس النصوص العربية المقلوبة بصرياً (`isVisuallyReversed`)، مع ترحيل تلقائي لمرة واحدة للبيانات القديمة في SQLite (`arabic_migration_v1_done`).
4. **الكشف التلقائي عن الصفحات المصوّرة وتشغيل OCR أوفلاين (`TesseractPdfOcrService`)**:
   - أي صفحة يقل نصها عن **10 أحرف** تُوسَم `isEmptyOrScanned`.
   - تُفتح عبر **`pdfrx` (PDFium)** وتُصيّر بدقة `~2x` (مقيدة بين `800–2200px` عرضاً و`800–3000px` ارتفاعاً لتفادي استهلاك الذاكرة)، وتُحفظ مؤقتاً كصورة PNG وتُقرأ بـ **`tesseract_ocr`** بحزم اللغة المدمجة محلياً (`assets/tessdata/ara.traineddata` + `eng.traineddata` وإعداد `psm = 3`, `preserve_interword_spaces = 1`).
5. **التقطيع الدلالي الذكي (`TextChunker`)**:
   - حجم المقطع الافتراضي **`500` حرف** وتداخل **`100` حرف**، مع التقطيع على حدود الفقرات والجمل العربية والإنجليزية (`[.!?؟]`).
   - إبقاء العناوين القصيرة (`<= 65` حرفاً أو منتهية بـ `:` أو بادئة بـ `الفصل/الوحدة/الدرس/المبحث/المحور/Chapter/Section/Unit`) ملتصقة بالفقرة التي تليها، مع الحفاظ على حدود الكلمات الكاملة في التداخل.
6. **بناء الفهرس والنبذة بدون LLM**:
   - استخراج حتى 8 عناوين رئيسية مع أرقام صفحاتها (`documentOutline`) وملخص استهلالي (`documentSummary`) يُحقن لاحقاً في الـ System Prompt دون أي تكلفة توكنز.

---

### المرحلة 2: التضمين الدلالي ثنائي المسار (`384-d`)
ينفّذ `LocalEmbeddingService` متجهات موحّدة بـ **384 بُعداً** عبر مسارين:

1. **المسار العصبي الأساسي (`LlamadartEmbeddingAdapter`)**:
   - يحمّل نموذج **`multilingual-e5-small-q8_0.gguf`** في محرك `LlamaEngine` مستقل تماماً عن نموذج المحادثة.
   - يلتزم ببادئات عائلة E5 القياسية: **`"passage: "`** عند فهرسة مقاطع المستندات، و**`"query: "`** عند تضمين الأسئلة، مع تطبيع L2 (`normalize: true`) وتقليص آمن ضمن حد `512` توكن (~1100 حرف).
2. **المسار الاحتياطي الصفر-أعطال (`local-hash-v1`)**:
   - يعمل تلقائياً إذا لم يُنزّل نموذج E5 بعد، عبر **Morphology-Aware Feature Hashing** يجمع:
     - دوال هاش مزدوجة (**FNV-1a** + **DJB2** + إسقاط جيبي `sin`) لتقليل التصادمات.
     - ترجيح موضعي للكلمات (`1.0 + 1.0 / sqrt(wIdx + 1)`).
     - تقطيع حرفي **`3–4-grams`** لالتقاط التشابه الإملائي.
     - تجذيع عربي خفيف (`ArabicLinguistics.stemWord`: تجريد السوابق `كالـ، بالـ، فالـ، وللـ، فللـ، للـ، الـ، و، ف، ب` واللواحق `هما، تما، كم، هم، هن، نا، ها، ات، ون، ين، ية، ي، ك، ه`).
     - إسقاط المرادفات الثنائية عربي/إنجليزي وفصحى/لهجات (`ArabicLinguistics.expandQuery` — مثل ربط `الذكاء الاصطناعي ↔ AI`, `خوارزمية ↔ algorithm`, `بطيخ ↔ حبحب ↔ جح`).

---

### المرحلة 3: محرك الاسترجاع الهجين داخل `Isolate.run` وتوسيع الجيران
في `LocalVectorStore.searchSimilar`:
- **حماية فضاء المتجهات**: يتحقق المحرك من حقل `embedding_model_id` في كل مقطع؛ فلا تُحسب `Cosine Similarity` إلا إذا تطابق فضاء التضمين (أو عبر التوافق التراجعي مع Hash)، وإلا يعتمد بأمان على الترتيب المعجمي.
- **الحساب المتوازي في Worker Isolate (`_scoreRowsInIsolate`)**:
  - **التقييم المعجمي (Sparse)**: خوارزمية **`BM25Okapi`** (`k1 = 1.5`, `b = 0.75`) على الكلمات المطبّعة وجذورها، مدمجة مع `ArabicLinguistics.scoreText`:
    $$\text{lexicalCombined} = \max(\text{bm25Norm}, \text{lexicalOverlap})$$
  - **التقييم الدلالي (Dense)**: تشابه جيب التمام (`Cosine Similarity`) بين متجه السؤال ومتجهات المقاطع المخزنة في `chunk_embeddings`.
  - **الدمج الهجين (Hybrid Fusion)**:
    $$\text{hybridScore} = (0.45 \times \text{vectorSim}) + (0.55 \times \text{lexicalCombined}), \quad \text{finalScore} = \max(\text{hybridScore}, \text{vectorSim})$$
- **توسيع المقاطع بالجيران (`expandWithNeighbors`, `radius = 1`)**: يجلب المقطع السابق واللاحق (`chunk_index - 1` و`chunk_index + 1`) من المستند نفسه لضمان عدم انقطاع الفكرة أو القائمة المرقّمة.

---

### المرحلة 4: الذاكرة الحوارية ثلاثية المستويات وموزع ميزانية التوكنز
يدير `ConversationContextManager` و`LocalLLMService` الذاكرة لكل `conversationId` بعزل تام (مع ربط المستندات بجدول `conversation_documents` لمنع تسرب ملفات محادثة إلى أخرى):

- **المستوى 1 — النافذة القريبة (`recentWindowSize = 6`)**: آخر 6 رسائل كما هي.
- **المستوى 2 — الملخص المتدحرج (`rollingSummary`, حد `650` حرفاً)**: ملخص استخلاصي يُحدَّث تلقائياً للرسائل التي تخرج عن نافذة الـ 6 رسائل الأخيرة.
- **المستوى 3 — الموضوع النشط والكيانات (`activeTopic`, `keyEntities`, `lastMode`)**: يستخلص القوائم المرقمة والنقطية (حتى 5 عناصر) في إجابات المساعد ليحلّ تلقائياً الأسئلة الترتيبية والضمائر مثل *«اشرح النوع الثاني»* أو *«وضح النقطة الأخيرة»* عبر `resolveFollowUpHint`.
- **استرجاع الذاكرة البعيدة (`retrieveRelevantOlderMessages`)**: يبحث معجمياً في الرسائل الأقدم من النافذة القريبة (`score >= 0.25`) ويعيد حقن حتى رسالتين متطابقتين بالترتيب الزمني!
- **تقدير التوكنز وميزانية السياق ثنائية اللغة**:
  - يقدّر `estimateTokens` بمعدل **`~1.8` حرف/توكن للنص العربي** و**`~3.5` حرف/توكن للنص اللاتيني**.
  - يخصّص حتى **`55%`** من الميزانية المتبقية لسياق المستند المسترجع، ويترك **`>= 45%`** لتاريخ المحادثة.
  - للنماذج التي ترفض دور `system` في قالب Jinja الخاص بها (مثل **`Gemma 2`** حيث `supportsSystemRole: false`)، يدمج تعليمات النظام تلقائياً داخل أول رسالة `user`.

---

### المرحلة 5: تصنيف النوايا وتنسيق الاستعلامات (`QueryOrchestrator`)
1. **14 نية حوارية (`DialogIntent`)**:
   `greeting`, `identity`, `gratitude`, `farewell`, `frustration`, `smallTalk`, `clarification`, `exampleRequest`, `summarize`, `quiz`, `comparison`, `reasoning`, `followUp`, `documentQuery`.
   - يستخدم مطابقة الكلمات الكاملة (`_containsWholePhrase`) لتجنب الخلط في الكلمات العلمية (مثل وجود «ركز» داخل «مركز»).
   - يدعم التصنيف الدلالي بـ E5 (`classifyIntentSemantic`) بمقارنة متجه السؤال مع قوالب النوايا (`threshold >= 0.34`).
2. **تفكيك الاستعلامات المركبة (`_extractSubQueries`)**: أسئلة المقارنة والتعليل (*«قارن بين X و Y»*, *«ما العلاقة بين...»*, *«compare X and Y»*) تُقسّم إلى الاستعلام الأصلي + استعلامين فرعيين لجمع أدلة متوازنة لكل طرف.
3. **4 أوضاع استجابة (`ResponseMode`)**:
   - `general`: تحاور حر من المعرفة العامة دون تقييد بالمستند إذا لم يكن السؤال مرتبطاً به.
   - `documentGrounded`: إجابة مستندة بصرامة للنص المسترجع مع استشهاد `[صفحة X]` وحرارة توليد منخفضة (`temperature = 0.15`).
   - `hybrid`: فصل صريح بين الحقائق الموثقة من المستند `[صفحة X]` والشرح/المثال الإضافي من المعرفة العامة (`temperature = 0.45`).
   - `notFoundInDocument`: إعلام الطالب بوضوح عند عدم وجود إجابة لسؤاله الصريح من الملف، مع تقديم توضيح عام مفيد عند اللزوم.
4. **6 أساليب شرح (`ExplanationStyle`)**: `simple` (شرح مبسط)، `beginner` (كأنني مبتدئ)، `realLifeExample` (مثال واقعي)، `stepByStep` (خطوة بخطوة)، `summarize` (تلخيص مركز)، و`compare` (مقارنة مفاهيم).

---

### المرحلة 6: الاستدلال اللغوي المحلي (`GGUF`) وصمام الأمان
- **المحرك الأصلي (`LlamadartInferenceAdapter`)**: يشغّل `LlamaEngine` عبر `llamadart` (`llama.cpp` FFI في Worker Isolate) بالبث الحي توكن-بتوكن (`generateChatStream`) مع دعم الإلغاء الفوري (`cancelGeneration`) وضبط `topP = 0.9` و`penalty = 1.15`.
- **صمام الأمان بعد التوليد (`ResponseGuardrail`)**:
  - `_collapseRepetition`: إزالة الأسطر المكررة وحلقات التكرار المرضية (4+ تكرارات متتالية).
  - `_verifyPageCitations`: فحص كل إحالة `[صفحة X]` أو `صفحة X` ومطابقتها مع `allowedPageNumbers` المسترجعة فعلياً، وحذف أي رقم صفحة مُختلق!
- **الوضع الاحتياطي بدون تحميل نموذج (`OfflineDialogueEngine`)**: يتكفل بالردود الحوارية الطبيعية وتوليف إجابات منظمة واستخلاص اختبارات وأمثلة من المقاطع المسترجعة إذا لم يكن المستخدم قد نزّل أي نموذج GGUF بعد.

---

## 🛠️ حزمة الأدوات والتقنيات | Tech Stack

| الفئة | التقنية / الحزمة | الإصدار | الاستخدام الفعلي في سديد |
|:---|:---|:---|:---|
| **الإطار واللغة** | **Flutter & Dart** | Dart `^3.11.0` | تطبيق متعدد المنصات (Android / Windows / Linux / macOS) بواجهة Material 3 ثنائية اللغة. |
| **تشغيل الـ LLM والتضمين** | **`llamadart` + `llamadart_llama_cpp_flutter`** | `^0.23.1` | تشغيل نماذج `GGUF` (سواء Chat LLM أو E5 Embeddings) محلياً على CPU عبر `llama.cpp` FFI. |
| **قراءة وتصيير الـ PDF** | **`syncfusion_flutter_pdf` + `pdfrx`** | `^35.1.43` / `^2.4.7` | استخراج نصوص PDF مع الإحداثيات (`Syncfusion`) وتصيير الصفحات المصورة عبر PDFium (`pdfrx`). |
| **التعرف الضوئي (OCR)** | **`tesseract_ocr`** | `^0.6.0` | قراءة الصفحات المصورة أوفلاين باستخدام `ara.traineddata` و`eng.traineddata` المدمجة في `assets/tessdata/`. |
| **التخزين العلائقي والمتجهي** | **`sqflite` + `sqflite_common_ffi`** | `^2.3.3+1` / `^2.3.3` | قاعدة بيانات SQLite محلية (23 جدولاً) للمستندات، المتجهات، المحادثات، الاختبارات، وبطاقات SM-2. |
| **التشفير والملفات والشبكة** | **`crypto`, `http`, `file_picker`, `path_provider`, `path`, `uuid`** | `http ^1.2.2`, `crypto ^3.0.3` | بصمات SHA-256 للملفات والنماذج، اختيار PDF، وإدارة تنزيل النماذج القابل للاستئناف. |
| **واجهة القراءة الدراسية** | **`SadeedMarkdownView` & `SadeedTheme`** | Custom (Zero-dep) | تصيير Markdown كامل (عناوين، جداول، قوائم، اقتباسات، أكواد مع زر نسخ) متكيف تلقائياً مع RTL/LTR. |
| **المختبر البحثي (منفصل)** | **Python: FastAPI, Uvicorn, PyTorch, Transformers, SentenceTransformers, scikit-learn, pypdf, langchain-text-splitters** | Python (`bac/rag-prototype/`) | بيئة تجارب وتقييم مقارنة لـ `Qwen2.5-0.5B-Instruct` و`all-MiniLM-L6-v2` و`BM25Okapi`. |

---

## 📦 كتالوج النماذج وإدارة التنزيل المستأنَف

### 1. الفحص التلقائي للعتاد (`ModelCatalog.detectCapabilities`)
يكشف سديد تلقائياً عدد أنوية المعالج (`Platform.numberOfProcessors`) وحجم الذاكرة الفعلية (**RAM** عبر `/proc/meminfo` في Android/Linux أو `Win32_ComputerSystem` في Windows) لتحديد `recommendedThreads` (من 2 إلى 4 خيوط) واقتراح النموذج الأنسب (`selectAdaptiveModel`: يرشح `Qwen 1.5B` عند توفر ≥ 5600 MB RAM، و`Qwen 0.5B` للأجهزة الأخف).

### 2. النماذج المعتمدة في الكتالوج (`ModelCatalog`)

| المعرف (`id`) | النموذج | الصيغة | الحجم | أقل RAM | السياق | أقصى مخرجات | الدور والخصائص |
|:---|:---|:---|---:|---:|---:|---:|:---|
| `qwen2_5_0_5b_q4` | **Qwen 2.5 (0.5B) Instruct** | `Q4_K_M GGUF` | `469 MB` | `3.5 GB` | `2048` | `280` | سريع ومنخفض الاستهلاك للأجهزة المتوسطة |
| `llama_3_2_1b_q4` | **Llama 3.2 (1B) Instruct** | `Q4_K_M GGUF` | `770 MB` | `4.5 GB` | `4096` | `384` | متوازن للحوار العام والإنجليزية والعربية الأساسية |
| `qwen2_5_1_5b_q4` | **Qwen 2.5 (1.5B) Instruct** | `Q4_K_M GGUF` | `1066 MB` | `5.5 GB` | `4096` | `420` | **موصى به** للأجهزة ≥ 6 GB — فهم عربي متقن |
| `gemma_2_2b_q4` | **Gemma 2 (2B) IT** | `Q4_K_M GGUF` | `1629 MB` | `6.5 GB` | `4096` | `450` | قوي في الشرح والتحليل (`supportsSystemRole: false`) |
| `qwen2_5_3b_q4` | **Qwen 2.5 (3B) Instruct** | `Q4_K_M GGUF` | `2007 MB` | `7.5 GB` | `4096` | `512` | أعلى جودة للعربية والاستنتاج المعقد (≥ 8 GB RAM) |
| `e5_small_q8` | **Multilingual E5 Small** | `Q8_0 GGUF` | `126 MB` | `3.0 GB` | `512` | `384-d` | **نموذج التضمين العصبي المستقل** (MIT) لفهم المعاني والمرادفات |

### 3. مدير التنزيل القابل للاستئناف (`ModelManagerService`)
- **دورة حياة صريحة (`ModelLifecycleState`)**: `notDownloaded` ← `downloading` ← `paused` ← `downloaded` ← `verified` ← `installed` ← `loaded` ← `active` / `failed`.
- **استئناف حقيقي (`HTTP Range`)**: يرسل ترويسة `Range: bytes=$startByte-` مع تتبع يدوي لإعادة التوجيه (حتى 6 قفزات للحفاظ على ترويسة `Range`)، والتحقق من **`ETag`** و**`Last-Modified`** و`Content-Range` ومعالجة `416 Range Not Satisfiable`.
- **التثبيت الذري والتحقق الأمني**: التنزيل في ملفات مؤقتة `.part`، وإعادة المحاولة (`maxRetries = 3`, `chunkTimeout = 30s`)، ثم التحقق من التوقيع السحري **`GGUF`** في أول 4 بايت وحساب بصمة **`SHA-256`** قبل التثبيت النهائي.

---

## 🗄️ قاعدة البيانات العلائقية (23 جدولاً) ونظام الدراسة (SM-2)

تُخزّن كل البيانات محلياً في `sadid_app_v1.db` (`AppDatabase` الإصدار `4`) مع تفعيل `PRAGMA foreign_keys = ON`:

| المجموعة | الجداول (23 جدولاً) | الوظيفة |
|:---|:---|:---|
| **المعرفة والبحث** | `documents`, `document_pages`, `document_chunks`, `chunk_embeddings` | حفظ المستندات وملخصاتها، نصوص الصفحات (أصلية أو OCR)، المقاطع، ومتجهات الـ 384 بُعداً. |
| **المحادثات المعزولة** | `conversations`, `conversation_documents`, `messages`, `message_sources` | حفظ الذاكرة (`rolling_summary`, `active_topic`, `key_entities`, `last_mode`)، ربط المستندات بالمحادثة، والمصادر المستشهد بها. |
| **الاختبارات والتكرار المتباعد** | `quizzes`, `quiz_questions`, `quiz_options`, `quiz_attempts`, `quiz_answers`, `flashcards`, `flashcard_reviews`, `daily_study_sessions`, `daily_study_questions` | توليد اختبارات (اختيار من متعدد + صح/خطأ) مرتبطة بالصفحات، الجرعة اليومية (3 أسئلة)، وبطاقات المراجعة بخوارزمية **SM-2**. |
| **التحفيز والإعدادات** | `stickers`, `user_stickers`, `achievement_events`, `app_settings`, `model_assets`, `local_profile` | تتبع الإنجازات، 6 أوسمة افتراضية، أصول النماذج، وملف الطالب. |

### كيف تعمل خوارزمية المراجعة المتباعدة (SM-2) في `StudyService`؟
عند مراجعة أي بطاقة وتقييمها من `1` إلى `5`:
- إذا كان التقييم `>= 3`: يكون الفاصل `1` يوم في المرة الأولى، ثم `6` أيام في الثانية، ثم `interval * easeFactor` في المرات التالية.
- إذا كان التقييم `< 3`: يُعاد عداد التكرار `repetitions = 0` والفاصل إلى `1` يوم.
- يُحدَّث معامل السهولة: $\text{EF}' = \text{EF} + (0.1 - (5 - q)(0.08 + (5 - q) \times 0.02))$ مع حد أدنى `1.3`.

---

## 📱 واجهات التطبيق الخمس (`MainNavigationScreen`)

1. **الرئيسية (`HomeScreen`)**: عرض الجرعة اليومية، عداد الملفات، البطاقات المستحقة للمراجعة، الأوسمة المكتسبة، واختصارات التنقل وتبديل اللغة.
2. **مكتبتي (`LibraryScreen`)**: استيراد ملفات PDF، متابعة شريط التقدم اللحظي (النسخ، الاستخراج، OCR، التقطيع، التضمين)، والبحث اللغوي في المكتبة.
3. **المساعد (`AssistantScreen`)**: محادثات متعددة معزولة، تحديد نطاق المعرفة (ملف محدد / كل المكتبة `__ALL_DOCS__` / حوار عام)، اختيار أسلوب الشرح (6 أساليب)، بث فوري للإجابة مع زر الإيقاف، بطاقات المصادر المسترجعة بأرقام الصفحات، ومدير النماذج (`ModelManagerSheet`).
4. **اختبر نفسك (`SmartStudyScreen`)**: 3 تبويبات (الجرعة اليومية، الاختبارات الذكية، البطاقات التعليمية القابلة للقلب مع تقييم النجوم لجدولة SM-2).
5. **الإنجازات (`AchievementsScreen`)**: عرض الأوسمة الستة (*مستكشف المعرفة*، *أول خطوة*، *بطل المراجعة*، *عقل متقد*، *مثابر ومجتهد*، *سيد المفاهيم*) وتفاصيل تحقيقها.

---

## 📁 هيكل المشروع الكامل | Project Structure

```text
rag_pdf_app/
├── assets/
│   ├── branding/                        # banner.svg, architecture.svg, sadeed_logo.jpg, khawlah-signature*
│   ├── tessdata/                        # حزم Tesseract OCR أوفلاين (ara.traineddata, eng.traineddata)
│   └── tessdata_config.json             # قائمة لغات Tesseract المفعّلة
├── lib/
│   ├── main.dart                        # نقطة الدخول (SadidApp)، التوطين (ar/en)، والسمة
│   ├── ai/
│   │   ├── embeddings/
│   │   │   ├── local_embedding_service.dart    # تضمين 384-d (E5 عصبي + Feature Hashing)
│   │   │   └── neural_embedding_adapter.dart   # محول llamadart لنموذج E5 المستقل
│   │   ├── llm/
│   │   │   ├── local_llm_service.dart          # موزع ميزانية التوكنز + بناء الرسائل + تنسيق البث
│   │   │   ├── model_catalog.dart              # مواصفات النماذج الستة وفحص عتاد الجهاز
│   │   │   ├── model_manager_service.dart      # تنزيل HTTP Range مستأنف + ETag + GGUF/SHA-256
│   │   │   ├── offline_dialogue_engine.dart    # تصنيف النوايا (14 نية) + الوضع الاحتياطي الذكي
│   │   │   ├── on_device_llm_runtime.dart      # محول llama.cpp عبر llamadart FFI
│   │   │   └── response_guardrail.dart         # فحص استشهادات [صفحة X] وإزالة التكرار
│   │   └── rag/
│   │       ├── conversation_context_manager.dart # الذاكرة ثلاثية المستويات + استرجاع الأقدم + التوكنز
│   │       ├── document_processing_service.dart  # خط استيعاب وفهرسة PDF + OCR + Outline/Digest
│   │       ├── local_vector_store.dart           # البحث الهجين (BM25 + Cosine) في Isolate + الجيران
│   │       ├── pdf_ocr_service.dart              # OCR أوفلاين عبر pdfrx (PDFium) + tesseract_ocr
│   │       ├── pdf_page_extractor.dart           # استخراج Syncfusion مرتب RTL/LTR + FlateDecode fallback
│   │       ├── query_orchestrator.dart           # تخطيط الاستعلام وتفكيك المقارنة والتعليل
│   │       ├── rag_service.dart                  # المنسق العام لـ RAG وحلقات البث وتحديث الذاكرة
│   │       └── text_chunker.dart                 # التقطيع الدلالي المراعي للعناوين والجمل
│   ├── core/
│   │   ├── database/app_database.dart            # قاعدة SQLite (23 جدولاً + ترحيل النصوص العربية)
│   │   ├── storage/local_storage_service.dart    # حفظ الملفات محلياً وحساب SHA-256
│   │   └── utils/
│   │       ├── arabic_linguistics.dart           # تطبيع البحث، التجذيع الخفيف، والمرادفات الثنائية
│   │       └── arabic_text_normalizer.dart       # إصلاح Presentation Forms-B والنصوص المعكوسة
│   ├── data/repositories/                        # Document, Conversation, Study, Achievement repositories
│   ├── domain/                                   # contracts, entities, StudyService (SM-2), AchievementService
│   └── features/                                 # home, library, assistant, smart_study, achievements,
│                                                 # splash, settings, shared (theme, markdown, localization)
├── bac/
│   └── rag-prototype/                   # مختبر Python المنفصل (FastAPI, PyTorch, Transformers, Evaluation)
├── bin/                                 # run_sadid_verification.dart & verify_hf_range_resume.dart
├── test/                                # 13 ملف اختبار (وحدة، تكامل E2E، E5 وOCR، التنزيل المستأنف، SM-2)
├── android/                             # إعدادات Android (minSdk >= 24, largeHeap=true, Java 17)
└── pubspec.yaml                         # تعريف الحزم والأصول
```

---

## 🚀 التشغيل والاختبارات | Quick Start & Verification

### 1. تشغيل تطبيق Flutter (Desktop / Android)
**المتطلبات**: Flutter SDK (`Dart ^3.11.0`)، وفي Windows يلزم توفر **Visual Studio C++ Build Tools** لبناء إضافات FFI الأصلية (`llamadart` و`pdfrx`).

```bash
# 1. جلب الاعتماديات
flutter pub get

# 2. التشغيل على Windows أو Android
flutter run -d windows
# أو:
flutter run -d android
```

> 💡 بعد التشغيل، يمكنك فتح **إدارة النماذج (Model Manager)** داخل التطبيق لتنزيل أحد نماذج المحادثة (مثل `Qwen 2.5 1.5B` أو `0.5B`) ونموذج التضمين `Multilingual E5 Small (Q8_0)`، أو تجربة المحرك فوراً عبر الوضع الاحتياطي المدمج.

### 2. تشغيل الاختبارات وأدوات التحقق
يحتوي المشروع على **13 حزمة اختبار** في `test/` وأداتي تحقق في `bin/`:
- اختبارات التطبيع والحوار: `arabic_normalizer_and_dialogue_test.dart`
- اختبارات توجيه السياق والذاكرة وجودة المحادثة: `context_router_test.dart`, `sadeed_conversation_quality_test.dart`, `sadeed_architecture_regression_test.dart`
- اختبارات التضمين وE5 وOCR والتكامل الشامل: `local_embedding_test.dart`, `sadeed_e5_and_ocr_test.dart`, `text_chunker_test.dart`, `sadeed_e2e_integration_test.dart`
- اختبارات التنزيل المستأنف والواجهة وSM-2: `sadeed_resumable_download_test.dart`, `hf_live_range_verification_test.dart`, `sadeed_ui_redesign_test.dart`, `spaced_repetition_test.dart`, `widget_test.dart`

```bash
# تشغيل جميع اختبارات Flutter
flutter test

# تشغيل سكربت التحقق المباشر لمحرك ذكاء سديد
dart run bin/run_sadid_verification.dart
```

---

## 🧪 المختبر البحثي في Python (`bac/rag-prototype/`)

> هذا المجلد منفصل عن التطبيق الإنتاجي ولا يتطلب تشغيله عند استخدام تطبيق Flutter؛ بل يوفّر خادم **FastAPI** وأدوات قياس الأداء لتطوير نماذج الـ RAG وتقييمها:

```bash
cd bac/rag-prototype
python -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
uvicorn api:app --host 127.0.0.1 --port 8000 --reload
```

- **نقاط النهاية (`api.py` v2.1.0)**: `GET /`، `GET /status`، `POST /upload`، `POST /ask`، `POST /generate`.
- **أدوات التقييم والاختبار**: `evaluate_qwen_baseline.py` (قياس زمن الاستجابة وtokens/sec واستهلاك RAM)، `test_sadid_comprehensive.py`، `test_ten_educational_skills.py`، `test_prototype_rag.py`، `test_prototype_e2e.py`.

---

<!-- 🌸 KHAWLAH AL-HEBSHI — DEVELOPER SIGNATURE -->
## 👩‍💻 عن المطوّرة | About the Developer

<div align="center">

  <img
    src="assets/branding/khawlah-signature-animated.gif"
    alt="Animated floral developer signature for Khawlah Al-Hebshi"
    width="760"
  />

  <br/>

  <img src="https://readme-typing-svg.demolab.com?font=Georgia&weight=500&size=22&duration=2800&pause=900&color=9A3158&center=true&vCenter=true&width=650&lines=Backend+Developer+%7C+Next.js;Flutter+Developer;AI-Assisted+Development+%26+Vibe+Coding;Building+Thoughtful+Digital+Products" alt="Animated developer role text" />

  <br/><br/>

  <a href="https://github.com/khowlah">
    <img src="https://img.shields.io/badge/GitHub-24111D?style=for-the-badge&logo=github&logoColor=E8BFD0" alt="GitHub"/>
  </a>
  <a href="https://linkedin.com/in/khawlah-al-hebshi-12046a38a">
    <img src="https://img.shields.io/badge/LinkedIn-6B3154?style=for-the-badge&logo=linkedin&logoColor=FFFFFF" alt="LinkedIn"/>
  </a>
  <a href="https://khowlah.github.io/Myprotofile">
    <img src="https://img.shields.io/badge/Portfolio-347F7B?style=for-the-badge&logo=firefox&logoColor=FFFFFF" alt="Portfolio"/>
  </a>

  <br/><br/>

  <i>Designed with curiosity. Built with purpose.</i>
  <br/>
  <sub>✦ A little signature from Khawlah ✦</sub>

</div>

<br/>

### العربية
أنا **خولة الحيشي**، خريجة هندسة برمجيات أعمل على تطوير الأنظمة الخلفية عبر **Next.js** والتطبيقات متعددة المنصات عبر **Flutter**. أدمج بين المبادئ الهندسية المتينة، والتفكير المتمحور حول المنتج، ومسارات العمل المدعومة بالذكاء الاصطناعي لبناء تجارب رقمية عملية ومتقنة.

### English
I'm **Khawlah Al-Hebshi**, a Software Engineering graduate working across backend development with **Next.js** and cross-platform applications with **Flutter**. I bring together software engineering, product thinking, and AI-assisted workflows to build practical, impactful digital experiences.

---

## 📄 الترخيص | License

هذا المشروع مفتوح المصدر وموزّع تحت رخصة **MIT License**.

<div align="center">
  <sub>Built with care &amp; precision by Khawlah Al-Hebshi 🚀</sub><br/>
  <a href="#سديد-sadeed--sadid--رفيق-دراستك-الذكي-أوفلاين-100">العودة للأعلى ⬆️</a>
</div>
#   S a d i d - l o a l - A i - a s s i s t a n t s -  
 