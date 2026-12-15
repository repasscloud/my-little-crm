import 'package:flutter/material.dart';
import 'package:iphone_duo/iphone_duo.dart';

import 'core/clock.dart';
import 'core/date_format.dart';
import 'demo/demo_banner.dart';
import 'domain/crm_service.dart';
import 'features/shell/app_shell.dart';

export 'features/shell/window_size.dart' show compactMaxWidth, expandedMinWidth;

class MyLittleCrmApp extends StatefulWidget {
  const MyLittleCrmApp({
    super.key,
    this.service,
    this.dateLocale,
    this.demo = false,
    this.navigatorKey,
  });
  final CrmService? service;

  /// Lets code outside the widget tree navigate, e.g. to open the record of a
  /// tapped reminder (#43).
  final GlobalKey<NavigatorState>? navigatorKey;

  /// Shows the demo banner: the data is sample data and is thrown away (#30).
  final bool demo;

  /// Fixes the locale used for dates (tests); null follows the device.
  final String? dateLocale;
  @override
  State<MyLittleCrmApp> createState() => _MyLittleCrmAppState();
}

class _MyLittleCrmAppState extends State<MyLittleCrmApp> {
  late final CrmService _fallback = CrmService.inMemory(
    clock: const SystemClock(),
  );
  CrmService get service => widget.service ?? _fallback;

  @override
  Widget build(BuildContext context) => MaterialApp(
    navigatorKey: widget.navigatorKey,
    title: 'My Little CRM',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff315dce)),
      useMaterial3: true,
    ),
    // DuoScope reads the window's insets (and, on the iPhone Duo, where iOS
    // puts the status bar) once above everything else (#65). The app sets
    // no orientation lock of its own, and DuoScope must not add one.
    builder: (context, child) => DuoScope(
      lockPhonesUpright: false,
      child: DateFormatScope(
        clock: service.clock,
        locale: widget.dateLocale,
        child: widget.demo ? DemoBanner(child: child!) : child!,
      ),
    ),
    home: AppShell(service: service),
  );
}
