# Sukoon (سکون)

**A production-minded, offline-first Android app for daily Islamic prayer support — built with Flutter, native Kotlin, and a privacy-by-design architecture.**

Sukoon helps Muslims in Pakistan stay consistent with prayer through automatic Do-Not-Disturb scheduling, offline prayer times, namaz tracking, qaza repayment planning, and a live Qibla compass. It works without an account, an internet connection, analytics, or advertisements; all user data remains on the device.

[![Flutter](https://img.shields.io/badge/Flutter-3.35-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.5+-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Kotlin](https://img.shields.io/badge/Kotlin-2.2-7F52FF?logo=kotlin&logoColor=white)](https://kotlinlang.org)
[![Android](https://img.shields.io/badge/Android-API%2024%2B-3DDC84?logo=android&logoColor=white)](https://developer.android.com)
[![SQLite](https://img.shields.io/badge/Storage-SQLite-003B57?logo=sqlite&logoColor=white)](https://www.sqlite.org)
[![License](https://img.shields.io/badge/License-Proprietary-lightgrey)](#license)

---

## Overview

| | |
|---|---|
| **Platform** | Android 7.0+ (API 24+) |
| **Application ID** | `com.anees.sukoon` |
| **Version** | `0.9.2+3` |
| **Languages** | English and Urdu (RTL) |
| **Architecture** | Feature-first Flutter UI + pure-Dart domain layer + native Kotlin reliability layer |
| **Storage** | SQLite (`sukoon.db`) + SharedPreferences + native `sukoon_state` store |
| **Network** | Zero network calls in the app |
| **Monetization** | No ads, no subscriptions, no tracking |
| **Target market** | Pakistan — 100 bundled cities with bilingual names |

Sukoon is deliberately scoped as a focused utility: it does not include Quran or Hadith text, azan audio, maps, accounts, cloud sync, or third-party analytics.

---

## Why This Project Matters

Most prayer apps either require an internet connection, depend on a backend, or stop working when Android kills the app in the background. Sukoon was designed around the opposite constraints:

- **Reliability with the app closed:** prayer-start alarms, DND transitions, restore alarms, boot recovery, and notification actions are handled in native Kotlin receivers with no Flutter engine dependency.
- **Offline by default:** prayer calculations use the `adhan` library, the Qibla bearing uses spherical trigonometry, and city data ships inside the APK/AAB.
- **Privacy by construction:** location is used on-device only; there are no accounts, no analytics SDKs, no ads, and no network permissions in the Android manifest.
- **Local-first data integrity:** the tracker and qaza ledger are stored in SQLite, with idempotent reconciliation and a tested v1→v2 migration path.
- **Accessibility for Pakistani users:** full English/Urdu UI, RTL-aware layouts, bundled Noto Nastaliq Urdu, and culturally appropriate jamat-time defaults.
- **Flutter performance discipline:** a once-per-second `ValueNotifier` countdown avoids whole-screen rebuilds, a 96-entry prayer-time memo removes repeated solar calculations, and `TickerMode`/lifecycle-aware subscriptions stop sensor and timer work when a tab is hidden or the app is backgrounded.
- **Device-resilient location and sensor fallbacks:** GPS is optional and silently falls back to the last known position and nearest bundled city; Qibla uses Android's fused rotation vector, then geomagnetic rotation vector, then raw accelerometer/magnetometer, and finally a static bearing when no sensor is available.

---

## Key Features

### 1. Auto-Silent at Prayer Time

- Automatically switches the phone to **alarms-only Do-Not-Disturb** at the selected prayer's **jamat time**.
- Saves the user's exact previous interruption filter (`ALL`, `PRIORITY`, `ALARMS`, or `TOTAL_SILENCE`) and restores it afterward.
- Supports per-prayer enable/disable switches and 15/20/30-minute silence windows.
- Uses `SCHEDULE_EXACT_ALARM` on Android 12+ with a user-granted runtime flow, and falls back to an inexact alarm rather than failing silently.
- Continues working after reboot, app updates, clock changes, and timezone changes.
- Includes **Masjid Mode** for one-tap manual silence (15/20/30 minutes), with an ongoing notification and an **End now** action.
- Displays a “next auto-silent at …” line on the Home screen, including the adhan-to-jamat gap.

### 2. Offline Prayer Times for 100 Pakistani Cities

- Bundled city dataset (`assets/data/pk_cities.json`) with English and Urdu names and coordinates.
- Default calculation: **University of Karachi** method with **Hanafi Asr**.
- Configurable calculation methods: Karachi, Muslim World League, ISNA, and Egyptian.
- Configurable Asr madhab: Hanafi or Shafi.
- Per-prayer jamat offsets with sensible Pakistani masjid defaults (e.g., Fajr +50m, Maghrib +5m, Zuhr/Isha snapped to the next 30-minute mark).
- Optional pre-azan heads-up notification (off / 5 / 10 / 15 minutes).
- City detail screen shows today plus the next six days.
- Favorites and bilingual search (English or Urdu script).

### 3. Namaz Tracker

- Daily check-off for Fajr, Zuhr, Asr, Maghrib, and Isha with four states: **not logged → prayed → jamaat → missed**.
- Closed prayer windows prevent accidental clearing and keep the ledger honest.
- Current streak, best streak, monthly completion percentage, and a color-coded monthly heatmap.
- **Period mode** for excused days: excluded from statistics and does not break a streak.
- Automatic miss sweep runs on launch and resume, bounded by the first day the user installed the app, so a fresh install never backfills history.

### 4. Qaza-e-Umri Calculator and Planner

- Guided wizard with three bulugh modes: remembered date, deemed 15 lunar years, and cautious earliest-age estimate.
- Female-specific deductions for hayd and nifas days.
- Optional Witr as a sixth owed prayer (Hanafi default: on).
- Transparent calculation breakdown screen showing every step and rounding rule.
- Editable estimate before saving, plus an honest “consult a scholar” disclaimer.
- Ledger derived from tracker misses and wizard estimates, reconciled idempotently.
- Daily repayment plans with 1/2/3/5/custom sets per day, projected finish date, estimated minutes/day, and plan streak.
- 13 achievement milestones, one-time confetti, and an achievement wall.

### 5. Qibla Compass

- Live Qibla direction using Android's fused `TYPE_ROTATION_VECTOR` sensor over a native EventChannel.
- True-north heading with geomagnetic declination adjustment.
- Frame-rate-independent exponential smoothing that behaves consistently at 60/90/120 Hz and avoids 359°→0° spin glitches.
- Alignment state within ±3° with gold glow, pulse animation, and haptic feedback.
- Sensor-accuracy awareness with a figure-8 calibration hint.
- Graceful static-bearing fallback when no compass sensor is available.

### 6. Productivity and Trust Features

- Localized notification actions: **End now**, **+15m (Jamat later)**, **+30m**, **Prayed**, and **Jama'at**.
- Lock-screen quick-log actions are queued natively and applied before the auto-miss sweep on the next app open.
- Per-prayer post-jamat “Did you pray X?” reminders and a nightly log reminder.
- Nightly qaza reminder and configurable reminder time.
- First-run permission primer, permanent-denial handling, OEM background-use guidance, and a reusable permission center.
- 30-day smart schedule stored natively; a nightly roll alarm re-arms the next 48 hours so the app keeps working even if it is not opened.
- Custom Sukoon Gold dark theme with designed empty states, animated counters, progress rings, and no image-heavy assets.

---

## Screenshots

Sukoon provides a clean, intuitive interface for daily prayer management. Here's a quick visual tour of the key features:

<div align="center">

### Home & Dashboard, City Selection & Location, Permission Management
<p align="center">
  <img src="assets/screenshots/home_screen.jpeg" alt="Sukoon Home Screen" width="250"/>
  <img src="assets/screenshots/city_selection_screen.jpeg" alt="City Selection Screen" width="250"/>
  <img src="assets/screenshots/permission_screen.jpeg" alt="Permission Screen" width="250"/>
  <br/>
  <em>Main dashboard, city selection, and permission management screens</em>
</p>

### Settings Configuration, Prayer Tracker, Qibla Direction Finder
<p align="center">
  <img src="assets/screenshots/settings_screen_1.jpeg" alt="Settings Screen 1" width="250"/>
  <img src="assets/screenshots/settings_screen_2.jpeg" alt="Settings Screen 2" width="250"/>
  <img src="assets/screenshots/settings_screen_3.jpeg" alt="Settings Screen 3" width="250"/>
  <img src="assets/screenshots/tracker_screen.jpeg" alt="Prayer Tracker Screen" width="250"/>
  <img src="assets/screenshots/qibla_finder.jpeg" alt="Qibla Direction Finder" width="250"/>
  <br/>
  <em>Settings (3 screens), Prayer Tracker, and Qibla Direction Finder</em>
</p>

</div>

*All screenshots are taken in release mode on an Android device. The app supports both English and Urdu languages.*

---

## Architecture

```text
┌─────────────────────────────────────────────────────────────────────┐
│                           Flutter UI (Dart)                          │
│  AppShell → Home · Tracker · Qaza · Qibla · Settings                 │
│  Material 3 · Sukoon Gold theme · English/Urdu RTL localization      │
└───────────────────────────────┬─────────────────────────────────────┘
                                │ MethodChannels / EventChannel
┌───────────────────────────────▼─────────────────────────────────────┐
│                     Domain & Data Layer (Pure Dart)                  │
│  PrayerService · PrayerWindow · SchedulePayload · QazaEstimator      │
│  PlanMath · QiblaMath · HeadingSmoother · PendingLog                 │
│  AutoMissService · Repositories · SQLite schema v2                   │
└───────────────────────────────┬─────────────────────────────────────┘
                                │ versioned JSON + native preferences
┌───────────────────────────────▼─────────────────────────────────────┐
│                     Android Native Layer (Kotlin)                    │
│  MainActivity · DndController · PrayerAlarmScheduler                 │
│  BroadcastReceivers · SukoonCompass · NativeState                    │
│  AlarmManager · NotificationManager · SensorManager                  │
└─────────────────────────────────────────────────────────────────────┘
```

### Design Principles

1. **Pure domain logic is isolated from Flutter.** Prayer windows, qaza math, plan math, qibla math, schedule payloads, and date selection are pure Dart and directly unit-tested.
2. **Time-critical behavior lives in Kotlin.** Dart never schedules or fires alarms. It computes a JSON schedule, sends it through `sukoon/alarms`, and Kotlin owns exact alarms, receivers, DND, and notifications.
3. **Idempotent data writes.** DB unique keys and set-based reconciliation make repeated sweeps safe; opening the app repeatedly cannot inflate qaza counts.
4. **Native state is explicit.** Dart settings use `shared_preferences`; the native side uses `sukoon_state` so receivers can run without starting the Flutter engine.
5. **No hidden network dependency.** There is no HTTP client, backend, Firebase, analytics, or remote config.

### Channel Contracts

| Channel | Type | Purpose |
|---|---|---|
| `sukoon/dnd` | MethodChannel | DND status, silence/restore, notification permission, app/battery settings |
| `sukoon/alarms` | MethodChannel | Exact-alarm permission, schedule sync, manual silence, pending offsets/logs |
| `sukoon/compass` | EventChannel | Fused rotation-vector heading at up to 50 Hz |

The Dart constants, Kotlin handlers, and tests share a versioned payload contract (`version: 2`).

---

## Tech Stack

### Application

- **Flutter** with Material 3
- **Dart 3.5+**
- **`adhan`** — offline prayer-time calculations
- **`sqflite`** — local SQLite persistence
- **`shared_preferences`** — lightweight user settings
- **`geolocator`** — optional one-shot coarse location
- **`sqflite_common_ffi`** — test-only real SQLite engine for migration and ledger tests
- **`flutter_svg`** — one offline vector asset
- **`flutter_animate`** and **`confetti`** — lightweight, code-driven motion
- **`intl` / `flutter_localizations`** — English/Urdu localization and date formatting

### Android Native

- **Kotlin 2.2**
- **AlarmManager** exact alarms with `setExactAndAllowWhileIdle`
- **NotificationManager** channels, ongoing status notifications, and actionable notifications
- **BroadcastReceiver** architecture for prayer start, restore, reminders, boot, package replacement, timezone changes, and exact-alarm permission changes
- **Do Not Disturb** via `INTERRUPTION_FILTER_ALARMS` with exact save/restore
- **SensorManager** fused rotation vector, geomagnetic rotation vector, and accelerometer/magnetometer fallback
- **R8/minify and resource shrinking** for a compact release build

### Testing and Tooling

- `flutter analyze`
- `flutter test` — **197 passing tests across 18 test files**
- `sqflite_common_ffi` for real SQLite migration/ledger tests
- `tool/verify_math.py` as an independent Python verification of numeric expectations
- `flutter_launcher_icons` and `flutter_native_splash` for generated brand assets
- **Conditional web/FFI database factory** for fast Flutter web UI testing without shipping web code in the Android release

---

## Data Model

SQLite schema version **2** (`lib/data/db.dart`):

| Table | Purpose |
|---|---|
| `prayer_log` | One row per date/prayer with `prayed`, `jamaat`, or `missed` status and an `auto` provenance flag |
| `period_day` | Excused days excluded from streaks and qaza |
| `qaza_state` | Per-prayer wizard/manual estimate and repaid count |
| `qaza_log` | Every repayment event, enabling undo and plan streaks |
| `qaza_missed` | Derived tracker misses, with a composite primary key for idempotency |
| `achievements` | Unlocked achievement IDs and timestamps |

The v1→v2 migration converts previously folded tracker misses into explicit `qaza_missed` rows while preserving the user's visible total and repayments. The migration and ledger behavior are covered by dedicated tests.

Native state (`sukoon_state`) stores the versioned schedule JSON, saved interruption filter, active session state, pending jamat offsets, pending lock-screen logs, and notification-permission metadata.

---

## Reliability Model

Sukoon treats background reliability as a first-class engineering problem:

- **Exact alarm access:** uses `SCHEDULE_EXACT_ALARM` with runtime request flow; never relies on `USE_EXACT_ALARM`.
- **Inexact fallback:** if exact permission is unavailable, alarms still schedule with `setAndAllowWhileIdle` so silence may be late rather than absent.
- **Session restore guarantee:** every silence path arms its own restore alarm; overlapping sessions never shorten an active window.
- **Reboot and update recovery:** `BOOT_COMPLETED`, quick boot, and `MY_PACKAGE_REPLACED` re-arm the schedule and recover an interrupted session.
- **Time and timezone changes:** receivers re-arm alarms and catch up the remainder of a prayer window.
- **30-day horizon / 48-hour armed window:** Dart stores 30 days of prayer instants; a nightly roll alarm extends the next 48 hours of AlarmManager entries.
- **Notification action queue:** `+15m`/`+30m` and quick-log taps are parked in native state and applied by Dart on the next launch before auto-miss reconciliation.
- **Permission truthfulness:** `coreGranted` requires DND access, exact alarms, and notification permission; permanent denial routes the user to system settings.
- **Lifecycle and battery discipline:** timers, tickers, and sensor subscriptions are paused when hidden or backgrounded; the Qibla ticker stops when the smoother settles; and the release build uses R8 minification plus resource shrinking.
- **OEM-aware onboarding:** the permission center explains Autostart/background controls for Tecno/HiOS, Infinix, Xiaomi, and Samsung, and opens Android app settings as a fallback.

---

## Localization and Accessibility

- **219 localization keys** in both `app_en.arb` and `app_ur.arb`.
- Key and placeholder parity enforced by `test/arb_parity_test.dart`.
- RTL-aware layouts throughout the app.
- Bundled **Noto Nastaliq Urdu** (Regular + Bold) with increased line-height (`1.9`) for Urdu.
- Locale selection: system default, English, or Urdu.
- Notification strings are pre-localized in Dart and embedded in the native schedule payload because Kotlin receivers have no Flutter engine.
- 12-hour time formatting with Latin digits for consistent cross-locale readability.

---

## Privacy and Security

Sukoon is designed to minimize data exposure:

- **No network calls** in the application code.
- **No accounts, cloud sync, analytics, crash-reporting SDKs, or ads.**
- **Location is optional** and used only on-device for prayer times and Qibla.
- **City list works without location permission.**
- **Do Not Disturb access** is used only to apply and restore the interruption filter during user-enabled prayer windows.
- **Database and settings stay on-device.** Uninstalling the app removes them.
- **Release build hardening:** R8 minify, resource shrinking, and a monochrome status icon asset retained through shrinker rules.

Public-facing policy and Play Store materials are in `docs/privacy-policy.md`, `docs/listing_en.md`, `docs/listing_ur.md`, and `docs/PLAY_RELEASE.md`.

---

## Repository Structure

```text
sukoon/
├── lib/
│   ├── core/                  # Dates, preferences, locale, location, extensions
│   ├── data/                  # SQLite schema, repositories, achievements, auto-miss
│   ├── features/              # Feature-first screens and widgets
│   │   ├── home/              # Countdown, prayer toggles, Masjid Mode, permissions
│   │   ├── tracker/           # Daily check-off, streaks, heatmap, period mode
│   │   ├── qaza/              # Wizard, dashboard, planner, explainer, achievements
│   │   ├── qibla/             # Live compass UI and calibration states
│   │   ├── cities/            # Bilingual city browser and detail view
│   │   ├── settings/          # Settings and permission/orientation primers
│   │   ├── shell/             # Five-tab app shell and lifecycle bootstrap
│   │   └── common/            # Shared cards, rings, counters, empty states
│   ├── l10n/                  # English and Urdu ARB files
│   ├── native/                # MethodChannel/EventChannel wrappers and schedule sync
│   ├── prayer/                # Prayer calculations, windows, jamat offsets, payloads
│   ├── qaza/                  # Pure estimator and plan math
│   ├── qibla/                 # Bearing math, smoothing, compass service
│   ├── app.dart               # MaterialApp, theme, locale wiring
│   └── theme.dart             # Sukoon Gold design tokens
├── android/
│   └── app/src/main/
│       ├── AndroidManifest.xml
│       └── kotlin/com/anees/sukoon/
│           ├── MainActivity.kt
│           ├── DndController.kt
│           ├── PrayerAlarmScheduler.kt
│           ├── Receivers.kt
│           ├── NativeState.kt
│           └── SukoonCompass.kt
├── assets/
│   ├── data/pk_cities.json    # 100 Pakistani cities (English + Urdu)
│   ├── brand/                 # Launcher icon, splash, feature graphic
│   ├── fonts/                 # Noto Nastaliq Urdu
│   ├── illustrations/         # Lightweight offline illustrations
│   └── screenshots/           # Play Store screenshots
├── test/                      # 197 unit/logic tests
├── tool/                      # Independent numeric verification script
└── docs/                      # Product state, release, privacy, localization notes
```

---

## Getting Started

### Prerequisites

- Flutter 3.35.x or compatible
- Dart 3.5+
- Android SDK with API 24+ device/emulator
- Java 17-compatible Gradle toolchain (the project targets Java 11 bytecode)

> **Device note:** Do Not Disturb and exact-alarm behavior must be tested on a physical Android device. Emulators cannot grant DND access reliably, and OEM battery savers (Tecno/HiOS, Infinix, Xiaomi, Samsung) need real-device verification.

### Install and Run

```powershell
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
flutter run -d <device-id>
```

### Release Build

```powershell
flutter build appbundle --release --analyze-size --target-platform android-arm64
```

Release signing reads `android/key.properties` when present and falls back to debug signing for local release smoke tests. Never commit keystores or `key.properties`.

### Verification Commands

```powershell
flutter test test/qaza_estimator_test.dart
flutter test test/qaza_ledger_test.dart
flutter test test/schedule_payload_test.dart
```

---

## Testing Strategy

| Test Area | Coverage |
|---|---|
| Qaza estimator | Bulugh modes, hayd/nifas deductions, rounding, Witr toggle, never-negative edge cases |
| Qaza ledger | Idempotent reconciliation, tracker integration, repay/undo, estimate preservation |
| Database migrations | Fresh v2 schema and v1→v2 upgrade with preserved totals/repayments |
| Streaks and heatmap | 5/5 completeness, excused-day bridging, best streak, month denominators |
| Prayer windows | Fajr→sunrise, Zuhr→Asr, Isha→next Fajr, lapsed-unlogged rules |
| Prayer cache | Memo key correctness, FIFO eviction, range/next behavior |
| Schedule payload | Future-only filtering, sorting, JSON contract, notification blocks |
| Qibla math | Pakistan city bearings, angle wrapping, shortest-path rotation |
| Heading smoother | Frame-rate independence, unwrapped angles, snap/reset behavior |
| Localization | English/Urdu key parity, placeholder parity, metadata validity |
| City dataset | 100 cities, unique IDs, bilingual names, Pakistan bounding box |
| Pending log queue | Malformed-entry rejection, last-write-wins, status validation |
| Jamat offsets | Learned delays, clamping, next silence target |
| DND status | Core permission truth table |
| Pending notification logs | Malformed-entry rejection, status validation, last-write-wins |
| Day selection | Month-boundary clamping, midnight rollover, future-day safety |

**Current validation:** `flutter analyze` → 0 issues · `flutter test` → **197 passed**.

---

## Roadmap and Known Scope

Sukoon is intentionally Android-only and tightly scoped. Future work should preserve the current privacy and offline-first guarantees:

- Expand device coverage across additional Android OEM skins and older API levels.
- Improve Urdu copy review and accessibility testing with native speakers.
- Consider optional export/import for user-owned tracker and qaza history.
- Evaluate richer prayer-time display while keeping calculation logic transparent.
- Keep the release under the 25 MB Play download cap (current measured AAB baseline: ~19 MB with debug symbols; Play downloads one ABI per device).

Out of scope by design: Quran/Hadith text, azan audio, tasbih, Hijri calendar, maps, accounts, cloud sync, ads, analytics, and iOS native scheduling.

---

## Developer Notes

- Detailed implementation history, decision logs, and fix records: `docs/PROJECT_STATE.md`
- Verification waves and manual device checklists: `docs/VERIFY_PLAN.md`
- Release and Play Console checklist: `docs/PLAY_RELEASE.md`
- Privacy policy: `docs/privacy-policy.md`
- English and Urdu store listings: `docs/listing_en.md`, `docs/listing_ur.md`
- Android permissions and receiver contracts: `docs/skills/android_native.md`
- Pure-Dart test policy: `docs/skills/testing.md`

---

## License

This is a personal/proprietary project by **Muhammad Anees**. All rights reserved unless a separate license is added. Contact the repository owner before reusing, redistributing, or publishing the application or its brand assets.
