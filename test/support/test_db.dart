/// TEST-ONLY: gives `flutter test` a real SQLite engine, so schema migrations
/// and the qaza ledger are exercised against the same SQL the phone runs.
///
/// Nothing here is imported by lib/ — it never reaches the APK.
library;

import 'dart:async';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

bool _inited = false;

/// Call once from `setUpAll` before touching any database.
void initTestDatabase() {
  if (_inited) return;
  _inited = true;
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
}

/// A fresh in-memory database. Each test gets its own.
Future<Database> openMemoryDb({
  int? version,
  FutureOr<void> Function(Database db, int version)? onCreate,
}) =>
    databaseFactory.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(version: version, onCreate: onCreate),
    );
