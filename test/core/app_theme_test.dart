import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/app.dart';
import 'package:my_little_crm/core/clock.dart';
import 'package:my_little_crm/core/theme/app_theme.dart';
import 'package:my_little_crm/domain/crm_service.dart';

void main() {
  test('light and dark schemes come from the same blue seed', () {
    expect(AppTheme.light.colorScheme.brightness, Brightness.light);
    expect(AppTheme.dark.colorScheme.brightness, Brightness.dark);
    expect(
      AppTheme.light.colorScheme,
      ColorScheme.fromSeed(seedColor: const Color(0xff315dce)),
    );
  });

  test('keyboard focus draws a ring on buttons, in both themes', () {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      for (final style in [
        theme.textButtonTheme.style!,
        theme.filledButtonTheme.style!,
        theme.outlinedButtonTheme.style!,
        theme.iconButtonTheme.style!,
      ]) {
        final ring = style.side!.resolve({WidgetState.focused});
        expect(ring?.color, theme.colorScheme.primary);
        expect(ring?.width, 2);
      }
    }
  });

  for (final brightness in Brightness.values) {
    testWidgets('the app follows the system ${brightness.name} setting', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pumpWidget(
        MyLittleCrmApp(
          service: CrmService.inMemory(clock: FixedClock(DateTime.utc(2026))),
        ),
      );
      await tester.pumpAndSettle();
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.system);
      expect(
        Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
        brightness,
      );
    });
  }
}
