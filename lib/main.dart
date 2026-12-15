import 'package:flutter/widgets.dart';

import 'app_bootstrap.dart';
import 'core/log.dart';
import 'demo/demo_mode.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  installErrorHandlers();
  // Startup (opening the database, seeding the demo) happens inside the app,
  // so a failure shows an error with Retry instead of no screen (#72). The
  // demo (and every web build) uses a fresh in-memory database, never the
  // real ledger: see AppBootstrap.openLedger.
  runApp(AppBootstrap(demo: isDemoMode));
}
