import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sukoon/constants.dart';

/// Typed wrapper over shared_preferences (Dart-side settings only — the
/// native side keeps its own "sukoon_state" store fed via ScheduleSync).
///
/// Call [init] once before runApp. Screens listen to [revision] to rebuild
/// after any setting changes.
class Prefs {
  Prefs._();

  static late SharedPreferences _p;

  /// Bumped on every write.
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  static Future<void> init() async {
    _p = await SharedPreferences.getInstance();
  }

  static void _bump() => revision.value++;

  // ---- locale ----
  static String get localeMode =>
      _p.getString(PrefKeys.localeMode) ?? 'system';
  static Future<void> setLocaleMode(String v) async {
    await _p.setString(PrefKeys.localeMode, v);
    _bump();
  }

  // ---- silent core ----
  static bool get masterEnabled => _p.getBool(PrefKeys.masterEnabled) ?? true;
  static Future<void> setMasterEnabled(bool v) async {
    await _p.setBool(PrefKeys.masterEnabled, v);
    _bump();
  }

  static int get silenceMinutes =>
      _p.getInt(PrefKeys.silenceMinutes) ?? Defaults.silenceMinutes;
  static Future<void> setSilenceMinutes(int v) async {
    await _p.setInt(PrefKeys.silenceMinutes, v);
    _bump();
  }

  static bool prayerEnabled(String prayerKey) =>
      _p.getBool('${PrefKeys.prayerEnabledPrefix}$prayerKey') ?? true;
  static Future<void> setPrayerEnabled(String prayerKey, bool v) async {
    await _p.setBool('${PrefKeys.prayerEnabledPrefix}$prayerKey', v);
    _bump();
  }

  // ---- prayer calculation ----
  static String get method => _p.getString(PrefKeys.method) ?? Defaults.method;
  static Future<void> setMethod(String v) async {
    await _p.setString(PrefKeys.method, v);
    _bump();
  }

  static String get madhab => _p.getString(PrefKeys.madhab) ?? Defaults.madhab;
  static Future<void> setMadhab(String v) async {
    await _p.setString(PrefKeys.madhab, v);
    _bump();
  }

  // ---- location ----
  static double get lat => _p.getDouble(PrefKeys.lat) ?? Defaults.lat;
  static double get lng => _p.getDouble(PrefKeys.lng) ?? Defaults.lng;
  static String get locationLabel =>
      _p.getString(PrefKeys.locationLabel) ?? Defaults.locationLabel;
  static Future<void> setLocation(
      double lat, double lng, String label) async {
    await _p.setDouble(PrefKeys.lat, lat);
    await _p.setDouble(PrefKeys.lng, lng);
    await _p.setString(PrefKeys.locationLabel, label);
    _bump();
  }

  // ---- tracker / qaza ----
  static bool get witrEnabled => _p.getBool(PrefKeys.witrEnabled) ?? true;
  static Future<void> setWitrEnabled(bool v) async {
    await _p.setBool(PrefKeys.witrEnabled, v);
    _bump();
  }

  static bool get qazaWizardDone =>
      _p.getBool(PrefKeys.qazaWizardDone) ?? false;
  static Future<void> setQazaWizardDone(bool v) async {
    await _p.setBool(PrefKeys.qazaWizardDone, v);
    _bump();
  }

  static int get dailyTargetSets =>
      _p.getInt(PrefKeys.dailyTargetSets) ?? Defaults.dailyTargetSets;
  static Future<void> setDailyTargetSets(int v) async {
    await _p.setInt(PrefKeys.dailyTargetSets, v);
    _bump();
  }

  static int get minutesPerQaza =>
      _p.getInt(PrefKeys.minutesPerQaza) ?? Defaults.minutesPerQaza;
  static Future<void> setMinutesPerQaza(int v) async {
    await _p.setInt(PrefKeys.minutesPerQaza, v);
    _bump();
  }

  // ---- auto-miss sweep bookkeeping ----

  /// First day the app may auto-mark a missed prayer (yyyy-MM-dd). Set once, on
  /// first launch, so a fresh install never invents qaza for days before the
  /// user had the app.
  static String? get trackingStart => _p.getString(PrefKeys.trackingStart);
  static Future<void> setTrackingStart(String dateKey) async {
    await _p.setString(PrefKeys.trackingStart, dateKey);
    _bump();
  }

  /// Last date whose prayer windows have all closed and been swept
  /// (yyyy-MM-dd). Bounds how far back the sweep has to look, so a user who
  /// does not open the app for a week still gets those days counted — exactly
  /// once.
  static String? get autoMissThrough =>
      _p.getString(PrefKeys.autoMissThrough);
  static Future<void> setAutoMissThrough(String dateKey) async {
    await _p.setString(PrefKeys.autoMissThrough, dateKey);
    // Deliberately no _bump(): this is internal bookkeeping, not a setting, and
    // rebuilding every listening screen on a sweep would be wasteful.
  }

