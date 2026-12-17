// The real app with sample data, stepping through the App Store screenshots.
// Run by app_store.sh in a simulator: at each screen it prints "SHOT <name>"
// and waits while the script takes the picture.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iphone_duo/iphone_duo.dart';
import 'package:my_little_crm/app.dart';

import 'sample_data.dart';
import 'sample_text.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  WidgetsApp.debugAllowBannerOverride = false;
  final navigator = GlobalKey<NavigatorState>();
  // The device's language (app_store.sh sets it), if the app has it.
  final code = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
  final language = sampleDemo.containsKey(code) ? code : 'en';
  final demo = sampleDemo[language]!;
  runApp(
    MyLittleCrmApp(
      service: await sampleLedger(today: DateTime.now(), language: language),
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

  // The tabs by position, so it works in every language. Phones have a
  // bottom bar, tablets a rail, and the closed iPhone Duo the tabs in the
  // status bar's column.
  const followUps = 1, parties = 2, search = 3;
  Future<void> tab(int index) async {
    final side = find.byType(SideTabBar);
    final bar = find.byType(NavigationBar);
    if (side.evaluate().isNotEmpty) {
      app.widget<SideTabBar>(side).onTap(index);
    } else if (bar.evaluate().isNotEmpty) {
      app.widget<NavigationBar>(bar).onDestinationSelected!(index);
    } else {
      app
          .widget<NavigationRail>(find.byType(NavigationRail))
          .onDestinationSelected!(index);
    }
    await settle();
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
    await tap(find.byType(FloatingActionButton));
  }
  type(find.byKey(const Key('party-name')), demo.party);
  type(find.byKey(const Key('summary')), demo.summary);
  type(
    find.descendant(
      of: find.byKey(const ValueKey('field-contact')),
      matching: find.byType(TextFormField),
    ),
    demo.contact,
  );
  await shoot('02-add-interaction');
  navigator.currentState!.pop();
  await settle();

  await tab(followUps);
  await shoot('03-follow-ups');

  await tab(parties);
  if (!wide) await shoot('04-parties'); // a tablet shows it in the next one
  await tap(find.text('Brightwave Energy'));
  await shoot('05-party-history');
  if (!wide) {
    navigator.currentState!.pop();
    await settle();
  }

  await tab(search);
  type(find.byType(TextField), demo.search);
  await shoot('06-search');
  stdout.writeln('SHOTS DONE');
}
