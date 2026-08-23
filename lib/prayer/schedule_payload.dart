/// Builds the JSON payload Dart pushes to the native side
/// (MethodChannel sukoon/alarms → native SharedPreferences "sukoon_state").
///
/// PURE DART — no Flutter imports — unit tested in
/// test/schedule_payload_test.dart. Keep it that way.
library;

import 'package:sukoon/constants.dart';

/// One day of prayer start times plus the tracker day they belong to.
///
/// The date matters for log reminders: a "did you pray Zuhr?" tap has to write
/// into the right row of the tracker, and the Kotlin receiver has no calendar
/// logic of its own — Dart tells it which day each nudge is about.
class ScheduleDay {
  const ScheduleDay({required this.date, required this.times});

  /// yyyy-MM-dd, matching the tracker/qaza row keys.
  final String date;

  /// Prayer key → start time. Already shifted by the user's jamat offset by
  /// the time it reaches here.
  final Map<String, DateTime> times;
}

/// A single silence window: DND on at [startMillis], ringer restored at
/// [endMillis]. Notification strings are pre-localized by Dart because the
/// Kotlin receivers have no access to Flutter localization.
class PrayerInstant {
  const PrayerInstant({
    required this.prayer,
    required this.startMillis,
    required this.endMillis,
    required this.notifTitle,
    required this.notifBody,
    this.preTitle,
    this.preBody,
  });

  final String prayer;
  final int startMillis;
  final int endMillis;
  final String notifTitle;
  final String notifBody;

  /// Pre-azan reminder strings (used only when payload preAzanMinutes > 0).
  final String? preTitle;
  final String? preBody;

  Map<String, Object?> toJson() => {
        'prayer': prayer,
        'start': startMillis,
        'end': endMillis,
        'notifTitle': notifTitle,
        'notifBody': notifBody,
        if (preTitle != null) 'preTitle': preTitle,
        if (preBody != null) 'preBody': preBody,
      };
}

/// A "did you pray X?" nudge, shown a few minutes after the prayer's silence
/// window closes — i.e. once the user is likely back from the masjid.
///
/// Carries [date] so the notification's quick actions can write the right
/// tracker row even if the phone is not opened for days.
class LogReminder {
  const LogReminder({
    required this.prayer,
    required this.date,
    required this.atMillis,
    required this.title,
  });

  final String prayer;
  final String date;
  final int atMillis;
  final String title;

  Map<String, Object?> toJson() => {
        'prayer': prayer,
        'date': date,
        'at': atMillis,
        'title': title,
      };
}

typedef InstantText = String Function(
    String prayerKey, DateTime start, DateTime end);

typedef LogText = String Function(String prayerKey, String date, DateTime at);

/// Flattens the schedule horizon into future-only, enabled-only, sorted
/// silence instants.
List<PrayerInstant> buildInstants({
  required List<ScheduleDay> days,
  required bool Function(String prayerKey) isEnabled,
  required int silenceMinutes,
  required DateTime now,
  required InstantText titleBuilder,
  required InstantText bodyBuilder,
  InstantText? preTitleBuilder,
  InstantText? preBodyBuilder,
}) {
  final out = <PrayerInstant>[];
  for (final day in days) {
    for (final key in PrayerKeys.five) {
      final start = day.times[key];
      if (start == null) continue;
      if (!isEnabled(key)) continue;
      if (!start.isAfter(now)) continue;
      final end = start.add(Duration(minutes: silenceMinutes));
      out.add(PrayerInstant(
        prayer: key,
        startMillis: start.millisecondsSinceEpoch,
        endMillis: end.millisecondsSinceEpoch,
        notifTitle: titleBuilder(key, start, end),
        notifBody: bodyBuilder(key, start, end),
        preTitle: preTitleBuilder?.call(key, start, end),
        preBody: preBodyBuilder?.call(key, start, end),
      ));
    }
  }
  out.sort((a, b) => a.startMillis.compareTo(b.startMillis));
  return out;
}

/// One nudge per prayer per day, [delayMinutes] after the silence window would
/// have closed.
///
/// Deliberately NOT filtered by `isEnabled` or the auto-silent master switch:
/// logging your namaz is a tracker feature, and someone who turns auto-silent
/// off still wants the tracker to be right. Whether these fire at all is the
/// single `logReminder.enabled` flag in the payload.
List<LogReminder> buildLogReminders({
  required List<ScheduleDay> days,
  required int silenceMinutes,
  required int delayMinutes,
  required DateTime now,
  required LogText titleBuilder,
}) {
  final out = <LogReminder>[];
  final gap = Duration(minutes: silenceMinutes + delayMinutes);
  for (final day in days) {
    for (final key in PrayerKeys.five) {
      final start = day.times[key];
      if (start == null) continue;
      final at = start.add(gap);
      if (!at.isAfter(now)) continue;
      out.add(LogReminder(
        prayer: key,
        date: day.date,
        atMillis: at.millisecondsSinceEpoch,
        title: titleBuilder(key, day.date, at),
      ));
    }
  }
  out.sort((a, b) => a.atMillis.compareTo(b.atMillis));
  return out;
}

/// Envelope stored verbatim by the native side. Version it if the shape
/// ever changes — receivers parse this with org.json.
///
/// v2 added the 30-day horizon fields: [armHorizonHours] (how much of the
/// horizon AlarmManager actually holds at once — the nightly roll alarm extends
/// it), the `logs` array, and the `nightLog` block.
Map<String, Object?> buildSchedulePayload({
  required List<PrayerInstant> instants,
  required int silenceMinutes,
  required bool masterEnabled,
  required bool notifEnabled,
  required int preAzanMinutes,
  required int armHorizonHours,
  required bool reminderEnabled,
  required int reminderHour,
  required int reminderMinute,
  required String reminderTitle,
  required String reminderBody,
  required List<LogReminder> logReminders,
  required bool logReminderEnabled,
  required bool nightLogEnabled,
  required int nightLogHour,
  required int nightLogMinute,
  required String nightLogTitle,
  required String nightLogBody,
  required String endNowLabel,
  required String delay15Label,
  required String delay30Label,
  required String logBody,
  required String logPrayedLabel,
  required String logJamaatLabel,
  required String logSavedLabel,
}) {
  return {
    'version': 2,
    'masterEnabled': masterEnabled,
    'silenceMinutes': silenceMinutes,
    'notifEnabled': notifEnabled,
    'preAzanMinutes': preAzanMinutes,
    'armHorizonHours': armHorizonHours,
    'instants': [for (final i in instants) i.toJson()],
    'logs': [for (final l in logReminders) l.toJson()],
    'logReminder': {'enabled': logReminderEnabled},
    'reminder': {
      'enabled': reminderEnabled,
      'hour': reminderHour,
      'minute': reminderMinute,
      'title': reminderTitle,
      'body': reminderBody,
    },
    'nightLog': {
      'enabled': nightLogEnabled,
      'hour': nightLogHour,
      'minute': nightLogMinute,
      'title': nightLogTitle,
      'body': nightLogBody,
    },
    // Shared across every notification of a kind — kept out of the per-instant
    // objects so 30 days of schedule stays a few tens of KB.
    'strings': {
      'endNow': endNowLabel,
      'delay15': delay15Label,
      'delay30': delay30Label,
      'logBody': logBody,
      'logPrayed': logPrayedLabel,
      'logJamaat': logJamaatLabel,
      'logSaved': logSavedLabel,
    },
  };
}
