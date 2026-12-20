# Sukoon — Career Evidence Dossier
## SQA, QA Automation, Flutter, Backend, Python, and AI Role Assessment

**Prepared:** 2026-12-19  
**Project:** Sukoon (سکون), Android prayer companion  
**Developer:** Muhammad Anees  
**Repository:** `D:\Projects\sukoon`  
**Method:** Read-only codebase audit plus fresh local quality-gate execution. No source code, tests, or parallel-session files were modified; this new report is the only file added.

> **How to use this document with Claude or another resume writer:** Treat Sections 1–7 as the evidence base. Use Sections 8–12 for ATS keywords, tailored bullets, STAR stories, interview answers, and accuracy guardrails. Do not add claims that contradict Section 7 (scope limits) or Section 11 (claim guardrails).

---

## 1. Executive Summary

Sukoon is a substantial solo Flutter/Android project with unusually strong **mobile quality engineering evidence** for a personal project: **197 automated tests across 18 test files and 43 test groups**, a **clean `flutter analyze` run**, **six post-review bug-fix waves**, real-device testing documentation, a structured manual QA review template, an independent Python numerical oracle, SQLite migration testing against a real SQLite engine, and native Kotlin reliability code.

The project is strongest for:

1. **SQA / Mobile QA Automation** — high relevance.
2. **Flutter Developer** — high relevance.
3. **Android/Kotlin-adjacent Flutter roles** — medium-high relevance.
4. **Backend Developer** — low direct relevance; transferable data-integrity skills only.
5. **Python Developer** — low-to-medium direct relevance; one 93-line verification script only.
6. **AI Engineer / ML Engineer** — low direct relevance; no ML, model training, inference, NLP, LLM, or data-science stack exists in the repository.

### Honest Role-Fit Matrix

| Target role | Evidence strength from this project | Main supporting evidence | Main gap to disclose or fill |
|---|---|---|---|
| **SQA Engineer / Test Analyst** | **High** | 197 automated tests, 43 groups, regression suites, structured manual device-test plan, severity template, bug-fix history, release QA checklist | No CI pipeline, no code-coverage report, no formal bug tracker/Jira, no paid QA employment evidence |
| **Mobile QA Automation Engineer** | **High** | Flutter/Dart unit + SQLite FFI tests, pure-logic isolation, edge-case coverage, regression tests after device findings, structured QA checks | No `integration_test`, widget/golden tests, Appium/Maestro, CI, or device farm |
| **Flutter Developer** | **High** | 50 authored Dart files (8,337 lines), Material 3 UI, state/lifecycle handling, platform channels, SQLite, RTL localization, custom painting, performance fixes | No production backend integration, no app-store publication proof in repo |
| **Android Native / Kotlin (junior)** | **Medium** | 6 Kotlin files (1,913 lines): AlarmManager, DND, BroadcastReceivers, notification actions, SensorManager, permissions | No standalone Android-only production app or long professional Kotlin history |
| **Backend Developer** | **Low** | Schema design, transactions, migrations, idempotent reconciliation, validation, versioned JSON contracts, queue/drain logic | No HTTP server, REST/GraphQL API, auth, backend framework, production database server, ORM, cloud, Docker, or network integration |
| **Python Developer** | **Low–Medium** | 93-line independent Python oracle validating financial/date/Qibla math expectations | No Python application, framework, package, service, test suite, or production code |
| **AI / ML Engineer** | **Low** | Working with AI-assisted development workflows and verification discipline | No ML framework, dataset pipeline, model, training, inference, embeddings, LLM integration, or evaluation project |

### Recommended Application Strategy

- **Lead with SQA/QA Automation and Flutter roles.** Those are directly supported by the repository.
- For SQA, target titles such as **QA Engineer, Mobile QA Engineer, QA Automation Engineer (Mobile), Test Engineer, SDET (Mobile track)**.
- For Flutter, target **Flutter Developer, Mobile Application Developer (Flutter/Android), Junior/Mid Flutter Engineer**.
- For backend/python/AI roles, use this project only as a **supporting project** and add a separate demonstrable backend, Python, or ML project before claiming those specialties.

---

## 2. Freshly Verified Quality-Gate Results

These commands were run during this audit on 2026-12-19.

| Check | Command | Result |
|---|---|---|
| Static analysis | `flutter analyze` | **No issues found!** (26.5 s) |
| Full automated test suite | `flutter test` | **197 tests passed, 0 failed** (`+197: All tests passed!`) |
| Independent Python oracle | `python tool/verify_math.py` | Ran successfully; numeric expectations match documented examples |

### Independent Python Oracle Output Highlights

`tool/verify_math.py` independently re-implements the qaza estimator, Qibla bearing, plan math, and angle-delta logic. Verified outputs include:

- Deemed bulugh: **5316 days**
- Cautious male: **4252 days**
- Cautious female: **3189 days**
- Scenario S1: gap 3652, owed **3652** per prayer, total **21912** with Witr
- Scenario S2: gap 3652, hayd 839.816, nifas 80, owed **2733**
- Scenario S3: 75% prayed, owed **913** per prayer
- Scenario S4: deemed bulugh date **2014-10-04**, gap 4329
- Scenario S5: cautious female bulugh **2008-12-07**, owed **2486**
- Scenario S6: Witr off, 5 types, total **18260**
- Scenario S7 and S8: never-negative/clamped behavior confirmed at zero
- Qibla bearings: Islamabad **255.91°**, Karachi **267.74°**, Lahore **260.37°**, Peshawar **253.99°**
- Plan math: 913 remaining at 5/day = **183 days**; at 10/day = **92 days**
- Angle delta: 350→10 = **+20°**, 10→350 = **−20°**, opposite = **180°**

**Resume-safe wording:** “Built an independent Python reference implementation to cross-check Dart unit-test expectations for date, arithmetic, and spherical-bearing calculations.”

**Do not say:** “Built a Python backend” or “Python service” — the script is a verification tool, not production infrastructure.

---

## 3. Codebase Metrics (Measured, Not Estimated)

### 3.1 Source and Test Volume