  // ---- jamat offset ----
  /// Minutes after adhan to shift auto-silent (per prayer).
  ///
  /// With no user preference set this derives a culturally sensible default:
  /// Pakistani masjids announce jamat at a round clock time (Zuhr 1:30, Isha
  /// 8:00/8:30) rather than a fixed gap after adhan, so Zuhr/Isha snap to the
  /// next half hour and Asr to the next quarter hour. Fajr and Maghrib do use a
  /// fixed gap. [Defaults.jamatOffset] holds the minimum gap for each prayer —
  /// it is the single source of truth for these numbers.
  static int jamatOffset(String prayerKey, DateTime adhan) {
    final custom = _p.getInt('${PrefKeys.jamatOffsetPrefix}$prayerKey');
    if (custom != null) return custom;

    final base = Defaults.jamatOffset[prayerKey] ?? 15;

    /// Next clock mark at least [base] minutes after adhan.
    int snapTo(int step) {
      final target = adhan.add(Duration(minutes: base));
      final rem = target.minute % step;
      final snap =
          rem == 0 ? target : target.add(Duration(minutes: step - rem));
      return snap.difference(adhan).inMinutes;
    }

    return switch (prayerKey) {
      // Short, fixed gaps — no masjid snaps these to the clock.
      PrayerKeys.fajr => base,
      PrayerKeys.maghrib => base,
      PrayerKeys.asr => snapTo(15),
      PrayerKeys.zuhr => snapTo(30),
      PrayerKeys.isha => snapTo(30),
      _ => base,
    };
  }

  static Future<void> setJamatOffset(String prayerKey, int minutes) async {
    await _p.setInt('${PrefKeys.jamatOffsetPrefix}$prayerKey', minutes);
    _bump();
  }

  // ---- notifications & reminders ----
  static bool get notifEnabled => _p.getBool(PrefKeys.notifEnabled) ?? true;
  static Future<void> setNotifEnabled(bool v) async {
    await _p.setBool(PrefKeys.notifEnabled, v);
    _bump();
  }

  static int get preAzanMinutes => _p.getInt(PrefKeys.preAzanMinutes) ?? 0;
  static Future<void> setPreAzanMinutes(int v) async {
    await _p.setInt(PrefKeys.preAzanMinutes, v);
    _bump();
  }

  static bool get reminderEnabled =>
      _p.getBool(PrefKeys.reminderEnabled) ?? false;
  static Future<void> setReminderEnabled(bool v) async {
    await _p.setBool(PrefKeys.reminderEnabled, v);
    _bump();
  }

  static int get reminderHour =>
      _p.getInt(PrefKeys.reminderHour) ?? Defaults.reminderHour;
  static int get reminderMinute =>
      _p.getInt(PrefKeys.reminderMinute) ?? Defaults.reminderMinute;
  static Future<void> setReminderTime(int hour, int minute) async {
    await _p.setInt(PrefKeys.reminderHour, hour);
    await _p.setInt(PrefKeys.reminderMinute, minute);
    _bump();
  }

  /// Per-prayer "did you pray X?" nudge, shortly after the jamat window.
  static bool get logReminderEnabled =>
      _p.getBool(PrefKeys.logReminderEnabled) ?? true;
  static Future<void> setLogReminderEnabled(bool v) async {
    await _p.setBool(PrefKeys.logReminderEnabled, v);
    _bump();
  }

  /// Nightly "log today's namaz" nudge.
  static bool get nightLogEnabled =>
      _p.getBool(PrefKeys.nightLogEnabled) ?? true;
  static Future<void> setNightLogEnabled(bool v) async {
    await _p.setBool(PrefKeys.nightLogEnabled, v);
    _bump();
  }

  static int get nightLogHour =>
      _p.getInt(PrefKeys.nightLogHour) ?? Defaults.nightLogHour;
  static int get nightLogMinute =>
      _p.getInt(PrefKeys.nightLogMinute) ?? Defaults.nightLogMinute;
  static Future<void> setNightLogTime(int hour, int minute) async {
    await _p.setInt(PrefKeys.nightLogHour, hour);
    await _p.setInt(PrefKeys.nightLogMinute, minute);
    _bump();
  }

  // ---- one-time flags ----
  static bool get primerShown => _p.getBool(PrefKeys.primerShown) ?? false;
  static Future<void> setPrimerShown() async {
    await _p.setBool(PrefKeys.primerShown, true);
    _bump();
  }

  static bool get batterySheetShown =>
      _p.getBool(PrefKeys.batterySheetShown) ?? false;
  static Future<void> setBatterySheetShown() async {
    await _p.setBool(PrefKeys.batterySheetShown, true);
    _bump();
  }

  // ---- cities ----
  static List<String> get favoriteCities =>
      _p.getStringList(PrefKeys.favoriteCities) ?? const [];
  static Future<void> toggleFavoriteCity(String id) async {
    final list = [...favoriteCities];
    if (!list.remove(id)) list.add(id);
    await _p.setStringList(PrefKeys.favoriteCities, list);
    _bump();
  }
}
