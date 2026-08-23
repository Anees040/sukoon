import 'package:sukoon/constants.dart';
import 'package:sukoon/core/dates.dart';
import 'package:sukoon/core/prefs.dart';
import 'package:sukoon/data/pending_log_service.dart';
import 'package:sukoon/data/prayer_log_repository.dart';
import 'package:sukoon/data/qaza_repository.dart';
import 'package:sukoon/prayer/prayer_service.dart';
import 'package:sukoon/prayer/prayer_window.dart';

/// Turns "the user never logged this prayer and its time has gone" into a
/// missed row — once, permanently, and without ever guessing about days the
/// user did not have the app.
///
/// This runs on launch and on resume rather than from the tracker screen, so
/// the qaza count stays right whether or not that tab is ever opened. It is
/// safe to call as often as you like: every write is either an INSERT that the
/// primary key rejects on the second attempt, or a reconciliation that
/// converges on the same set of rows.
///
/// It also owns the drain of notification taps ([PendingLogService]), so that
/// ordering is guaranteed for every caller instead of depending on which
/// lifecycle observer happens to run first.
class AutoMissService {
  AutoMissService._();

  /// Coalesces overlapping sweeps. AppShell (launch + resume) and the tracker
  /// screen both ask for one, often in the same frame; they should share a
  /// single pass rather than race each other through the same reads.
  static Future<bool>? _inFlight;

  /// Sweeps everything from the cursor up to now.
  /// Returns true when something in the ledger actually changed.
  static Future<bool> run() {
    final existing = _inFlight;
    if (existing != null) return existing;
    final started = _run();
    _inFlight = started;
    return started.whenComplete(() {
      if (_inFlight == started) _inFlight = null;
    });
  }

  static Future<bool> _run() async {
    // Notification taps come first, always. A prayer the user logged from the
    // lock screen must be in the tracker BEFORE the sweep below decides what
    // lapsed unlogged — otherwise it lands as a miss, adds a qaza, and the tap
    // only undoes it on the pass after that.
    final applied = await PendingLogService.drain();
    for (final date in applied) {
      await reconcileDay(date);
    }
    final drained = applied.isNotEmpty;

    final now = DateTime.now();
    final today = dateOnly(now);
    final todayKey = dateKey(today);

    // First ever launch: today is day one. Nothing before it is ours to judge.
    var startKey = Prefs.trackingStart;
    if (startKey == null) {
      await Prefs.setTrackingStart(todayKey);
      startKey = todayKey;
    }

    var from = parseDateKey(startKey) ?? today;

    // Resume after the last fully-closed day we already handled.
    final throughKey = Prefs.autoMissThrough;
    if (throughKey != null) {
      final resume = parseDateKey(throughKey);
      if (resume != null) {
        final next = resume.add(const Duration(days: 1));
        if (next.isAfter(from)) from = next;
      }
    }

    // Bound the work if the app has not been opened for a very long time. Days
    // older than this are left alone rather than invented.
    final earliest =
        today.subtract(const Duration(days: Defaults.autoMissMaxCatchupDays));
    if (from.isBefore(earliest)) from = earliest;
    if (from.isAfter(today)) return drained;

    final dayCount = today.difference(from).inDays + 1;
    // One extra day of times: Isha's window ends at the NEXT day's Fajr.
    final times = PrayerService.range(
      from: from,
      count: dayCount + 1,
      lat: Prefs.lat,
      lng: Prefs.lng,
      method: Prefs.method,
      madhab: Prefs.madhab,
    );

    final fromKey = dateKey(from);
    final logs = await PrayerLogRepository.since(fromKey);
    final periods = await PrayerLogRepository.periodDaysSince(fromKey);
    final witr = Prefs.witrEnabled;

    final reconciles = <DayReconcile>[];
    String? sweptThrough;

    for (var i = 0; i < dayCount; i++) {
      final dayTimes = times[i];
      final key = dateKey(dayTimes.day);
      final ends = PrayerService.windowEndsFor(dayTimes, times[i + 1]);
      final excused = periods.contains(key);
      final statuses = <String, String?>{...?logs[key]};

      if (!excused) {
        final lapsed = lapsedUnlogged(
          windowEnds: ends,
          statuses: statuses,
          now: now,
        );
        for (final prayer
            in await PrayerLogRepository.markMissedIfUnlogged(key, lapsed)) {
          statuses[prayer] = PrayerStatus.missed;
        }
      }

      reconciles.add(DayReconcile(
        date: key,
        statuses: statuses,
        excused: excused,
        witrEnabled: witr,
      ));

      if (!dayFullyLapsed(windowEnds: ends, now: now)) {
        // Days are in order, so every later day is still wide open too.
        break;
      }
      sweptThrough = key;
    }

    final changed = await QazaRepository.reconcileDates(reconciles);
    if (sweptThrough != null) await Prefs.setAutoMissThrough(sweptThrough);
    return changed || drained;
  }

  /// Re-derives the ledger for a single day from whatever the log now says.
  /// The tracker calls this after every tap, so a correction is applied the
  /// moment it is made instead of waiting for the next sweep.
  static Future<void> reconcileDay(String date) async {
    final statuses = await PrayerLogRepository.day(date);
    final excused = await PrayerLogRepository.isPeriodDay(date);
    await QazaRepository.reconcileDate(DayReconcile(
      date: date,
      statuses: Map<String, String?>.from(statuses),
      excused: excused,
      witrEnabled: Prefs.witrEnabled,
    ));
  }
}