| Area | Files | Lines | Notes |
|---|---:|---:|---|
| Authored Dart (`lib/`, excluding generated l10n) | 50 | 8,337 | Feature-first UI, domain, repositories, channels |
| Generated Dart localization (`lib/l10n/gen/`) | 3 | 2,952 | Generated output; excluded from authored-code claims |
| Kotlin native Android (`android/.../kotlin/`) | 6 | 1,913 | DND, alarms, receivers, native state, compass |
| Test Dart (`test/*_test.dart`) | 18 | 2,651 | 43 groups, 197 test cases |
| Test support helper | 1 | 29 | In-memory SQLite FFI helper |
| Python tooling (`tool/verify_math.py`) | 1 | 93 | Independent numeric oracle |
| Localization ARB files | 2 | 644 | 219 keys per language |
| City dataset (`assets/data/pk_cities.json`) | 1 | — | 100 Pakistani cities with English/Urdu names and coordinates |
| Git-visible commits at audit | — | — | 49 commits in visible history; latest committed hash `e815655` |
| Tracked files | — | — | 213 tracked files |

### 3.2 Architecture Distribution in `lib/`

| Layer / directory | Authored Dart lines | Main responsibility |
|---|---:|---|
| `lib/features/` | 5,032 | Home, tracker, qaza, Qibla, cities, settings, shell, common widgets |
| `lib/data/` | 1,075 | SQLite schema, repositories, auto-miss, pending logs, achievements, city data |
| `lib/prayer/` | 591 | Prayer calculations, windows, jamat offsets, schedule payloads |
| `lib/core/` | 436 | Preferences, dates, localization helpers, locale, location |
| `lib/native/` | 366 | MethodChannel/EventChannel wrappers and schedule sync |
| `lib/qaza/` | 240 | Pure qaza estimator and plan math |
| `lib/qibla/` | 210 | Qibla bearing math, heading smoother, compass service |
| `lib/l10n/gen/` | 2,952 | Generated localization classes (not authored) |

### 3.3 Key Project Constants and Scale

- **Localization keys:** 219 in `app_en.arb`, 219 in `app_ur.arb`
- **Cities:** 100
- **SQLite schema version:** 2; 6 tables: `prayer_log`, `period_day`, `qaza_state`, `qaza_log`, `qaza_missed`, `achievements`
- **Platform channels:** `sukoon/dnd` (MethodChannel), `sukoon/alarms` (MethodChannel), `sukoon/compass` (EventChannel)
- **Kotlin BroadcastReceiver classes:** 10
- **Schedule horizon:** 30 days stored in native state; 48 hours armed in `AlarmManager`
- **Auto-miss catch-up cap:** 60 days
- **Qaza planner:** 13 achievement definitions

---

## 4. Product and Feature Inventory (Technical Evidence)

### 4.1 Auto-Silent at Prayer/Jamat Time

- Schedules Do-Not-Disturb at the user's jamat time, not raw adhan, using per-prayer offsets (`lib/constants.dart`, `lib/prayer/jamat_offset.dart`).
- Saves the user's current Android interruption filter and restores that exact value after the session (`android/.../DndController.kt`).
- Supports 15/20/30-minute windows, per-prayer enable switches, Masjid Mode, notification actions (`End now`, `+15m`, `+30m`), and ongoing status cards.
- Uses `SCHEDULE_EXACT_ALARM` with runtime permission flow and inexact fallback rather than `USE_EXACT_ALARM`.
- Handles reboot, quick boot, package replacement, time/timezone changes, exact-alarm permission changes, and nightly schedule roll.
- Stores pre-localized notification strings in the native payload because Kotlin receivers run without a Flutter engine.

**Strong interview point:** Reliability architecture is explicit and defensive — every silence path arms its own restore alarm, overlapping sessions do not shorten an active window, and boot/time recovery catches up a lapsed or active prayer window.

### 4.2 Offline Prayer Times and 100-City Dataset

- Offline prayer-time calculation via the `adhan` package with default University of Karachi method and Hanafi Asr.
- Supports multiple calculation methods and madhabs; configurable per-prayer jamat offsets.
- Bundled 100-city Pakistani dataset with English and Urdu names; search and favorites work without network.
- Optional one-shot coarse GPS location, snapped to the nearest bundled city; no reverse-geocoding network call.
- Prayer calculations are memoized in a 96-entry insertion-ordered cache keyed by date, UTC offset, coordinates, method, and madhab (`lib/prayer/prayer_service.dart`).

### 4.3 Namaz Tracker, Streaks, Heatmap, and Excused Days

- Four-state check-off model (`not logged`, `prayed`, `jamaat`, `missed`) with closed-window cycle rules (`lib/data/prayer_log_repository.dart`).
- Automatic miss detection only after a prayer window closes; does not backfill days before the user started using the app (`lib/data/auto_miss_service.dart`).
- Current streak, best streak, monthly completion percentage, heatmap, day selection, and period/excused-day handling (`lib/features/tracker/`).
- Pending lock-screen notification taps are queued in native preferences and drained before auto-miss reconciliation to avoid falsely counting a prayer the user already logged.

### 4.4 Qaza Estimator, Ledger, Planner, and Achievements

- Pure-Dart estimator supporting remembered, deemed, and cautious bulugh modes; female hayd/nifas deductions; prayed-fraction input; Witr toggle; never-negative clamping (`lib/qaza/qaza_estimator.dart`).
- SQLite schema v2 separates the wizard/manual estimate (`qaza_state.initial_owed`) from tracker-derived misses (`qaza_missed`) and repayment events (`qaza_log`).
- Set-based, idempotent reconciliation (`QazaRepository.reconcileDates`) means repeated app launches cannot inflate the debt count.
- Hand-written v1→v2 migration preserves visible totals and repayments while converting folded counters to explicit missed rows.
- Repay/undo transactions cap at remaining debt and never go negative; planner calculates finish days, daily minutes, and plan streak; 13 achievement triggers unlock once each.

### 4.5 Qibla Compass

- Spherical great-circle bearing calculation verified for four Pakistani cities (`lib/qibla/qibla_math.dart`).
- Native Kotlin reads Android's fused `TYPE_ROTATION_VECTOR` and geomagnetic rotation vector at up to 50 Hz, with accelerometer/magnetometer fallback (`SukoonCompass.kt`).
- Remaps axes for screen rotation, adjusts magnetic heading with declination, and emits heading/accuracy over an EventChannel.
- Frame-rate-independent exponential smoother with unwrapped angles avoids 359°→0° spin glitches and stops ticking when settled (`lib/qibla/heading_smoother.dart`).
- Sensor stream stops when the tab is offscreen or app is backgrounded; native handler unregisters on cancel/dispose.

### 4.6 Settings, Permissions, Notifications, Localization, and Release Readiness

