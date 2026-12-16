import 'package:flutter/material.dart';
import 'package:iphone_duo/iphone_duo.dart';

import 'core/clock.dart';
import 'core/date_format.dart';
import 'core/l10n.dart';
import 'core/theme/app_theme.dart';
import 'demo/demo_banner.dart';
import 'domain/crm_service.dart';
import 'domain/settings.dart';
import 'features/settings/settings.dart';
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
  Widget build(BuildContext context) {
    final settings = SettingsScope.maybeOf(context);
    return settings == null
        ? _app(AppSettings.defaults)
        : ValueListenableBuilder(
            valueListenable: settings,
            builder: (context, value, _) => _app(value),
          );
  }

  /// The locale for dates: the fixed one (tests); else the chosen language,
  /// unless the device already uses it, as its region (en-AU) knows better.
  String? _dateLocale(String? language) {
    if (widget.dateLocale != null || language == null) return widget.dateLocale;
    final device = WidgetsBinding.instance.platformDispatcher.locale;
    return device.languageCode == language ? null : language;
  }

  /// The app in the chosen language and appearance, or the device's.
  Widget _app(AppSettings settings) => MaterialApp(
    navigatorKey: widget.navigatorKey,
    locale: appLanguages.containsKey(settings.language)
        ? Locale(settings.language!)
        : null,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    title: 'My Little CRM',
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: switch (settings.appearance) {
      AppAppearance.system => ThemeMode.system,
      AppAppearance.light => ThemeMode.light,
      AppAppearance.dark => ThemeMode.dark,
    },
    // DuoScope reads the window's insets (and, on the iPhone Duo, where iOS
    // puts the status bar) once above everything else (#65). The app sets
    // no orientation lock of its own, and DuoScope must not add one.
    builder: (context, child) => DuoScope(
      lockPhonesUpright: false,
      child: DateFormatScope(
        clock: service.clock,
        locale: _dateLocale(settings.language),
        child: widget.demo ? DemoBanner(child: child!) : child!,
      ),
    ),
    home: AppShell(service: service),
  );
}
