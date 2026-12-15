import '../../core/clock.dart';
import '../../domain/ledger_backup.dart';
import 'app_database.dart';

/// The web build keeps everything in memory: there is nothing to back up.
LedgerBackup? localLedgerBackup(
  AppDatabase database, {
  Clock clock = const SystemClock(),
}) => null;