- Permission status truth table requires DND access, exact alarm permission, and notification permission (`DndStatus.coreGranted`).
- Primers explain DND, exact alarms, notifications, battery optimization, and OEM autostart; permanent denial routes the user to app settings.
- Full English/Urdu UI with RTL-aware layouts, bundled Noto Nastaliq Urdu, Latin-digit consistency, and 219-key parity tests.
- Release configuration enables R8 minify and resource shrinking; docs record AAB size checks and a 25 MB Play cap.
- Public-facing release docs, privacy policy, Play listing copy, data-safety answers, and exact-alarm declaration text are included.

---

## 5. Architecture and Engineering Strengths

### 5.1 Layered Architecture

```text
Flutter UI (Dart)
  AppShell → Home · Tracker · Qaza · Qibla · Settings
  Material 3 · English/Urdu RTL · ValueNotifier / ValueListenableBuilder
        │
        │ MethodChannels (sukoon/dnd, sukoon/alarms) + EventChannel (sukoon/compass)
        ▼
Pure Dart Domain + Data Layer
  PrayerService · PrayerWindow · SchedulePayload · QazaEstimator · PlanMath
  QiblaMath · HeadingSmoother · PendingLog · AutoMissService · Repositories
        │
        │ versioned JSON payload + native SharedPreferences (sukoon_state)
        ▼
Android Native Layer (Kotlin)
  MainActivity · DndController · PrayerAlarmScheduler · 10 Receivers
  SukoonCompass · NativeState · AlarmManager · NotificationManager · SensorManager
```

### 5.2 High-Value Engineering Practices Demonstrated

1. **Pure-domain isolation** — prayer windows, qaza math, plan math, Qibla math, date selection, and schedule-payload builders are pure Dart and directly unit-tested.
2. **Idempotent data writes** — composite primary keys and set-based reconciliation prevent count drift across repeated launches.
3. **Schema migration safety** — v1→v2 migration is tested against real SQLite through `sqflite_common_ffi`, including preserved totals, repayments, pending marks, and idempotency after upgrade.
4. **Explicit native state boundaries** — Flutter preferences and native `sukoon_state` are deliberately separated so Kotlin receivers never need a Flutter engine.
5. **Permission-safe degradation** — denied DND, exact-alarm, notification, location, or sensor permissions degrade to documented fallbacks instead of crashing.
6. **Lifecycle and resource discipline** — timers stop on pause, sensor streams stop offscreen/backgrounded, compass listener unregisters on dispose, and in-flight auto-miss sweeps are coalesced.
7. **Offline/privacy-by-design** — no HTTP client, no backend, no Firebase, no analytics SDK, no ads, and no network calls in app code.
8. **Localization parity** — EN/UR key parity, placeholder parity, and metadata sanity are automated tests rather than manual checks.
9. **Performance thinking** — memoized prayer computations, narrow `ValueListenableBuilder` rebuilds, deferred preference writes on slider drag end, and frame-rate-independent smoothing.
10. **Documented validation** — every review-fix wave records root causes, fixes, test count changes, analyzer result, Kotlin compile/release verification, and device test scripts.

## 6. SQA / QA Automation Evidence (Primary Strength)

### 6.1 Automated Test Summary

**Current measured result:** `flutter test` → **197 passed, 0 failed**.

```text
43 groups · 18 test files · 197 test cases · 2,651 test lines
```

The suites are not merely smoke tests. They target edge cases, state transitions, corrupt input, off-by-one boundaries, date rollovers, persistence, migrations, and cross-language contracts.

### 6.2 Test Suite Inventory

| Test file | Tests | Primary risks covered |
|---|---:|---|
| `qaza_ledger_test.dart` | 27 | Idempotent reconciliation, auto-miss corrections, Witr coupling, repay/undo, estimate-vs-tracker separation, full miss→correction story |
| `prayer_window_test.dart` | 18 | Fajr→sunrise, Zuhr→Asr, Isha→next Fajr, lapsed detection, fully-lapsed day, open-window rules, unknown prayer safety |
| `day_selection_test.dart` | 17 | Leap February, December wrap, month/year transitions, future-day guard, midnight rollover |
| `schedule_payload_test.dart` | 16 | Future-only filtering, sorting, disabled prayers, silence end calculation, pre-localized strings, versioned JSON contract |
| `heading_smoother_test.dart` | 14 | Frame-rate independence, no overshoot, 359/0 seam unwrapping, settle behavior, stalled-frame snap, invalid input bounds |
| `prayer_service_cache_test.dart` | 12 | Memo identity, key correctness, timezone/madhab/city differentiation, FIFO bound, range/next behavior, midnight crossing |
| `qaza_estimator_test.dart` | 12 | Bulugh modes, female deductions, prayed fraction, Witr toggle, zero/negative clamps, canonical keys |
| `plan_math_test.dart` | 11 | Finish-date rounding, honest daily minutes, plan streak walk-back, unfinished-today behavior, zero guards |
| `db_migration_test.dart` | 11 | Fresh v2 schema, v1→v2 data preservation, repayments, Witr mirroring, pending marks, non-negative counter, idempotent post-upgrade |
| `pending_log_test.dart` | 10 | Malformed JSON, non-list payloads, bad dates, unknown prayer keys, status allow-list, last-write-wins |
| `qibla_math_test.dart` | 10 | City bearings, degree normalization, shortest-path rotation, opposite direction, Kaaba edge case |
| `streak_test.dart` | 9 | 5/5 completeness, unfinished today, excused-day bridging, best streak, month stats, zero-denominator guard |
| `l10n_ext_test.dart` | 8 | Countdown formats, rollover, zero/past-due, Urdu translation, Latin digits |
| `jamat_offset_test.dart` | 7 | Learned delay accumulation, default preservation, clamping, invalid delay, out-of-range stored value |
| `cities_data_test.dart` | 5 | Dataset size, unique IDs, bilingual names, Pakistan bounding box, major-city coverage |
| `arb_parity_test.dart` | 4 | EN/UR key parity, placeholder parity, metadata validity, locale declaration |
| `next_silence_test.dart` | 4 | Earliest future jamat time, disabled prayers, midnight roll, no-enabled-prayer null case |
| `dnd_status_test.dart` | 2 | Permission truth table and map parsing |

### 6.3 Advanced Testing Techniques Present

1. **Independent numerical oracle** — `tool/verify_math.py` re-implements formulas independently in Python, reducing risk of copying bugs from the implementation under test.
2. **Real SQLite integration-style unit tests** — `sqflite_common_ffi` opens in-memory SQLite databases in `flutter test`, so migrations and ledger SQL execute against the same engine family as the device.
3. **Contract testing across Dart/Kotlin boundary** — `schedule_payload_test.dart` asserts `version == 2`, JSON-safe payload structure, shared strings, and predictive fields expected by the Kotlin side.
4. **Regression testing after device findings** — new tests were added after six review-fix waves:
   - V-1: 37 passing with 2 suites failing to load → 58 passing
   - Review-fix A: 58 → 114
   - Review-fix B: 114 → 121
   - Review-fix C: 121 → 140
   - Review-fix D: 140 → 154
   - Review-fix E: 154 → 191
   - Review-fix F: 191 → 197
