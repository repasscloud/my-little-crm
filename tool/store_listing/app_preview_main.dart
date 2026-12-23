// The real app with sample data, walked through at a person's pace for the
// store and YouTube videos. Run by app_preview.sh in an iPhone simulator and
// app_preview_android.sh in an Android emulator: it prints "VIDEO READY" when
// the first screen is up and "VIDEO DONE" at the end, and the script records the
// screen in between. "VIDEO MARK" lines say when each part starts.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/app.dart';

import 'sample_data.dart';

// Android logs print() and drops stdout; on iOS debugPrint goes to the system log.
void say(String line) {
  if (Platform.isAndroid) {
    print(line); // ignore: avoid_print
  } else {
    stdout.writeln(line);
  }
}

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
  say('VIDEO READY');
  await pause(2500);

  // Log a call.
  say('VIDEO MARK log');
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
  say('VIDEO MARK saved');
  await tap(find.text('Save interaction'), 2500);

  // What still needs chasing.
  say('VIDEO MARK followups');
  await tab('Follow-ups');

  // Everything with one company.
  say('VIDEO MARK parties');
  await tab('Parties');
  say('VIDEO MARK history');
  await tap(find.text('Brightwave Energy'), 3000);
  say('VIDEO MARK back');
  navigator.currentState!.pop();
  await pause(900);

  // Find it again later.
  say('VIDEO MARK search');
  await tab('Search');
  await type(find.byType(TextField), 'refund');
  FocusManager.instance.primaryFocus?.unfocus();
  await pause(3000);
  say('VIDEO DONE');
}
