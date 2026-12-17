// The real app with sample data, walked through at a person's pace for the
// App Store app preview video. Run by app_preview.sh in a simulator: it prints
// "VIDEO READY" when the first screen is up and "VIDEO DONE" at the end, and
// the script records the screen in between.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/app.dart';

import 'sample_data.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  WidgetsApp.debugAllowBannerOverride = false;
  final navigator = GlobalKey<NavigatorState>();
  runApp(
    MyLittleCrmApp(
      service: await sampleLedger(today: DateTime.now()),
      navigatorKey: navigator,
    ),
  );
  final app = LiveWidgetController(WidgetsBinding.instance);

  Future<void> pause([int ms = 1200]) =>
      Future<void>.delayed(Duration(milliseconds: ms));
  Future<void> tap(Finder finder, [int after = 1200]) async {
    await app.tap(finder.first);
    await pause(after);
  }

  Future<void> tab(String label) => tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
    1800,
  );

  // Types like a person: one character at a time.
  Future<void> type(Finder field, String text) async {
    await tap(field, 300);
    final editable = app.state<EditableTextState>(
      find.descendant(of: field, matching: find.byType(EditableText)).first,
    );
    for (var i = 1; i <= text.length; i++) {
      editable.userUpdateTextEditingValue(
        TextEditingValue(
          text: text.substring(0, i),
          selection: TextSelection.collapsed(offset: i),
        ),
        SelectionChangedCause.keyboard,
      );
      await pause(55);
    }
    await pause(400);
  }

  await pause(4000);
  stdout.writeln('VIDEO READY'); // debugPrint goes to the system log
  await pause(2500);

  // Log a call.
  await tap(find.text('Add interaction'), 900);
  await type(find.byKey(const Key('party-name')), 'Harbour Bank');
  await type(
    find.byKey(const Key('summary')),
    'Called to chase the duplicate charge refund',
  );
  await type(
    find.widgetWithText(TextFormField, 'Contact name (optional)'),
    'Marcus',
  );
  FocusManager.instance.primaryFocus?.unfocus();
  await pause(900);
  await tap(find.text('Save interaction'), 2500);

  // What still needs chasing.
  await tab('Follow-ups');

  // Everything with one company.
  await tab('Parties');
  await tap(find.text('Brightwave Energy'), 3000);
  navigator.currentState!.pop();
  await pause(900);

  // Find it again later.
  await tab('Search');
  await type(find.byType(TextField), 'refund');
  FocusManager.instance.primaryFocus?.unfocus();
  await pause(3000);
  stdout.writeln('VIDEO DONE');
}