5. **Boundary and edge-case design** — leap days, year/month rollovers, midnight crossing, negative/zero values, malformed JSON, unknown keys, future dates, and missing sensors/permissions.
6. **Idempotency testing** — same operation repeated 200 times still counts once; only first reconciliation reports a change.
7. **Data-integrity/migration testing** — migration tests verify user-visible totals and repayments do not move unexpectedly.
8. **Localization QA automation** — key and placeholder parity prevents missing or mismatched Urdu strings.
9. **Static analysis gate** — `flutter analyze` with `flutter_lints`; currently 0 issues.
10. **Documentation-as-contract** — `docs/skills/testing.md` defines test policy, suite responsibilities, and the rule never to weaken failing tests.

### 6.4 Manual / Device QA Evidence

The repository contains a structured manual testing process suitable for SQA interviews:

- `docs/VERIFY_PLAN.md` — wave-based device verification plan for permissions, real azan timing, reboot, battery saver, tracker flows, qaza wizard, Qibla, cities, notifications, Urdu/RTL, and release smoke tests.
- `docs/REVIEW_TEMPLATE.md` — repeatable test-round template with build/device/Android/OEM fields, blocker/bug/UI/copy sections, a per-prayer silence log, verdict, and severity rules.
- Real-device target documented as **Tecno Pova 2 / HiOS** with explicit OEM battery-optimization and autostart testing.
- Six post-review bug-fix waves with documented root causes and on-device repro prompts (`docs/PROJECT_STATE.md`).
- Release QA checklist in `docs/PLAY_RELEASE.md`: analyzer/test gates, AAB size, release smoke test, screenshots, privacy policy, testers, and sensitive-permission declaration.

**Interview-safe framing:** “Created a repeatable mobile QA process combining automated Dart/SQLite regression tests with a structured physical-device test script for permissions, alarm timing, reboot recovery, OEM battery restrictions, RTL localization, and release smoke checks.”

### 6.5 Defects Found and Fixed (Strong QA Story Material)

1. **Qaza count creeping upward on every launch**
   - Root causes: volatile in-widget `_autoMissedKeys` set lost on restart; auto-miss did not persist `prayer_log`; counter mutation lacked per-date identity.
   - Fix: schema v2, derived `qaza_missed` rows with composite primary key, set-based reconciliation, migration preserving visible totals.
   - Evidence: `docs/PROJECT_STATE.md` Review-fix A; 58→114 tests.

2. **Phone left silent after window ended**
   - Root causes: silence paths did not all arm their own restore alarm; delayed re-silence armed no restore; cancel-all missed delayed alarm; package replacement dropped alarms; no open-app watchdog; native receiver wrote Flutter prefs incorrectly.
   - Fix: dedicated session-end restore alarm armed by every silence path; watchdog `restoreIfLapsed`; package-replaced receiver; pending native queue for offsets.
   - Evidence: Review-fix B; 114→121 tests.

3. **Notifications not arriving reliably**
   - Root causes: `POST_NOTIFICATIONS` omitted from core permission state; permission request did not await result; permanent denial had no settings route; inexact alarms used for reminders; wrong small icon.
   - Fix: truthful permission state, awaited dialog, settings fallback, exact-or-best alarm helper, proper monochrome icon, notification-channel creation inside `notifySafe`.
   - Evidence: Review-fix C/F; 121→140 and 191→197 tests.

4. **Compass crawling / wrong-speed animation**
   - Root causes: spring simulation integrated inside delayed sensor callback and clamped to 50 ms; raw low-rate sensors; 359°/0° long-spin glitch.
   - Fix: fused native rotation vector at up to 50 Hz, frame-driven exponential smoothing with real `dt`, unwrapped angles, stopped ticker when settled.
   - Evidence: Review-fix D; 140→154 tests.

5. **Tracker silently corrupting yesterday's row after midnight**
   - Root cause: selection and visible month initialized once and never revisited while tab stayed alive in `IndexedStack`.
   - Fix: pure `day_selection.dart` functions + lifecycle roll-to-today behavior.
   - Evidence: Review-fix E; 154→191 tests.

6. **Month chevrons overwriting logged prayer statuses**
   - Root cause: changing visible month left selected day pointing at previous month, causing missing map entry to render as unlogged and a tap overwrote real status.
   - Fix: selection synchronized to month boundaries (`dayInMonth`), regression tests.

7. **Home rebuilding entire screen every second**
   - Root cause: `Timer.periodic` called `setState` on whole screen and recomputed prayer times multiple times per second, even backgrounded.
   - Fix: narrow `ValueListenableBuilder<DateTime>`, pause/resume timer, memoized `PrayerService.forDay`, FIFO cache bound.

8. **Sensor listener / Activity leak**
   - Root cause: `SukoonCompass` could outlive Activity while streaming.
   - Fix: retained handler reference and explicit `dispose()` unregistering listener.

9. **Search/notification/jamat edge cases**
   - Fixed hardcoded countdown strings, Urdu localization parity, slider drag platform-channel round-trips, invalid jamat offset learning, and next auto-silence display during adhan-to-jamat gap.

### 6.6 SQA Gaps to Be Honest About

The repository does **not** currently contain:

- CI configuration (`.github/workflows`, GitLab CI, Azure Pipelines)
- Coverage report or coverage threshold
- Widget tests, golden tests, or `integration_test` flows
- Appium, Maestro, Detox, or other device automation framework
- Dedicated test-management tooling (Jira/TestRail/Zephyr/Xray) or defect tracker
- Load/performance/fuzz/security testing suites
- Multi-device/emulator matrix or device farm evidence
- Accessibility automation (e.g. automated semantics audit)

**How to position:** This is strong **test design + regression + manual device QA** evidence, not full enterprise QA-platform ownership. For SQA roles, pair it with a small CI + coverage + integration-test addition if time permits.

---

## 7. Role-by-Role Evidence and Gaps

### 7.1 SQA / QA Automation Engineer — Recommended Primary Target

**Evidence to put on CV**

