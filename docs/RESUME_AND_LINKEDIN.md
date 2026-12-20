# Sukoon — Resume, ATS, and LinkedIn Brief

This document is the **source of truth for resume and LinkedIn writing**. It is based on the actual repository implementation, not on the previous README or aspirational marketing copy. Use only claims supported here.

---

## 1. Project Snapshot (for a resume parser or writing assistant)

- **Project:** Sukoon (سکون)
- **Type:** Android mobile application
- **Role:** Solo developer / mobile application developer
- **Developer:** Muhammad Anees
- **Platform:** Android 7.0+ (API 24+)
- **Package:** `com.anees.sukoon`
- **Version in repository:** `0.9.2+3`
- **Primary stack:** Flutter, Dart, Kotlin, Android SDK, SQLite, SharedPreferences, MethodChannel/EventChannel
- **Architecture:** Feature-first Flutter UI, pure-Dart domain layer, native Android reliability layer
- **Languages supported:** English and Urdu (RTL)
- **Offline/private:** No backend, no accounts, no ads, no analytics, no network calls in app code
- **Data:** 100 bundled Pakistani cities; 219 localization keys in each language; SQLite schema v2; 197 passing tests

### Elevator Pitch

Sukoon is an offline-first Android prayer companion for Pakistan that automates Do-Not-Disturb at prayer/jamat times, calculates prayer times for 100 cities, tracks daily namaz and streaks, estimates and plans qaza repayment, and provides a live Qibla compass using Android's fused rotation-vector sensor — with all user data kept on-device.

---

## 2. ATS-Friendly Technical Skills (used in this project)

Use these exact terms where relevant to the job description. Do not add skills that are not present in the codebase.

**Mobile and UI**
- Flutter, Dart, Material 3, responsive layouts, RTL localization, custom painting, animation controllers, state management

**Android Native**
- Kotlin, Android SDK, API 24+ compatibility, MethodChannel, EventChannel, BroadcastReceiver, AlarmManager, exact alarms, Do Not Disturb APIs, NotificationManager, notification channels, PendingIntent, SensorManager, rotation vector sensor, geomagnetic declination, boot/package/timezone recovery receivers, R8 minification, resource shrinking, Android manifest permissions

**Architecture and Data**
- Feature-first architecture, separation of concerns, pure domain logic, SQLite, sqflite, database schema migration, data reconciliation, idempotent writes, SharedPreferences, versioned JSON contracts, local-first/offline-first design

**Testing and Quality**
- Unit testing, integration-style SQLite tests with `sqflite_common_ffi`, regression testing, edge-case testing, localization parity testing, `flutter analyze`, Python-based numeric verification, manual device testing

**Engineering Practices**
- Privacy-by-design, permission handling, background execution reliability, OEM battery-optimization handling, lifecycle-aware timers/sensors, Flutter rebuild optimization, memoization, accessibility/localization, release build optimization, AAB size budgeting, Git version control

**Domain Algorithms**
- Offline prayer-time calculation (`adhan`), spherical trigonometry for Qibla bearing, exponential smoothing, frame-rate-independent animation, date/time window logic, qaza estimation math

---

## 3. Resume Project Entry (recommended master version)

### Sukoon — Offline-First Android Prayer Companion
**Flutter · Dart · Kotlin · SQLite · Android SDK**  
*Solo Developer · [Month Year – Present or completion date]*

