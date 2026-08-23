import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// sukoon.db — tracker + qaza history. Nothing here ever leaves the phone.
///
/// SCHEMA CHANGES: bump [schemaVersion], write a hand-written migration in
/// [_upgrade], and add an upgrade-path test. Never edit an old version's
/// CREATE in place once testers have the app installed.
class AppDb {
  AppDb._();

  /// v1 → closed-test build.
  /// v2 → qaza_missed table: the tracker's contribution to the qaza ledger
  ///      became *derived* (one row per missed prayer) instead of a mutated
  ///      counter, which is what made the old count creep up on every app
  ///      launch. See [_upgrade] and QazaRepository.
  static const schemaVersion = 2;
  static Database? _db;

  static Future<Database> get() async {
    _db ??= await openDatabase(
      join(await getDatabasesPath(), 'sukoon.db'),
      version: schemaVersion,
      onCreate: _create,
      onUpgrade: _upgrade,
    );
    return _db!;
  }

  static Future<void> _create(Database db, int version) async {
    // Daily check-off: status = prayed | jamaat | missed.
    // auto = 1 when the app marked the miss itself (window closed, nothing
    // logged) rather than the user tapping it. Provenance only — a row is a
    // row as far as the ledger is concerned.
    await db.execute('CREATE TABLE prayer_log('
        'date TEXT NOT NULL, '
        'prayer TEXT NOT NULL, '
        'status TEXT NOT NULL, '
        'auto INTEGER NOT NULL DEFAULT 0, '
        'PRIMARY KEY(date, prayer))');

    // Period mode days (women) — excluded from streaks and stats.
    await db.execute('CREATE TABLE period_day(date TEXT PRIMARY KEY)');

    // Qaza ledger: one row per prayer type (fajr..isha, witr).
    // initial_owed is the wizard/manual estimate ONLY. The tracker never
    // touches it — see qaza_missed.
    await db.execute('CREATE TABLE qaza_state('
        'prayer TEXT PRIMARY KEY, '
        'initial_owed INTEGER NOT NULL, '
        'repaid INTEGER NOT NULL DEFAULT 0)');

    // Every "+N repaid" action (for undo, daily totals, plan streak).
    await db.execute('CREATE TABLE qaza_log('
        'id INTEGER PRIMARY KEY AUTOINCREMENT, '
        'date TEXT NOT NULL, '
        'prayer TEXT NOT NULL, '
        'count INTEGER NOT NULL)');

    // One row per prayer the tracker knows was missed. The primary key is
    // what makes the ledger idempotent: re-running reconciliation a thousand
    // times can only ever produce the same set of rows.
    await db.execute('CREATE TABLE qaza_missed('
        'date TEXT NOT NULL, '
        'prayer TEXT NOT NULL, '
        'PRIMARY KEY(date, prayer))');
    await db.execute(
        'CREATE INDEX idx_qaza_missed_prayer ON qaza_missed(prayer)');

    await db.execute('CREATE TABLE achievements('
        'id TEXT PRIMARY KEY, '
        'unlocked_at TEXT NOT NULL)');
  }

  static Future<void> _upgrade(Database db, int from, int to) async {
    if (from < 2) await _v1ToV2(db);
  }

