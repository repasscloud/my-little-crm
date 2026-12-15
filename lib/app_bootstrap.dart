import 'package:flutter/material.dart';

import 'core/l10n.dart';

import 'app.dart';
import 'core/clock.dart';
import 'data/local/ledger_backup.dart';
import 'core/log.dart';
import 'data/local/app_database.dart';
import 'data/local/attachment_opener.dart';
import 'data/local/interaction_repository.dart';
import 'data/local/party_repository.dart';
import 'demo/demo_data.dart';
import 'domain/crm_service.dart';

/// A step that runs once the database is open and the service is built,
/// before the app is shown (for example scheduling reminders). If it throws,
/// startup fails and can be retried like any other startup error.
typedef StartupStep = Future<void> Function(CrmService service);

/// Opens the ledger, builds the service and (in the demo) seeds sample data,
/// then shows the app (#72). Until then it shows an accessible loading state;
/// if anything fails it shows a generic error with a Retry button.
///
/// A failed attempt closes whatever it opened. The database is never reset,
/// and a failure never switches to the demo: a retry opens the same file (or,
/// in the demo and on the web, a new in-memory database).
class AppBootstrap extends StatefulWidget {
  const AppBootstrap({
    super.key,
    required this.demo,
    this.clock = const SystemClock(),
    this.openDatabase,
    this.seed,
    this.onReady = const [],
    this.navigatorKey,
    this.wrapApp,
  });

  /// The demo: an in-memory database seeded with sample records (#30).
  final bool demo;
  final Clock clock;

  /// Opens the database; defaults to [openLedger]. Tests inject failures.
  final Future<AppDatabase> Function()? openDatabase;

  /// Fills a new database; defaults to the demo sample data in the demo and
  /// nothing otherwise.
  final StartupStep? seed;

  /// Runs in order after [seed], before the app is shown.
  final List<StartupStep> onReady;

  /// The app's navigator, for opening records from outside the widget tree
  /// (a tapped reminder).
  final GlobalKey<NavigatorState>? navigatorKey;

  /// Wraps the ready app, for scopes that need the service (reminders).
  final Widget Function(CrmService service, Widget app)? wrapApp;

  /// The demo (and every web build) never touches the real ledger file.
  static Future<AppDatabase> openLedger({required bool demo}) =>
      demo ? AppDatabase.inMemory() : AppDatabase.open();

  /// Shown when startup fails. Deliberately generic: no paths or records.
  static const failureMessage =
      'My Little CRM could not open your records. Nothing has been changed '
      'or deleted. Please try again.';

  @override
  State<AppBootstrap> createState() => _AppBootstrapState();
}

class _AppBootstrapState extends State<AppBootstrap> {
  AppDatabase? _database;
  CrmService? _service;
  bool _running = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _database?.close();
    super.dispose();
  }

  /// One attempt at a time: taps while an attempt runs are ignored.
  Future<void> _start() async {
    if (_running || _service != null) return;
    setState(() {
      _running = true;
      _failed = false;
    });
    AppDatabase? database;
    try {
      database =
          await (widget.openDatabase ??
              () => AppBootstrap.openLedger(demo: widget.demo))();
      try {
        // No undo can still need the files of deleted records.
        await database.purgeAttachmentContents();
        if (!widget.demo && widget.openDatabase == null) {
          await clearOpenedAttachments();
        }
      } catch (error, stackTrace) {
        logError('Dropping unused attachments', error, stackTrace);
      }
      final service = CrmService(
        parties: LocalPartyRepository(database, clock: widget.clock),
        interactions: LocalInteractionRepository(database, clock: widget.clock),
        clock: widget.clock,
        backup: localLedgerBackup(database, clock: widget.clock),
      );
      final seed = widget.seed ?? (widget.demo ? seedDemoLedger : null);
      await seed?.call(service);
      for (final step in widget.onReady) {
        await step(service);
      }
      if (!mounted) {
        await database.close();
        return;
      }
      setState(() {
        _database = database;
        _service = service;
        _running = false;
      });
    } catch (error, stackTrace) {
      logError('Startup failed', error, stackTrace);
      try {
        await database?.close();
      } catch (closeError, closeStack) {
        logError(
          'Closing the database after a failed startup',
          closeError,
          closeStack,
        );
      }
      if (mounted) {
        setState(() {
          _running = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = _service;
    if (service != null) {
      final app = MyLittleCrmApp(
        service: service,
        demo: widget.demo,
        navigatorKey: widget.navigatorKey,
      );
      return widget.wrapApp?.call(service, app) ?? app;
    }
    return MaterialApp(
      title: 'My Little CRM',
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff315dce)),
        useMaterial3: true,
      ),
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Builder(
                builder: (context) =>
                    _failed ? _error(context) : _loading(context),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _loading(BuildContext context) => Semantics(
    liveRegion: true,
    label: context.l10n.openingRecords,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircularProgressIndicator(),
        SizedBox(height: 16),
        ExcludeSemantics(child: Text('${context.l10n.openingRecords}…')),
      ],
    ),
  );

  Widget _error(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 420),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.error_outline,
          size: 48,
          color: Theme.of(context).colorScheme.error,
          semanticLabel: context.l10n.error,
        ),
        const SizedBox(height: 16),
        Semantics(
          liveRegion: true,
          child: Text(context.l10n.startupFailed, textAlign: TextAlign.center),
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: _running ? null : _start,
          icon: const Icon(Icons.refresh),
          label: Text(context.l10n.tryAgain),
        ),
      ],
    ),
  );
}