- Built an offline-first Android app in Flutter and native Kotlin for prayer-time automation, namaz tracking, qaza repayment planning, and Qibla direction, supporting English and Urdu (RTL) with 219 localized strings per locale.
- Engineered a native Android reliability layer using `AlarmManager`, exact alarms, `BroadcastReceiver`s, notification channels, and DND interruption-filter save/restore so auto-silent schedules survive reboot, app updates, timezone changes, and aggressive OEM battery management.
- Designed a 30-day prayer schedule pipeline with a 48-hour rolling alarm horizon, versioned JSON payloads over MethodChannels, and lock-screen quick actions that queue natively and reconcile safely on next launch.
- Implemented a local SQLite schema (v2) with a tested v1→v2 migration, idempotent qaza-ledger reconciliation, and repository-based data access to prevent count drift across repeated app launches.
- Developed an offline Qibla compass using Android's fused `TYPE_ROTATION_VECTOR` sensor, true-north declination adjustment, frame-rate-independent smoothing, calibration guidance, and a no-sensor fallback.
- Shipped a 100-city bilingual Pakistani city dataset, configurable prayer calculation methods and Hanafi/Shafi Asr settings, per-prayer jamat offsets, streak/heatmap analytics, 13 achievements, and transparent qaza calculation breakdowns.
- Optimized Flutter runtime behavior by isolating the per-second countdown behind a `ValueNotifier`, memoizing prayer-time calculations with a bounded 96-entry cache, and pausing timers/sensor streams when tabs or the app are backgrounded.
- Achieved **0 `flutter analyze` issues** and **197 passing automated tests**, including SQLite migration, ledger idempotency, prayer-window math, Qibla bearing, schedule payload, streak, and localization-parity coverage.

> Replace `[Month Year – Present or completion date]` with accurate dates. Do not claim a Play Store launch unless you have a live listing or submitted release evidence you can point to.

---

## 4. Shorter Resume Bullets (choose 3–5 based on space)

### Variant A — Mobile / Flutter Engineer

- Built a production-minded Android app in Flutter with native Kotlin integration for background prayer-time automation, local persistence, localization, and sensor-driven Qibla guidance.
- Engineered exact-alarm and DND scheduling across reboot and OEM restrictions using `AlarmManager`, broadcast receivers, notification channels, and a 30-day/48-hour rolling schedule architecture.
- Designed an offline SQLite data layer with schema migration and idempotent reconciliation, backed by 197 automated tests and zero analyzer issues.
- Implemented a fused-sensor Qibla compass with true-north declination correction, frame-rate-independent smoothing, haptic alignment, and fallback behavior.
- Reduced unnecessary Flutter rebuilds and background work using targeted notifiers, memoized prayer-time calculations, `TickerMode`, lifecycle observers, and sensor/ticker shutdown when inactive.

### Variant B — Software Engineer / Android Engineer

- Developed an offline-first Android application in Kotlin and Flutter with no backend, accounts, ads, analytics, or network calls in app code.
- Solved background reliability challenges with exact/inexact alarm fallback, boot and package-update receivers, timezone recovery, session-end restore guarantees, and notification action queues.
- Modeled user prayer history in SQLite schema v2 with a tested migration path, composite-key idempotency, and set-based reconciliation to eliminate duplicate qaza counts.
- Localized the full product into English and Urdu with 219 parity-checked keys, RTL-safe layouts, bundled Nastaliq font support, and pre-localized native notification payloads.

### Variant C — Concise (for one-line project entries)

- **Sukoon** — Offline-first Flutter + Kotlin Android app for prayer-time auto-silent, namaz tracking, qaza planning, and Qibla; built a native alarm/DND reliability layer, SQLite schema migration, 100-city dataset, EN/UR RTL localization, 197 passing tests, and 0 analyzer issues.

---

## 5. Metrics That Are Safe to Use

These numbers are directly supported by the repository:

- **197** automated tests passing
- **0** `flutter analyze` issues
- **18** test files
- **219** English localization keys and **219** Urdu localization keys
- **100** bundled Pakistani cities
- **6** SQLite tables in schema v2
- **3** Flutter↔Android channels (`sukoon/dnd`, `sukoon/alarms`, `sukoon/compass`)
- **13** achievements
- **5** primary app tabs
- **30-day** native schedule horizon
- **48-hour** armed alarm horizon
- **50 Hz** fused rotation-vector sensor sampling
- **±3°** Qibla alignment threshold
- **~19 MB** measured release AAB baseline including debug symbols; Play serves one ABI per device
- **0** backend services, analytics SDKs, ads, or network calls in app code
- **2** languages: English and Urdu