  /// v1 stored tracker misses by incrementing `qaza_state.initial_owed`, which
  /// left no record of *which* prayer on *which* day was counted. v2 stores
  /// the rows and derives the count.
  ///
  /// Carrying existing installs over without changing anyone's total:
  ///   1. `pending_missed` rows were never folded into a counter → copy them
  ///      across as-is (net zero).
  ///   2. `prayer_log` rows with status='missed' and no matching pending row
  ///      HAD been folded → copy them across AND take 1 back off the counter,
  ///      so the derived total lands on exactly the number the user sees today.
  ///   3. Isha misses in (2) also incremented witr in v1 → mirror both.
  ///
  /// What this cannot recover: v1's auto-detect incremented the counter
  /// without writing any prayer_log row, so those increments left no trace and
  /// no way to tell them apart from a wizard estimate. Whatever inflation they
  /// caused stays in initial_owed; the user corrects it once in the ledger
  /// editor and it can never drift again. Documented in docs/PROJECT_STATE.md.
  static Future<void> _v1ToV2(Database db) async {
    await db.execute('ALTER TABLE prayer_log '
        'ADD COLUMN auto INTEGER NOT NULL DEFAULT 0');

    await db.execute('CREATE TABLE qaza_missed('
        'date TEXT NOT NULL, '
        'prayer TEXT NOT NULL, '
        'PRIMARY KEY(date, prayer))');
    await db.execute(
        'CREATE INDEX idx_qaza_missed_prayer ON qaza_missed(prayer)');

    // (1) unfolded marks — straight copy.
    await db.execute('INSERT OR IGNORE INTO qaza_missed(date, prayer) '
        'SELECT date, prayer FROM pending_missed');

    // (2)+(3) folded marks — copy, then unwind the counter by the same amount.
    final folded = await db.rawQuery(
      'SELECT p.date AS date, p.prayer AS prayer FROM prayer_log p '
      "WHERE p.status = 'missed' AND NOT EXISTS ("
      '  SELECT 1 FROM pending_missed m '
      '  WHERE m.date = p.date AND m.prayer = p.prayer)',
    );
    final unwind = <String, int>{};
    for (final row in folded) {
      final date = row['date'] as String;
      final prayer = row['prayer'] as String;
      await db.insert(
        'qaza_missed',
        {'date': date, 'prayer': prayer},
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
      unwind[prayer] = (unwind[prayer] ?? 0) + 1;
      if (prayer == 'isha') {
        await db.insert(
          'qaza_missed',
          {'date': date, 'prayer': 'witr'},
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
        unwind['witr'] = (unwind['witr'] ?? 0) + 1;
      }
    }
    for (final e in unwind.entries) {
      // max(0, initial_owed − n): the same n comes straight back as derived
      // rows, so the visible total is unchanged.
      await db.rawUpdate(
        'UPDATE qaza_state SET initial_owed = '
        'CASE WHEN initial_owed - ? < 0 THEN 0 ELSE initial_owed - ? END '
        'WHERE prayer = ?',
        [e.value, e.value, e.key],
      );
    }

    await db.execute('DROP TABLE pending_missed');
  }

  /// Test hook — lets tests inject an in-memory database.
  static void debugSetDatabase(Database db) => _db = db;

  /// Test hook — creates the CURRENT schema, so ledger tests run against the
  /// same DDL a fresh install gets.
  static Future<void> debugCreate(Database db) => _create(db, schemaVersion);

  /// Test hook — builds the exact v1 schema so the upgrade path can be tested
  /// against what shipped, not against a paraphrase of it.
  static Future<void> debugCreateV1(Database db) async {
    await db.execute('CREATE TABLE prayer_log('
        'date TEXT NOT NULL, '
        'prayer TEXT NOT NULL, '
        'status TEXT NOT NULL, '
        'PRIMARY KEY(date, prayer))');
    await db.execute('CREATE TABLE period_day(date TEXT PRIMARY KEY)');
    await db.execute('CREATE TABLE qaza_state('
        'prayer TEXT PRIMARY KEY, '
        'initial_owed INTEGER NOT NULL, '
        'repaid INTEGER NOT NULL DEFAULT 0)');
    await db.execute('CREATE TABLE qaza_log('
        'id INTEGER PRIMARY KEY AUTOINCREMENT, '
        'date TEXT NOT NULL, '
        'prayer TEXT NOT NULL, '
        'count INTEGER NOT NULL)');
    await db.execute('CREATE TABLE pending_missed('
        'date TEXT NOT NULL, '
        'prayer TEXT NOT NULL, '
        'PRIMARY KEY(date, prayer))');
    await db.execute('CREATE TABLE achievements('
        'id TEXT PRIMARY KEY, '
        'unlocked_at TEXT NOT NULL)');
  }

  /// Test hook — runs the real migration under test.
  static Future<void> debugUpgrade(Database db, int from, int to) =>
      _upgrade(db, from, to);
}