- Wrote/maintained **197 automated tests across 18 files and 43 groups**, covering domain math, persistence, migrations, payload contracts, localization, and edge cases.
- Added **regression tests for every device-found logic bug**; suite grew from 37 to 197 tests across fix waves.
- Built a **real SQLite in-memory migration/ledger test harness** using `sqflite_common_ffi`.
- Created an **independent Python numerical oracle** to cross-validate Dart expectations for qaza math, plan math, Qibla bearings, and angle deltas.
- Wrote a **structured manual device QA plan** covering permissions, DND, exact alarms, reboot recovery, OEM battery savers, notifications, tracker, qaza, compass, cities, RTL Urdu, and release smoke checks.
- Created a **severity-based review template** and audited real-device behavior on Tecno/HiOS.
- Achieved **0 `flutter analyze` issues** and clean automated suite.

**Best-fit job titles**

- SQA Engineer
- QA Engineer (Mobile)
- Mobile QA Automation Engineer
- Test Engineer
- SDET — Mobile/Flutter track
- Quality Analyst — Android

**What to emphasize in interviews**

- Test-case design from requirements and failure modes.
- Regression suite growth after real defects.
- Root-cause analysis of state corruption, lifecycle bugs, idempotency, and persistence.
- Difference between automated unit/integration-style tests and physical-device verification.
- Honest discussion of CI/coverage/integration-test gaps and how you would add them.

### 7.2 Flutter Developer — Recommended Primary Target

**Evidence to put on CV**

- Built a **50-file, 8,337-line authored Dart application** with Material 3 UI, five-tab shell, state management, custom painting, RTL localization, and platform channels.
- Implemented offline prayer times, city selection, tracker/heatmap, qaza wizard/dashboard/planner, achievements, Qibla compass UI, settings, permission primers, and notification flows.
- Integrated Flutter with native Kotlin through **two MethodChannels and one EventChannel** with versioned JSON contracts.
- Implemented local persistence via SQLite (`sqflite`) with schema v2 and migration, plus `shared_preferences` and native preference mirrors where lifecycle required it.
- Optimized performance: memoized solar calculations, narrow rebuilds, paused timers/sensors, deferred slider persistence, frame-rate-independent animation.
- Supported **English and Urdu RTL** with 219 localization keys and automated parity tests.

**Best-fit job titles**

- Flutter Developer
- Mobile Application Developer (Flutter/Android)
- Flutter Engineer
- Junior/Mid Mobile Engineer

**Gaps**

- No REST/GraphQL backend integration, authentication, cloud sync, push backend, or app-store publication proof in repository.
- Mostly solo project; interviewers will probe collaboration, code review, and production maintenance.

### 7.3 Backend Developer — Low Direct Fit

**Transferable evidence**

- Designed a normalized SQLite schema with six tables, composite primary keys, indexes, and transactional repository methods.
- Wrote a hand-rolled v1→v2 migration preserving user-visible invariants.
- Implemented idempotent set reconciliation and transactional repay/undo operations.
- Designed versioned JSON contracts across Flutter/Kotlin boundaries.
- Built a native queue/drain mechanism for actions occurring while the app is closed.
- Maintained strict data-integrity invariants (non-negative balances, capped repayment, no overwrite of user-set status).

**Why fit is low**

- The project explicitly has **no backend**: no HTTP framework (FastAPI/Express/Django/Spring), no REST/GraphQL API, no auth/session service, no server database (Postgres/MySQL/Mongo), no ORM, no Docker/Kubernetes, no cloud deployment, no message broker, no caching layer.
- `CLAUDE.md` and `README.md` explicitly state there is no backend, Firebase, analytics, or network dependency.

**Resume positioning**

- Do not title the project as “backend.” Describe it as “local-first data layer / persistence and integrity engineering.”
- If applying to backend roles, add a separate backend project (e.g. FastAPI + PostgreSQL + auth + tests + Docker) rather than stretching Sukoon.

### 7.4 Python Developer — Low-to-Medium Direct Fit

**Evidence**

- `tool/verify_math.py` independently re-implements qaza estimation, plan math, Qibla spherical trig, and angle-delta logic.
- Uses Python `math` and `datetime` to derive expected numeric outputs that were then encoded as Dart unit-test expectations.
- Shows ability to write a reference implementation and use it as a numerical oracle.

**Why fit is low-to-medium**

- Only one 93-line Python file exists; no Python package, application, framework, API, test suite, dependency management, or production usage.
- Do not claim “Python developer” based solely on this script; use it as evidence of cross-language verification and scripting.

**If targeting Python roles:** add a separate Python project (FastAPI/Flask service, pytest suite, data processing/ETL, or ML pipeline) before leading with Python.

### 7.5 AI / ML Engineer — Low Direct Fit

**Evidence**

- The project demonstrates structured, iterative work with AI coding agents: wave prompts, review-fix loops, verification gates, and strict non-weakening test policy.
- The engineering process is notable for using AI as an implementation assistant while requiring compiler/tests/device verification as source of truth.

**Why fit is low**

- No machine learning framework (TensorFlow, PyTorch, scikit-learn, JAX, etc.), training/inference code, datasets, model evaluation, embeddings, NLP, recommendation system, computer vision, or LLM integration exists in the repository.
- No `requirements.txt`, `pyproject.toml`, notebooks, model artifacts, or ML dependencies.
- Therefore this project is **not** evidence of AI/ML engineering capability. It is evidence of disciplined AI-assisted software development and verification.

**If targeting AI roles:** build a separate demonstrable ML/AI project with real data, model or API integration, evaluation metrics, and deployment/tests. Use Sukoon only as a supporting software-engineering project.

---

## 8. ATS Keyword Bank (Verified Only)

Use only keywords that match the target job description. All terms below are supported by the repository.

### 8.1 Testing / SQA

`Unit Testing`, `Regression Testing`, `Edge-Case Testing`, `Integration-Style Testing`, `Migration Testing`, `Contract Testing`, `Localization Parity Testing`, `Static Analysis`, `Test Planning`, `Manual Device Testing`, `Root Cause Analysis`, `Defect Reproduction`, `Severity Classification`, `QA Documentation`, `Flutter Test`, `sqflite_common_ffi`, `SQLite`, `Python Verification Script`.

Avoid “CI/CD” unless you actually add CI; the repository has no CI configuration.

### 8.2 Flutter / Dart / Mobile

`Flutter`, `Dart 3`, `Material 3`, `State Management`, `ValueNotifier`, `ValueListenableBuilder`, `CustomPainter`, `AnimationController`, `IndexedStack`, `TickerMode`, `RTL Localization`, `Flutter Localizations`, `ARB`, `sqflite`, `shared_preferences`, `geolocator`, `adhan`, `flutter_svg`, `flutter_animate`, `MethodChannel`, `EventChannel`, `Android`, `Kotlin`, `API 24+`, `Offline-First`, `Local-First Architecture`.

