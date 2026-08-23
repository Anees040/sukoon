import 'dart:convert';

import 'package:sukoon/core/l10n_ext.dart';
import 'package:sukoon/core/prefs.dart';
import 'package:sukoon/l10n/gen/app_localizations.dart';
import 'package:sukoon/native/alarms_channel.dart';
import 'package:sukoon/prayer/jamat_offset.dart';
import 'package:sukoon/prayer/prayer_service.dart';
import 'package:sukoon/prayer/schedule_payload.dart';

/// Recomputes the 7-day schedule from Prefs and pushes it to the native
/// side. Call on app start, on resume, and after any settings change that
/// affects times, toggles, duration, location, language or reminders.
///
/// Cheap (<10 ms of math) — safe to call generously.
class ScheduleSync {
  ScheduleSync._();

  static Future<void> push(AppLocalizations l10n) async {
    final now = DateTime.now();
    final days = PrayerService.range(
      from: now,
      count: 7,
      lat: Prefs.lat,
      lng: Prefs.lng,
      method: Prefs.method,
      madhab: Prefs.madhab,
    );

    // Fold in any "+15m"/"+30m" taps from the silence notification BEFORE the
    // offsets below are read, so the schedule we push already reflects them.
    if (days.isNotEmpty) {
      await _learnJamatDelays(days.first.toMap());
    }

    // Apply per-prayer jamat offset: shift each prayer's start time so
    // auto-silent fires at jamat time, not raw adhan time.
    final offsetDayMaps = <Map<String, DateTime>>[];
    for (final d in days) {
      final raw = d.toMap();
      final adjusted = <String, DateTime>{};
      for (final key in raw.keys) {
        final adhan = raw[key]!;
        final offset = Prefs.jamatOffset(key, adhan);
        adjusted[key] = adhan.add(Duration(minutes: offset));
      }
      offsetDayMaps.add(adjusted);
    }

    final instants = buildInstants(
      dayMaps: offsetDayMaps,
      isEnabled: (k) => Prefs.masterEnabled && Prefs.prayerEnabled(k),
      silenceMinutes: Prefs.silenceMinutes,
      now: now,
      titleBuilder: (k, s, e) =>
          l10n.notifSilenceTitle(prayerName(l10n, k)),
      bodyBuilder: (k, s, e) =>
          l10n.notifSilenceBody(formatTime(l10n.localeName, e)),
      preTitleBuilder: (k, s, e) =>
          l10n.notifPreAzanTitle(prayerName(l10n, k)),
      preBodyBuilder: (k, s, e) => l10n.notifPreAzanBody(
          prayerName(l10n, k), formatTime(l10n.localeName, s)),
    );

    final payload = buildSchedulePayload(
      instants: instants,
      silenceMinutes: Prefs.silenceMinutes,
      masterEnabled: Prefs.masterEnabled,
      notifEnabled: Prefs.notifEnabled,
      preAzanMinutes: Prefs.preAzanMinutes,
      reminderEnabled: Prefs.reminderEnabled,
      reminderHour: Prefs.reminderHour,
      reminderMinute: Prefs.reminderMinute,
      reminderTitle: l10n.notifReminderTitle,
      reminderBody: l10n.notifReminderBody,
      endNowLabel: l10n.endNow,
      delay15Label: l10n.notifDelay15,
      delay30Label: l10n.notifDelay30,
    );

    await AlarmsChannel.syncSchedule(jsonEncode(payload));
  }

  /// Apply jamat delays tapped on the silence notification while the app was
  /// closed.
  ///
  /// The receiver queues raw minute counts because it cannot resolve the
  /// *effective* offset (`Prefs.jamatOffset` snaps Zuhr/Isha to the next half
  /// hour and defaults Fajr to 50 with nothing stored) and cannot see Dart's
  /// in-memory prefs cache. It used to write Flutter's prefs directly, reading
  /// a missing value as 0 and overwriting a real 50-minute Fajr offset with 15.
  static Future<void> _learnJamatDelays(
    Map<String, DateTime> todayAdhans,
  ) async {
    final pending = await AlarmsChannel.drainPendingOffsets();
    for (final entry in pending.entries) {
      final adhan = todayAdhans[entry.key];
      if (adhan == null) continue; // unknown key — drop it rather than guess
      await Prefs.setJamatOffset(
        entry.key,
        learnJamatOffset(
          effective: Prefs.jamatOffset(entry.key, adhan),
          delayMinutes: entry.value,
        ),
      );
    }
  }
}
