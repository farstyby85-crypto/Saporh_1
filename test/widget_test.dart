import 'package:flutter_test/flutter_test.dart';
import 'package:sabora/main.dart';

void main() {
  testWidgets('Sabora onboarding shows brand and enter CTA', (tester) async {
    await tester.pumpWidget(const SaboraApp());
    await tester.pump(const Duration(milliseconds: 950));

    expect(find.text('صبورا'), findsWidgets);
    expect(find.text('ادخل إلى المجتمع'), findsOneWidget);

    await tester.tap(find.text('ادخل إلى المجتمع'));
    await tester.pumpAndSettle();

    expect(find.text('الرئيسية'), findsOneWidget);
    expect(find.text('الدورات'), findsOneWidget);
    expect(find.text('النقاشات'), findsOneWidget);
    expect(find.text('حسابي'), findsOneWidget);
  });
}