### 8.3 Android Native

`Kotlin`, `Android SDK`, `AlarmManager`, `SCHEDULE_EXACT_ALARM`, `setExactAndAllowWhileIdle`, `BroadcastReceiver`, `BOOT_COMPLETED`, `MY_PACKAGE_REPLACED`, `TIMEZONE_CHANGED`, `Do Not Disturb`, `INTERRUPTION_FILTER_ALARMS`, `NotificationManager`, `Notification Channels`, `PendingIntent`, `SensorManager`, `TYPE_ROTATION_VECTOR`, `geomagnetic declination`, `R8 minification`, `resource shrinking`.

### 8.4 Data / Backend-Transferable

`SQLite`, `Database Schema Design`, `Schema Migration`, `Transactions`, `Composite Primary Keys`, `Indexes`, `Idempotent Reconciliation`, `Data Integrity`, `Repository Pattern`, `SharedPreferences`, `Versioned JSON Contracts`, `Queue/Drain Pattern`, `Local-First Persistence`.

### 8.5 Python / Verification

`Python`, `math`, `datetime`, `Reference Implementation`, `Numerical Oracle`, `Cross-Language Verification`, `Test Expectation Validation`.

---

## 9. Resume Bullet Bank by Role

Choose 3–5 bullets per role. Keep metrics exact: **197 tests**, **18 test files**, **43 test groups**, **0 analyzer issues**, **50 authored Dart files**, **8,337 authored Dart lines**, **6 Kotlin files / 1,913 lines**, **100 cities**, **219 EN/UR localization keys**, **schema v2**.

### 9.1 SQA / Test Engineer Bullets

- Built and maintained **197 automated tests across 18 files and 43 groups** for a Flutter/Android app, covering calculation accuracy, date boundaries, persistence, migrations, contract compatibility, localization parity, and corrupt-input handling.
- Created a **real SQLite in-memory test harness** with `sqflite_common_ffi` to validate schema creation and v1→v2 migrations against the same SQL engine family used on-device.
- Developed an **independent Python reference oracle** to cross-check Dart unit-test expectations for qaza estimation, repayment planning, Qibla bearing, and angle math.
- Added **regression tests for every device-discovered logic defect**, expanding the suite from **37 to 197 passing tests** across six review-fix waves while maintaining **0 `flutter analyze` issues**.
- Authored a **structured physical-device QA plan and severity-based review template** covering DND, exact alarms, reboot/package-replacement recovery, OEM battery restrictions, notifications, RTL Urdu, tracker, qaza, compass, cities, and release smoke checks.
- Verified and documented high-risk reliability scenarios including overlapping silence sessions, stale DND cleanup, lock-screen quick-log queues, malformed native JSON, midnight/date rollovers, and migration data preservation.

### 9.2 QA Automation / SDET Bullets

- Engineered deterministic, pure-Dart test seams for scheduling, prayer windows, qaza math, plan math, Qibla math, heading smoothing, date selection, and payload generation.
- Added contract tests for the **Dart↔Kotlin version-2 JSON schedule payload**, validating required fields, sorting, future filtering, shared strings, and notification blocks.
- Wrote idempotency tests proving repeated reconciliation (200 repetitions) and repeated auto-miss sweeps do not inflate user debt or overwrite explicit user status.
- Automated localization QA for **219 English and Urdu keys**, enforcing key parity, placeholder parity, and metadata validity.
- Built queue-parser tests rejecting malformed JSON, invalid dates, unknown prayer keys, disallowed statuses, and non-object entries while preserving valid entries.
- Combined automated checks with a documented physical-device regression checklist for Android permission and background-execution risks.

### 9.3 Flutter Developer Bullets

- Built a **50-file, 8,337-line authored Flutter/Dart** offline-first Android application with Material 3 UI, five-tab shell, custom painting, animation, and full English/Urdu RTL localization.
- Integrated Flutter with native Kotlin via **two MethodChannels and one EventChannel**, including a versioned JSON schedule contract and a native sensor stream.
- Implemented SQLite persistence with schema v2, transactional repositories, migration, idempotent reconciliation, and local storage of tracker, qaza, repayment, period-day, and achievement data.
- Implemented offline prayer-time computation for **100 Pakistani cities**, memoized with a bounded FIFO cache keyed by date, timezone offset, coordinates, calculation method, and madhab.
- Improved UI performance by replacing per-second whole-screen rebuilds with `ValueListenableBuilder`, pausing timers/sensors in background/offscreen states, deferring preference writes during slider drag, and using frame-rate-independent smoothing.
- Built a fused-sensor Qibla compass UI with native rotation-vector handling, declination correction, calibration guidance, no-sensor fallback, and shortest-path needle animation.

### 9.4 Backend-Transferable Bullets (Use Carefully)

- Designed a six-table SQLite schema with transactional repositories, composite keys, indexes, and a hand-written v1→v2 migration preserving visible totals and repayments.
- Implemented set-based idempotent reconciliation so repeated launches converge on the same ledger state instead of incrementing counters.
- Designed versioned JSON contracts and a native queue/drain workflow for actions executed while the app process is closed.
- Enforced data-integrity invariants: capped repayments, non-negative balances, provenance tracking, and no overwrite of user-entered prayer status.

**Caution:** These bullets describe local persistence/data-integrity engineering. Do not imply a server, API, cloud database, or backend service.

### 9.5 Python / AI-Supporting Bullets

- Created a **93-line independent Python numerical oracle** to verify qaza estimator outputs, Qibla bearings, plan calculations, and angle-delta expectations used by Dart tests.
- Used compiler, static analysis, automated tests, independent cross-language calculation, and physical-device verification as truth sources during an iterative AI-assisted development workflow.

**Caution:** Do not label this “Python backend” or “AI/ML engineering.” Add a separate project for those roles.

---

## 10. STAR Interview Stories

### 10.1 Data Integrity: Qaza Count Creeping Up on Every Launch

- **Situation:** Opening the app repeatedly incremented the same missed prayer in the qaza ledger.
- **Task:** Make the tracker-to-qaza relationship deterministic and migration-safe for existing testers.
- **Action:** Identified three stacked causes (in-memory miss set, missing persistent log row, mutated counter), redesigned schema v2 with `qaza_missed(date, prayer)` primary key, moved to derived counts and set-based reconciliation, wrote v1→v2 migration preserving visible totals, and added real-SQLite migration/ledger tests.
- **Result:** 200 reconciliations produce one debt; totals remain stable across launches and upgrades; suite increased from 58 to 114 tests.

