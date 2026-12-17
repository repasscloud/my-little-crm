// The real app with sample data, stepping through the App Store screenshots.
// Run by app_store.sh in a simulator: at each screen it prints "SHOT <name>"
// and waits while the script takes the picture.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iphone_duo/iphone_duo.dart';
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

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 1500));
  Future<void> shoot(String name) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await settle();
    stdout.writeln('SHOT $name'); // debugPrint goes to the system log
    await Future<void>.delayed(const Duration(seconds: 5));
  }

  Future<void> tap(Finder finder) async {
    await app.tap(finder.first);
    await settle();
  }

  // Phones have a bottom bar, tablets a rail, and the closed iPhone Duo the
  // tabs in the status bar's column.
  const tabs = ['Interactions', 'Follow-ups', 'Parties', 'Search'];
  Future<void> tab(String label) async {
    final side = find.byType(SideTabBar);
    if (side.evaluate().isNotEmpty) {
      app.widget<SideTabBar>(side).onTap(tabs.indexOf(label));
      await settle();
      return;
    }
    final bar = find.byType(NavigationBar).evaluate().isEmpty
        ? find.byType(NavigationRail)
        : find.byType(NavigationBar);
    await tap(find.descendant(of: bar, matching: find.text(label)));
  }

  void type(Finder field, String text) {
    final editable = app.state<EditableTextState>(
      find.descendant(of: field, matching: find.byType(EditableText)).first,
    );
    editable.userUpdateTextEditingValue(
      TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      ),
      SelectionChangedCause.keyboard,
    );
  }

  await Future<void>.delayed(const Duration(seconds: 4));
  final wide =
      find.byType(NavigationBar).evaluate().isEmpty &&
      find.byType(SideTabBar).evaluate().isEmpty;
  // On a tablet, fill the pane beside the list.
  if (wide) await tap(find.text('Brightwave Energy'));
  await shoot('01-interactions');

  // The closed iPhone Duo's Add is a round button in the side column.
  final duoAdd = find.widgetWithIcon(SideToolbarButton, Icons.add);
  if (duoAdd.evaluate().isNotEmpty) {
    app.widget<SideToolbarButton>(duoAdd.first).onPressed!();
    await settle();
  } else {
    await tap(find.text('Add interaction'));
  }
  type(find.byKey(const Key('party-name')), 'Harbour Bank');
  type(
    find.byKey(const Key('summary')),
    'Called to chase the duplicate charge refund',
  );
  type(find.widgetWithText(TextFormField, 'Contact name (optional)'), 'Marcus');
  await shoot('02-add-interaction');
  navigator.currentState!.pop();
  await settle();

  await tab('Follow-ups');
  await shoot('03-follow-ups');

  await tab('Parties');
  if (!wide) await shoot('04-parties'); // a tablet shows it in the next one
  await tap(find.text('Brightwave Energy'));
  await shoot('05-party-history');
  if (!wide) {
    navigator.currentState!.pop();
    await settle();
  }

  await tab('Search');
  type(find.byType(TextField), 'refund');
  await shoot('06-search');
  stdout.writeln('SHOTS DONE');
}
