import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knr_dream_homes_erp4/data/app_state.dart';
import 'package:knr_dream_homes_erp4/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('KNR Dream Homes ERP app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const KnrApp());
    await tester.pumpAndSettle();

    expect(find.textContaining('KNR'), findsWidgets);
    expect(find.text('LOGIN'), findsOneWidget);
    expect(find.byTooltip('Switch to Dark Mode'), findsOneWidget);
  });

  testWidgets('theme can be toggled repeatedly without duplicate keys',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    appState.themeModeNotifier.value = ThemeMode.light;

    await tester.pumpWidget(const KnrApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('LOGIN'));
    await tester.pumpAndSettle();
    expect(find.text('Select Login Type'), findsOneWidget);

    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byTooltip('Switch to Dark Mode'));
      await tester.pumpAndSettle();
      expect(find.text('Select Login Type'), findsOneWidget);
      expect(
        Theme.of(tester.element(find.byType(Scaffold))).scaffoldBackgroundColor,
        const Color(0xFF101820),
      );
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
        isNull,
      );
      expect(
        Theme.of(tester.element(find.byType(Scaffold))).brightness,
        Brightness.dark,
      );

      await tester.tap(find.byTooltip('Switch to Light Mode'));
      await tester.pumpAndSettle();
      expect(find.text('Select Login Type'), findsOneWidget);
      expect(
        Theme.of(tester.element(find.byType(Scaffold))).scaffoldBackgroundColor,
        Colors.white,
      );
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
        isNull,
      );
      expect(
        Theme.of(tester.element(find.byType(Scaffold))).brightness,
        Brightness.light,
      );
    }

    expect(tester.takeException(), isNull);
  });
}