### 10.2 Reliability: Phone Left Silent After Prayer Window

- **Situation:** Physical-device testing showed the ringer sometimes stayed off after the silence window.
- **Task:** Guarantee every silence path has a matching restore path.
- **Action:** Audited all silence entry points, moved restore-alarm ownership into `enableSilenceUntil`, added `restoreIfLapsed` watchdog, added package-replacement recovery, fixed delayed-alarm cancellation, and queued native offset actions so Dart applies them against effective defaults.
- **Result:** Masjid Mode, delayed re-silence, reboot, package replacement, and master-off paths all restore safely; tests rose from 114 to 121 with documented device scripts.

### 10.3 SQA Automation: Real SQLite Migration Harness

- **Situation:** Unit-testing pure functions was insufficient for a schema migration that changes user-visible qaza totals.
- **Task:** Exercise the same SQL behavior used on-device inside `flutter test`.
- **Action:** Added `sqflite_common_ffi`, created in-memory database helpers, built v1 fixtures, verified fresh-v2 schema and migration invariants, and tested post-migration idempotency.
- **Result:** 11 migration tests cover totals, repayments, Witr mirroring, pending marks, non-negative counters, and repeated reconciliation.

### 10.4 Performance: Per-Second Whole-Screen Rebuild

- **Situation:** Home screen timer rebuilt the screen and recomputed solar tables roughly three times per second, even backgrounded.
- **Task:** Reduce wasted work without changing UI behavior.
- **Action:** Added a bounded memo cache for prayer calculations keyed by every input that changes results, replaced full-screen timer `setState` with a narrow `ValueListenableBuilder`, and paused/resumed the ticker with app lifecycle.
- **Result:** Countdown remains responsive while solar tables are reused and background work stops.

### 10.5 Sensor UX: Compass Crawling and Long-Way Spins

- **Situation:** Qibla dial moved at the wrong speed and could spin 359° the long way around.
- **Task:** Make heading motion accurate, smooth, and frame-rate independent.
- **Action:** Moved sensor fusion to Kotlin using fused rotation vector at up to 50 Hz, added geomagnetic declination and screen-rotation remapping, implemented unwrapped shortest-path exponential smoothing driven by real frame `dt`, stopped ticker when settled, and added leak-safe disposal.
- **Result:** Dial motion is consistent across frame rates, avoids seam spin, exposes calibration accuracy, and falls back to static bearing without a sensor.

### 10.6 Process: AI-Assisted Development With Verification Gates

- **Situation:** The app started from an unverified generated codebase.
- **Task:** Turn it into a testable, release-minded project without weakening quality gates.
- **Action:** Used wave-based implementation, review-fix cycles from real-device reports, compiler/analyzer/test gates, independent Python oracle, migration tests, and explicit scope/bug documentation.
- **Result:** Analyzer clean, 197 tests passing, six documented fix waves, and a repeatable system for turning device findings into regression tests.

---

## 11. Claim Guardrails (Do Not Overstate)

### Safe Claims

- “Solo Flutter/Android project” — supported.
- “197 passing automated tests across 18 files and 43 groups” — freshly verified.
- “0 `flutter analyze` issues” — freshly verified.
- “50 authored Dart files / 8,337 authored Dart lines” — measured excluding generated l10n.
- “6 Kotlin files / 1,913 lines” — measured.
- “100 Pakistani cities” — verified.
- “219 localization keys in English and Urdu” — verified.
- “SQLite schema v2 with tested v1→v2 migration” — verified by code + tests.
- “Real SQLite FFI test harness” — verified.
- “Independent Python numerical verification script” — verified by code + execution.
- “No network calls / no backend / offline-first” — verified by code and dependencies.
- “Physical-device QA documentation for Tecno/HiOS” — supported by repo docs; phrase as documented test plan/devices, not as an independent audited test lab.

### Claims to Avoid or Qualify

| Avoid | Why | Safer wording |
|---|---|---|
| “Published on Google Play” | No live listing proof in repo | “Prepared for Play release / release-ready Android app” |
| “Backend developer on Sukoon” | No backend exists | “Local persistence and data-integrity layer” |
| “Built REST APIs / microservices” | None exist | Do not claim |
| “Python developer on Sukoon” | Only a 93-line verification script | “Python numerical verification tooling” |
| “AI/ML engineer on Sukoon” | No ML/AI runtime or model code | “AI-assisted development workflow with verification gates” |
| “CI/CD pipeline” | No CI config exists | “Local quality gates; CI-ready test suite” |
| “80% / 90% code coverage” | No coverage report | “197 tests covering …” (list areas) |
| “Widget/integration/E2E tests” | No widget/golden/`integration_test` files | “Unit and SQLite integration-style tests + manual device scripts” |
| “Enterprise QA tooling (Jira/TestRail)” | Not present | “Structured Markdown test plan/review template” |
| “iOS support” | iOS runner is stock scaffold; native scheduling is Android-only | “Android 7.0+ / API 24+ app” |
| “Team lead / team project” | Repo identifies solo developer | “Solo developer” |
| “User base / ratings / downloads” | No evidence | Do not claim |

### Exact Wording for Test Count

Preferred:

> “Wrote and maintained 197 automated tests across 18 files and 43 groups in a Flutter/Android project, with a clean `flutter analyze` run.”

Avoid:

> “Achieved 197 tests after expanding from 37” without context — okay in interview/story form, but on a CV prefer current count and selected outcome.

---

## 12. Suggested Interview Q&A (SQA and Flutter)

### “What kind of testing did you do?”

Answer with four layers:

1. **Pure unit tests** for date math, prayer windows, qaza estimator, plan math, Qibla math, heading smoothing, payload builders, and localization helpers.
2. **Persistence/migration tests** using real in-memory SQLite via `sqflite_common_ffi`.
3. **Contract tests** for the version-2 JSON schedule payload shared between Dart and Kotlin.
4. **Structured manual device testing** for permissions, DND, exact alarms, reboot, OEM battery savers, notifications, RTL, and release smoke checks.

### “How did you decide what to test?”

Answer:

- Pure business rules and numeric formulas first, because errors are silent and costly.
- Boundary conditions: midnight, month/year rollover, leap day, future/past filtering, zero/negative values, malformed JSON, unknown keys.
- State transitions: logged → missed → corrected, repay → undo, estimate vs tracker misses, silence → restore.
- Native boundaries: JSON contract, permission truth table, pending queue parsing, and device-only behaviors call out to manual scripts.

### “How did you handle a bug found on device?”

