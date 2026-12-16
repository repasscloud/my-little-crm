import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/app.dart';
import 'package:my_little_crm/domain/crm_service.dart';

void main() {
  testWidgets('the header shows the logo on desktop only', (tester) async {
    final header = find.descendant(
      of: find.byType(AppBar),
      matching: find.byType(Image),
    );
    await tester.pumpWidget(MyLittleCrmApp(service: CrmService.inMemory()));
    await tester.pumpAndSettle();
    expect(find.text('My Little CRM'), findsOneWidget);
    final desktop = {
      TargetPlatform.macOS,
      TargetPlatform.windows,
      TargetPlatform.linux,
    }.contains(defaultTargetPlatform);
    expect(header, desktop ? findsOneWidget : findsNothing);
  }, variant: TargetPlatformVariant.all());
}
