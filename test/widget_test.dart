import 'package:flutter_test/flutter_test.dart';
import 'package:rag_pdf_app/main.dart';

void main() {
  testWidgets('SadidApp launches and renders primary navigation', (WidgetTester tester) async {
    await tester.pumpWidget(const SadidApp());
    await tester.pumpAndSettle();

    // Verify navigation tabs in Arabic
    expect(find.text('الرئيسية'), findsOneWidget);
    expect(find.text('مكتبتي'), findsOneWidget);
    expect(find.text('المساعد'), findsOneWidget);
    expect(find.text('اختبر نفسك'), findsOneWidget);
    expect(find.text('الإنجازات'), findsOneWidget);
  });
}