Do not describe these as “millions of users,” “top-rated,” “published on Play Store,” or “reduced latency by X%” unless you have external evidence. There are no user or performance metrics in the repository.

---

## 6. LinkedIn Content

### LinkedIn Headline (choose one)

- Mobile Application Developer | Flutter & Kotlin | Offline-First Android | SQLite · Android Sensors · Localization
- Flutter & Android Developer | Building Privacy-First Mobile Products with Dart, Kotlin, and Native Android APIs
- Software Engineer · Flutter · Kotlin · Android · Offline-First Systems

### Featured Project Description (short)

> **Sukoon — Offline-first Android prayer companion**
> Built with Flutter, Dart, Kotlin, and SQLite. Sukoon automates Do-Not-Disturb at prayer/jamat times, calculates prayer times for 100 Pakistani cities, tracks namaz and streaks, estimates and plans qaza repayment, and provides a live Qibla compass using Android's fused rotation-vector sensor. Designed privacy-first: no accounts, no ads, no analytics, and no network calls in app code. Validated with 197 automated tests and zero `flutter analyze` issues.

### LinkedIn Post Draft

I built **Sukoon**, an offline-first Android prayer companion for Pakistan, as a solo project using Flutter, Dart, Kotlin, and SQLite.

What made it interesting technically:

- **Background reliability:** native Kotlin receivers, `AlarmManager`, exact-alarm fallback, DND save/restore, reboot/update recovery, and a 30-day schedule with a 48-hour rolling alarm horizon.
- **Offline data integrity:** SQLite schema v2 with a tested v1→v2 migration and idempotent qaza reconciliation so repeated app launches cannot inflate counts.
- **Sensor engineering:** Qibla direction from Android's fused rotation vector, geomagnetic declination correction, frame-rate-independent smoothing, calibration guidance, and fallback when no sensor exists.
- **Localization:** full English/Urdu experience with 219 parity-checked keys and RTL-aware layouts.
- **Privacy by design:** no backend, no accounts, no ads, no analytics, and no network calls in the app code.

The project currently has **197 passing automated tests**, **0 analyzer issues**, and a release AAB baseline around **19 MB** including debug symbols.

I am happy to talk about mobile architecture, Android background execution, or local-first app design.

#Flutter #Kotlin #AndroidDevelopment #MobileDevelopment #SQLite #OfflineFirst #SoftwareEngineering

### LinkedIn About-Section Project Paragraph

**Sukoon — Offline-First Android Prayer Companion (Flutter, Kotlin, SQLite)**  
Solo-built an Android app that automates prayer-time Do-Not-Disturb, calculates offline prayer times for 100 Pakistani cities, tracks namaz and streaks, estimates and plans qaza repayment, and provides a fused-sensor Qibla compass. Engineered native alarm/DND reliability across reboot and OEM restrictions, an idempotent SQLite ledger with schema migration, and full English/Urdu localization. Verified with 197 automated tests and zero analyzer issues; privacy-first with no accounts, ads, analytics, or network calls in app code.

---

## 7. STAR Interview Talking Points

### Reliability under Android background restrictions

- **Situation:** Prayer-time silencing must work with the app closed and across reboot, app updates, timezone changes, and aggressive OEM battery savers.
- **Task:** Ensure silence starts at the intended jamat time and the previous ringer state is always restored.
- **Action:** Put scheduling in native Kotlin receivers and `AlarmManager`; used exact alarms with a logged inexact fallback; stored a 30-day schedule and armed the next 48 hours; every silence path arms its own restore alarm; added boot, package-replace, timezone, and exact-alarm-permission receivers; added native queues for lock-screen actions.
- **Result:** The app can operate without opening the Flutter UI for the stored horizon, and repeated overlapping or interrupted sessions have explicit recovery paths.

### Data integrity in a local-first app