Use the qaza count or stuck-silent story:

- Reproduce with explicit preconditions.
- Identify all contributing root causes rather than patching one symptom.
- Fix the structural invariant (derived ledger rows / restore alarm owned by every silence path).
- Add regression tests for the logic-level portion.
- Add a manual device verification script for the native-only behavior.
- Re-run analyzer and full suite; document result.

### “What is your biggest testing gap?”

Strong, honest answer:

> “The current project has strong unit and SQLite integration-style coverage plus structured manual device testing, but it does not yet have CI, coverage reporting, widget/golden tests, or Maestro/Appium device automation. My next step would be to add GitHub Actions running `flutter analyze` and `flutter test`, publish coverage, add widget tests for critical permission/settings flows, and add a Maestro flow for the DND/notification paths that require a device.”

### “Why should we hire you for SQA?”

Answer:

- You have already built a multi-layer test strategy, not just run test cases.
- You investigate root causes across Dart, SQLite, Kotlin, Android permissions, notifications, and lifecycle.
- You treat tests as contracts and never weaken them to make a build green.
- You combine automation with real-device verification for mobile risks that unit tests cannot simulate.

### “Can you do backend or AI?”

Honest answer:

> “Sukoon is intentionally offline with no backend and no ML. It gives me strong transferable skills in schema design, migrations, idempotency, versioned contracts, Python verification, and disciplined AI-assisted development. For backend or AI roles, I would present Sukoon as supporting engineering evidence and rely on dedicated backend/AI projects for the core specialization.”

---

## 13. Concrete Next Steps to Strengthen CV (Optional)

These are not required for the current report, but they would close gaps:

1. **Add CI** — GitHub Actions running `flutter analyze` and `flutter test`; upload test output.
2. **Add coverage** — `flutter test --coverage`, document percentages by area.
3. **Add widget tests** — permission primer, settings toggles, tracker tap cycle, qaza dashboard, empty/error states.
4. **Add one integration-style flow** — `integration_test` or Maestro for launch → city select → tracker log → qaza update.
5. **Create a separate backend project** — FastAPI/Express + PostgreSQL/SQLite + auth + transactions + pytest/Jest + Docker.
6. **Create a separate Python project** — FastAPI/Flask service or data/ETL pipeline with `pytest`, typing, and clean architecture.
7. **Create a separate AI/ML project** — a real model or LLM/RAG workflow with dataset, evaluation metrics, tests, and documented limitations.

---

## 14. Exact Source Index for Resume Writer

### Core Quality / Testing

- `test/` — 18 test files, 197 tests, 43 groups
- `test/support/test_db.dart` — in-memory SQLite FFI helper
- `tool/verify_math.py` — independent Python oracle
- `docs/skills/testing.md` — test policy and suite contract
- `docs/VERIFY_PLAN.md` — device verification plan
- `docs/REVIEW_TEMPLATE.md` — structured QA review template and severity rules
- `docs/PROJECT_STATE.md` — wave log, root causes, fix history, test counts
- `docs/PLAY_RELEASE.md` — release QA checklist and sensitive-permission declaration

### Core Flutter / Domain

- `lib/qaza/qaza_estimator.dart` — bulugh/estimate math
- `lib/qaza/plan_math.dart` — planner math and plan streak
- `lib/prayer/prayer_window.dart` — prayer window boundaries
- `lib/prayer/prayer_service.dart` — offline prayer times + memo cache
- `lib/prayer/schedule_payload.dart` — versioned JSON payload builder
- `lib/prayer/jamat_offset.dart` — learned jamat offsets + next silence target
- `lib/qibla/qibla_math.dart` — spherical Qibla bearing + angle delta
- `lib/qibla/heading_smoother.dart` — frame-rate-independent compass smoother
- `lib/data/db.dart` — SQLite schema v2 + v1→v2 migration
- `lib/data/qaza_repository.dart` — ledger transactions + idempotent reconciliation
- `lib/data/prayer_log_repository.dart` — tracker persistence/status cycle
- `lib/data/auto_miss_service.dart` — catch-up sweep + reconciliation ordering
- `lib/data/pending_log.dart` — corrupt-input-safe queue parser
- `lib/data/pending_log_service.dart` — native queue drain/apply

### Native Android / Reliability

- `android/app/src/main/kotlin/com/anees/sukoon/MainActivity.kt` — channels + permission result handling
- `android/app/src/main/kotlin/com/anees/sukoon/DndController.kt` — DND save/restore + session recovery
- `android/app/src/main/kotlin/com/anees/sukoon/PrayerAlarmScheduler.kt` — exact/inexact alarms + nightly roll
- `android/app/src/main/kotlin/com/anees/sukoon/Receivers.kt` — 10 broadcast receivers
- `android/app/src/main/kotlin/com/anees/sukoon/NativeState.kt` — native schedule/session/queue storage
- `android/app/src/main/kotlin/com/anees/sukoon/SukoonCompass.kt` — fused sensor EventChannel
- `android/app/src/main/AndroidManifest.xml` — permissions + receivers

### Product / Documentation

- `README.md` — full architecture, feature, testing, and privacy overview
- `lib/l10n/app_en.arb`, `lib/l10n/app_ur.arb` — 219 keys each
- `assets/data/pk_cities.json` — 100-city bilingual dataset
- `docs/privacy-policy.md` — privacy policy
- `docs/listing_en.md`, `docs/listing_ur.md` — store listing copy

---

## 15. One-Paragraph Master Summary (Copy into a Resume Writer)

Muhammad Anees built Sukoon, a solo offline-first Android prayer companion using Flutter, Dart, Kotlin, and SQLite. The project includes a feature-first Material 3 UI, native Android DND and exact-alarm scheduling across reboot/timezone/package-update boundaries, offline prayer calculation for 100 Pakistani cities, a tracker with streaks and excused days, a qaza estimator and idempotent repayment ledger with a tested schema v1→v2 migration, a fused-sensor Qibla compass, full English/Urdu RTL localization with 219 keys per locale, and no backend, ads, analytics, or network calls in app code. The strongest career evidence is in mobile quality engineering: 197 passing automated tests across 18 files and 43 groups, 0 `flutter analyze` issues, an in-memory real-SQLite migration harness, contract tests for the Dart↔Kotlin payload, an independent Python numerical oracle, structured physical-device QA plans, and six review-fix cycles that converted real-device defects into regression tests. This project is highly relevant to SQA/mobile QA automation and Flutter roles; it provides only transferable persistence/verification evidence for backend, Python, or AI/ML roles, which should be supported by separate specialized projects.
