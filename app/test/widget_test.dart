import 'package:flutter_test/flutter_test.dart';
import 'package:knr_dream_homes_erp4/main.dart';

void main() {
  testWidgets('KNR Dream Homes ERP app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const KnrApp());
    await tester.pumpAndSettle();

    expect(find.textContaining('KNR'), findsWidgets);
    expect(find.text('LOGIN'), findsOneWidget);
  });
}