- **Situation:** The tracker contributes missed prayers to the qaza ledger, and naive counter increments caused counts to creep upward on repeated launches.
- **Task:** Make the ledger deterministic and safe to reconcile repeatedly.
- **Action:** Redesigned the schema to schema v2 with a `qaza_missed(date, prayer)` composite primary key, moved to set-based reconciliation, and wrote a v1→v2 migration that preserves visible totals and repayments.
- **Result:** Reconciliation is idempotent; 200 reconciliations of the same miss still produce one debt, with migration and ledger behavior covered by real SQLite tests.

### Smooth sensor-driven UX

- **Situation:** A Qibla dial built from low-rate raw sensor data felt laggy and could spin the long way around north.
- **Task:** Make heading motion accurate and smooth on budget Android devices.
- **Action:** Moved orientation fusion to Kotlin using Android's fused rotation vector at 50 Hz, applied geomagnetic declination, added a frame-driven exponential smoother with unwrapped angles, and stopped the ticker when settled.
- **Result:** The dial is frame-rate independent, receives accurate calibration signals from the platform, avoids 359°→0° spin glitches, and falls back to a static bearing when no sensor is available.

### Flutter performance and lifecycle optimization

- **Situation:** The Home screen rebuilds every second, the tracker loads many prayer-time days per month, and the Qibla tab stays alive inside an `IndexedStack`.
- **Task:** Keep entry-level Android devices responsive without changing product behavior.
- **Action:** Moved the countdown clock into a `ValueNotifier` so only the changing text rebuilds; memoized prayer calculations with a FIFO cache keyed by date, UTC offset, coordinates, method, and madhab; used `TickerMode` and `WidgetsBindingObserver` to stop hidden sensor/ticker work; and stopped the compass ticker once smoothing settled.
- **Result:** Per-second rebuilds and repeated solar calculations were removed, and hidden tabs no longer keep the sensor stream active.

### Offline-first and privacy engineering

- **Situation:** The target users may have limited connectivity and should not need an account for a religious utility.
- **Task:** Deliver all core features without a backend while keeping sensitive data on-device.
- **Action:** Bundled 100 cities, used offline prayer math and local SQLite/SharedPreferences, made GPS optional, pre-localized notifications into the native payload, and avoided network/analytics/ads dependencies.
- **Result:** Every core feature works offline; no user data leaves the device.

---

## 8. Accuracy Guardrails for the Resume Writer

Keep these constraints when tailoring the resume:

1. **Do not overstate release status.** The repository contains release tooling and docs; say “Play-ready Android release” or “release build verified” only if you have actually completed that step. Do not say “published on Google Play” without a live listing.
2. **Do not claim a team.** This is a solo project by Muhammad Anees.
3. **Do not claim backend, cloud, Firebase, push notifications, REST APIs, or analytics.** The app is explicitly local-only.
4. **Do not claim iOS support.** The iOS folder is a stock Flutter scaffold; native scheduling and DND features are Android-only.
5. **Do not claim a user base or ratings.** No such evidence exists in the repository.
6. **Keep technical names accurate:** Flutter, Dart, Kotlin, Android SDK, SQLite, SharedPreferences, `AlarmManager`, `BroadcastReceiver`, DND interruption filters, `MethodChannel`, `EventChannel`, `SensorManager`, rotation vector, geomagnetic declination, RTL localization, R8/resource shrinking.
7. **Use the verified metrics only:** 197 tests, 0 analyzer issues, 100 cities, 219 localization keys per language, 13 achievements, schema v2, 30-day/48-hour scheduling horizons, 0 network calls in app code.
8. **Be precise about “auto-silent.”** It schedules DND at the user's configured jamat time (adhan plus per-prayer offset), not at the raw adhan by default.
9. **Be precise about qaza.** The app produces an estimate and shows its calculation; it is not a religious ruling and should not be described as such.
10. **Use action verbs:** built, engineered, designed, implemented, automated, optimized, validated, localized, hardened, migrated.
