import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rag_pdf_app/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'Onboarding screen opens first and shows first slide',
    (tester) async {
      await tester.pumpWidget(const RagPdfApp());
      await tester.pumpAndSettle();

      expect(find.text('ادرس بذكاء دون إنترنت'), findsOneWidget);
      expect(find.text('تخطي'), findsOneWidget);
      expect(find.text('التالي'), findsOneWidget);
    },
  );

  testWidgets(
    'Skipping onboarding opens the login page matching the prototype',
    (tester) async {
      await tester.pumpWidget(const RagPdfApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('تخطي'));
      await tester.pumpAndSettle();

      expect(find.text('تسجيل الدخول'), findsOneWidget);
      expect(find.text('حسابك محفوظ على جهازك ومشفّر'), findsOneWidget);
      expect(find.text('البريد الإلكتروني أو اسم المستخدم'), findsOneWidget);
      expect(find.text('كلمة المرور'), findsOneWidget);
      expect(find.text('تذكرني'), findsOneWidget);
      expect(find.text('دخول'), findsOneWidget);
      expect(find.text('المتابعة كضيف'), findsOneWidget);
      expect(find.text('أنشئ حساباً'), findsOneWidget);
    },
  );

  testWidgets(
    'Continuing as guest opens general Home screen without days badge and opens Ask Document',
    (tester) async {
      await tester.pumpWidget(const RagPdfApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('تخطي'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('المتابعة كضيف'));
      await tester.tap(find.text('المتابعة كضيف'));
      await tester.pumpAndSettle();

      // شريط التنقل السفلي بالأقسام الخمسة
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('الرئيسية'), findsOneWidget);
      expect(find.text('مكتبي'), findsOneWidget);
      expect(find.text('الأدوات'), findsOneWidget);
      expect(find.text('حسابي'), findsOneWidget);
      expect(find.text('الإعدادات'), findsOneWidget);

      // التحقق من الصفحة الرئيسية العامة وإزالة عداد الأيام وتخصيص الطلاب
      expect(find.text('ضيف'), findsOneWidget);
      expect(find.text('ابحث في ملفاتك...'), findsOneWidget);
      expect(find.text('يوم متتالي'), findsNothing);
      expect(find.text('أدوات الطالب'), findsNothing);
      expect(find.text('متابعة القراءة'), findsOneWidget);
      expect(find.text('لا توجد ملفات بعد'), findsOneWidget);
      expect(find.text('رفع ملف'), findsOneWidget);
      expect(find.text('الأدوات الذكية'), findsOneWidget);
      expect(find.text('اسأل مستندك'), findsOneWidget);
      expect(find.text('المُلخّص الذكي'), findsOneWidget);

      // فتح أداة «اسأل مستندك» والتحقق من واجهة المحادثة
      await tester.ensureVisible(find.text('اسأل مستندك'));
      await tester.tap(find.text('اسأل مستندك'));
      await tester.pumpAndSettle();

      expect(find.text('إجابات من ملفاتك فقط'), findsOneWidget);
      expect(find.text('ماذا تريد أن تعرف؟'), findsOneWidget);
      expect(find.text('لخّص القسم الأول'), findsOneWidget);
      expect(find.text('ما أهم التعريفات؟'), findsOneWidget);
      expect(find.text('اشرح الفكرة الرئيسية'), findsOneWidget);
      expect(find.text('اكتب سؤالك...'), findsNothing);
      expect(find.text('في انتظار جاهزية الخادم...'), findsOneWidget);
      expect(find.text('اختر ملف PDF'), findsOneWidget);
      expect(find.text('رفع وتحليل المستند'), findsOneWidget);

      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.enabled, isFalse);
    },
  );

  testWidgets(
    'Settings tab switches theme, language, local storage, and local server',
    (tester) async {
      await tester.pumpWidget(const RagPdfApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('تخطي'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('المتابعة كضيف'));
      await tester.tap(find.text('المتابعة كضيف'));
      await tester.pumpAndSettle();

      // الانتقال إلى تبويب الإعدادات
      await tester.tap(find.text('الإعدادات'));
      await tester.pumpAndSettle();

      expect(find.text('المظهر'), findsOneWidget);
      expect(find.text('اللغة'), findsOneWidget);
      expect(find.text('التخزين المحلي'), findsOneWidget);
      expect(find.text('الخادم المحلي'), findsOneWidget);
      expect(find.text('مسح الكل'), findsOneWidget);
      expect(find.text('اتصال'), findsOneWidget);

      // تجربة تبديل المظهر إلى الليلي
      await tester.tap(find.text('ليلي'));
      await tester.pumpAndSettle();
      final darkScaffoldContext = tester.element(find.text('المظهر'));
      expect(Theme.of(darkScaffoldContext).brightness, Brightness.dark);

      // تجربة تبديل اللغة إلى الإنجليزية
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsWidgets);
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Local Storage'), findsOneWidget);
      expect(find.text('Local Server'), findsOneWidget);

      // إعادة اللغة إلى العربية
      await tester.tap(find.text('العربية'));
      await tester.pumpAndSettle();
      expect(find.text('المظهر'), findsOneWidget);

      // تجربة مسح التخزين المحلي عبر نافذة التأكيد
      await tester.tap(find.text('مسح الكل'));
      await tester.pumpAndSettle();
      expect(find.text('مسح التخزين المحلي'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'مسح الكل'));
      await tester.pumpAndSettle();
      expect(find.text('تم مسح البيانات المحلية المؤقتة بنجاح.'), findsOneWidget);
    },
  );

  testWidgets(
    'Registering a local account saves session across app restarts',
    (tester) async {
      await tester.pumpWidget(const RagPdfApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('تخطي'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('أنشئ حساباً'));
      await tester.tap(find.text('أنشئ حساباً'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextField);
      expect(fields, findsNWidgets(4));

      await tester.enterText(fields.at(0), 'خولة');
      await tester.enterText(fields.at(1), 'khawlah@sadeed.local');
      await tester.enterText(fields.at(2), 'secret123');
      await tester.enterText(fields.at(3), 'secret123');

      await tester.ensureVisible(find.text('إنشاء الحساب'));
      await tester.tap(find.text('إنشاء الحساب'));
      await tester.pumpAndSettle();

      expect(find.text('خولة'), findsOneWidget);
      expect(find.text('متابعة القراءة'), findsOneWidget);

      // محاكاة إعادة تشغيل التطبيق والتحقق من حفظ الجلسة
      await tester.pumpWidget(const RagPdfApp(key: ValueKey('restarted')));
      await tester.pumpAndSettle();

      expect(find.text('خولة'), findsOneWidget);
      expect(find.text('متابعة القراءة'), findsOneWidget);
    },
  );

  testWidgets(
    'Account tab matches design without days badge and supports guest upgrade & logout',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'sadeed_onboarding_completed': true,
        'sadeed_active_session':
            '{"identifier":"guest","displayName":"ضيف","isGuest":true,"rememberMe":false,"loggedInAt":"2026-11-29T10:00:00.000"}',
        'sadeed_uploaded_files':
            '[{"name":"doc1.pdf","localPath":"","bytes":1024,"chunks":5,"progress":0.25,"uploadedAt":"2026-11-29T10:00:00.000"}]',
        'sadeed_total_questions': 3,
      });

      await tester.pumpWidget(const RagPdfApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('حسابي'));
      await tester.pumpAndSettle();

      expect(find.text('زائر'), findsOneWidget);
      expect(find.text('ملف مرفوع'), findsOneWidget);
      expect(find.text('سؤال مطروح'), findsOneWidget);
      expect(find.text('يوم متتالي'), findsNothing);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(
        find.text('أنت تستخدم التطبيق كضيف. أنشئ حساباً لحفظ ملفك الشخصي.'),
        findsOneWidget,
      );
      expect(find.text('تسجيل الخروج'), findsOneWidget);

      // النقر على تنبيه الضيف يفتح صفحة إنشاء الحساب مباشرة
      await tester.tap(
        find.text('أنت تستخدم التطبيق كضيف. أنشئ حساباً لحفظ ملفك الشخصي.'),
      );
      await tester.pumpAndSettle();
      expect(find.text('إنشاء حساب جديد'), findsOneWidget);
    },
  );

  testWidgets(
    'Library tab shows uploaded documents, opens chat, and deletes with confirmation',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'sadeed_onboarding_completed': true,
        'sadeed_active_session':
            '{"identifier":"guest","displayName":"ضيف","isGuest":true,"rememberMe":false,"loggedInAt":"2026-11-29T10:00:00.000"}',
        'sadeed_uploaded_files':
            '[{"name":"sample_doc.pdf","localPath":"","bytes":80896,"chunks":10,"progress":0.0,"uploadedAt":"2026-11-29T10:00:00.000"}]',
      });

      await tester.pumpWidget(const RagPdfApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('مكتبي'));
      await tester.pumpAndSettle();

      expect(find.text('1 ملف محفوظ على جهازك'), findsOneWidget);
      expect(find.text('sample_doc.pdf'), findsOneWidget);

      // الضغط على أيقونة الحذف يظهر رسالة تأكيد الحذف
      await tester.tap(find.byIcon(Icons.delete_outline_rounded));
      await tester.pumpAndSettle();
      expect(find.text('تأكيد الحذف'), findsOneWidget);

      // تأكيد الحذف
      await tester.tap(find.widgetWithText(FilledButton, 'حذف'));
      await tester.pumpAndSettle();

      expect(find.text('0 ملف محفوظ على جهازك'), findsOneWidget);
      expect(find.text('لا توجد مستندات بعد'), findsOneWidget);
    },
  );

  testWidgets(
    'Uploaded file card displays on Home and tapping it opens Chat interface',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'sadeed_onboarding_completed': true,
        'sadeed_active_session':
            '{"identifier":"guest","displayName":"ضيف","isGuest":true,"rememberMe":false,"loggedInAt":"2026-11-29T10:00:00.000"}',
        'sadeed_uploaded_files':
            '[{"name":"shiraa-idea-w03_261127_171149.pdf","localPath":"","bytes":2048,"chunks":12,"progress":0.0,"uploadedAt":"2026-11-29T10:00:00.000"}]',
      });

      await tester.pumpWidget(const RagPdfApp());
      await tester.pumpAndSettle();

      expect(find.text('عرض الكل'), findsOneWidget);
      expect(find.text('shiraa-idea-w03_261127_171149.pdf'), findsOneWidget);
      expect(find.text('0%'), findsOneWidget);

      await tester.tap(find.text('shiraa-idea-w03_261127_171149.pdf'));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('shiraa-idea-w03_261127_171149.pdf'),
        ),
        findsOneWidget,
      );
      expect(find.text('إجابات من ملفاتك فقط'), findsOneWidget);
      expect(find.text('ماذا تريد أن تعرف؟'), findsOneWidget);
    },
  );

  testWidgets(
    'Tools tab shows all offline tools and Home search filters uploaded files',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'sadeed_onboarding_completed': true,
        'sadeed_active_session':
            '{"identifier":"guest","displayName":"ضيف","isGuest":true,"rememberMe":false,"loggedInAt":"2026-11-29T10:00:00.000"}',
        'sadeed_uploaded_files':
            '[{"name":"alpha_report.pdf","localPath":"","bytes":2048,"chunks":5,"progress":0.0,"uploadedAt":"2026-11-29T10:00:00.000"},{"name":"beta_notes.pdf","localPath":"","bytes":4096,"chunks":8,"progress":0.25,"uploadedAt":"2026-11-29T10:00:00.000"}]',
      });

      await tester.pumpWidget(const RagPdfApp());
      await tester.pumpAndSettle();

      // اختبار البحث في الصفحة الرئيسية
      await tester.enterText(find.byType(TextField), 'beta');
      await tester.pumpAndSettle();
      expect(find.text('نتائج البحث (1)'), findsOneWidget);
      expect(find.text('beta_notes.pdf'), findsOneWidget);
      expect(find.text('alpha_report.pdf'), findsNothing);

      // الانتقال إلى تبويب الأدوات
      await tester.tap(find.text('الأدوات'));
      await tester.pumpAndSettle();

      expect(find.text('كلها تعمل دون إنترنت'), findsOneWidget);
      expect(find.text('متاح'), findsOneWidget);
      expect(find.text('قريباً'), findsNWidgets(4));
    },
  );
}
