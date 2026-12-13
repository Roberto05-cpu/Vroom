import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables.dart';

export 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [
  Profiles,
  Vehicles,
  Bookings,
  Payments,
  Cautions,
  Inspections,
  Drivers,
  Reviews,
  Checkpoints,
  AuditLogs,
  AppNotifications,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_open());

  @override
  int get schemaVersion => 1;
}

QueryExecutor _open() {
  return driftDatabase(
    name: 'mobilo',
    web: DriftWebOptions(
      sqlite3Wasm: Uri.parse('sqlite3.wasm'),
      driftWorker: Uri.parse('drift_worker.js'),
    ),
  );
}
