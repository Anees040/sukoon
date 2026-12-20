# PROJECT_STATE — Sukoon (سکون) v0

> The agent MUST read this file at the start of every session and update it
> at the end of every wave. This is the single source of truth for progress.

**App:** Sukoon — auto-silent at prayer times + namaz tracker + qaza-e-umri + qibla + PK cities · EN/UR
**Package:** `com.anees.sukoon` · **Version:** 0.9.2+3 · **Budget:** 12–18 MB (cap 25)
**Gates:** Aug 23 (closed test live, ≥12 testers) · Sep 6 (production submitted)
**Generated:** v0 codebase written by Notion AI on Aug 11, 2026 — **never compiled**.
Expect real compile/analyze errors in V-1. That is normal and planned.

## Wave status

| Wave | Scope | Status |
|---|---|---|
| SS-0 setup | pubspec, l10n, lints, .gitignore, INSTALL | ✅ generated |
| SS-1 theme | Ember Night theme.dart, constants | ✅ generated |
| SS-2 shell | app shell, 5 tabs, locale switch | ✅ generated |
| SS-3 prayer times | adhan wrapper, home screen, countdown | ✅ generated |
| SS-4 silent engine (Dart) | schedule payload, channels, sync | ✅ generated |
| SS-5 silent engine (native) | Kotlin: DND, alarms, receivers, boot | ✅ generated |
| SS-6 permissions | primers, status card, battery sheet | ✅ generated |
| SS-7 tracker | log, streaks, heatmap, period mode | ✅ generated |
| SS-8 qaza wizard+estimator | 3 bulugh modes, female deductions | ✅ generated |
| SS-9 qaza dashboard+plan | ledger, repay, plan, reminder | ✅ generated |
| SS-10 achievements | 13 achievements, confetti wall | ✅ generated |
| SS-11 qibla | compass, sensors, calibration UX | ✅ generated |
| SS-12 cities | 100-city offline list, detail, favorites | ✅ generated |
| SS-13 polish+release | listing/privacy/release docs + brand PNGs generated; launcher icons & splash wiring happen locally | ⚠️ partial (finish in V-6) |
| Tests | 7 pure-Dart suites, math Python-verified | ✅ generated |
| V-1 compile-to-green | `pub get` → `analyze` → `test` all green | ✅ done (2026-08-13) · analyze 0 issues, 58 tests pass, release AAB builds |
| V-2 silent core on device | grant flows, azan silence, reboot | ⬜ pending |
| V-3 tracker+qaza on device | logging, wizard, plan, confetti | ⬜ pending |
| V-4 qibla+cities+notifs | compass, city times, reminders | ⬜ pending |
| V-5 Urdu/RTL audit | every screen in ur, COPY_REVIEW | ⬜ pending |
| V-6 release | icons, splash, keystore, aab, size | ⬜ pending |
| **Review-fix A** | qaza double-increment + auto-miss | ✅ done (2026-08-24) · analyze 0 issues, 114 tests pass |
| Review-fix B | stuck-silent: restore alarms never armed | ✅ done (2026-08-24) · analyze 0 issues, 121 tests pass |
| Review-fix C | real phone notifications + 30-day smart schedule | ✅ done (2026-08-24) · analyze 0 issues, 140 tests pass |
| Review-fix D | professional compass (native rotation vector) | ✅ done (2026-08-24) · analyze 0 issues, 154 tests pass |
| Review-fix E | whole-app bug sweep + final green gate | ✅ done (2026-08-24) · analyze 0 issues, 191 tests pass |
| Review-fix F | auto-silent + notification reliability (Android 12+/OEM) | ✅ done (2026-12-16) · analyze 0 issues, 197 tests pass, debug APK builds |

## Decision log (v0 deviations from Master Plan — intentional)

1. **DND mechanism:** `INTERRUPTION_FILTER_ALARMS` + save/restore of the
   user's previous filter, instead of PRIORITY-policy mutation. Simpler and
   predictable on OEM skins. Revisit only if testers report media apps muted.
2. **Estimator formula:** deduct-first — `owed = ceil((gap − hayd − nifas) × (1 − prayedFraction))`.
   Deductions apply before the prayed-fraction (master plan §4 ordered it
   after). Deduct-first is more generous to the user and easier to defend;
   the explainer screen describes exactly this order.
3. ~~**No bundled Urdu font (0 MB).** System fallback + `height: 1.9`.~~
   **SUPERSEDED (pre-Wave A):** NotoNastaliqUrdu Regular + Bold are now declared
   in pubspec and bundled (~1 MB raw / ~556 KB in the AAB) — OEM Urdu fallbacks
   were rendering naskh, not Nastaliq. Medium + SemiBold sit in assets/fonts/
   undeclared, so they cost nothing; delete them for tidiness.
4. ~~**Compass:** `sensors_plus` rotation-vector math instead of the
   flutter_qiblah package (one less transitive dependency; qibla_math.dart
   is ours and unit-tested).~~
   **SUPERSEDED (Review-fix D):** the compass now reads Android's fused
   `TYPE_ROTATION_VECTOR` over the `sukoon/compass` EventChannel — which is what
   `Channels.compass` in lib/constants.dart always described. `sensors_plus` is
   gone from pubspec. It could only deliver *raw* accelerometer/magnetometer/
   gyroscope at a 200 ms default interval and could not reach the platform fusion
   at all, so no amount of Dart filtering made it feel live. qibla_math.dart is
   unchanged and still ours.
5. **Streak rule:** excused (period) days count as COMPLETE for streaks and
   are excluded from month denominators — “your streak stays safe.”

## Known-unverified (check FIRST in V-1)

- `adhan` package API names in `lib/prayer/prayer_service.dart`
  (`CalculationMethod.karachi`, `Madhab.hanafi`, `PrayerTimes`,
  `Coordinates`) — verify against adhan ^2.0.0-nullsafety.2.
- `geolocator` v13 / `sensors_plus` v6 API shapes in `lib/core/location.dart`
  and `lib/qibla/compass_service.dart`.
- `flutter_animate` / `confetti` usage in qaza + tracker screens.
- gen-l10n output path `package:sukoon/l10n/gen/app_localizations.dart`
  (l10n.yaml uses synthetic-package: false).
- Kotlin notifications use `R.mipmap.ic_launcher` as small icon — exists
  after the `flutter create` overlay; confirm.

## V-wave fix log (append entries here)

<!--
Format:
### V-1 · 2026-08-1X
- file.dart: what was broken → what changed (1 line each)
- test results: X passed / Y failed → all green
-->

### V-1 · 2026-08-13 — compile-to-green
`flutter analyze`: 18 issues (7 errors, 4 warnings, 7 infos) → **0**.
`flutter test`: 37 passing with 2 suites failing to load → **58 passing, 0 failing**.

Errors:
- lib/data/prayer_log_repository.dart: `ConflictAlgorithm` unresolved → added the
  missing `package:sqflite/sqflite.dart` import (blocked streak_test from loading).
- lib/qaza/qaza_estimator.dart: `library;` sat after the imports → moved the
  directive + its doc comment above them (blocked qaza_estimator_test from loading).
- lib/core/location.dart: **file was missing entirely** (imported by app_shell +
  settings_screen) → written against the real geolocator 13.0.4 API
  (`LocationSettings`, `LocationPermission`), coarse accuracy, 10 s limit,
  `getLastKnownPosition()` fallback, every failure path returns false.
- lib/l10n/app_en.arb + app_ur.arb: `masjidNeedAccess` used by home_screen but
  defined in neither file → added to both (parity test enforces this).

Warnings/infos:
- wizard.dart, primers.dart: dropped unused `constants.dart` imports.
- wizard.dart: removed unused `t` (textTheme).
- compass_service.dart: removed unused `ayn` — only My is needed for azimuth.
- planner.dart: `n == null ? null : n.clamp(...)` → `n?.clamp(...)`.
- prayer_log_repository.dart: two double-quoted SQL strings → single quotes.
- dashboard.dart: `mounted` re-check after the `_reload()` gap before the snackbar.
- settings_screen.dart: GPS button captures `ScaffoldMessenger` before the await;
  the language switch now delegates to `_sync()` (identical semantics, and it
  reads `AppLocalizations` *after* the locale flips, so the native side gets the
  new locale's strings).

Decisions taken during the fix (flagged for review):
6. **GPS is opt-in, not asked at bootstrap.** `LocationService.refresh({silent})`
   — app_shell passes `silent: true` so a location dialog never stacks on top of
   the first-run DND primer; the prompt happens only on Settings → "Use GPS".
7. **Nearest-city labelling, no reverse geocoding.** A coarse fix is labelled
   with the closest city in pk_cities.json (`nameEn`, matching city_detail.dart);
   prayer times still use the raw lat/lng. Keeps the no-network rule intact.

Still open (NOT fixed — outside compile-to-green):
- `Prefs.locationLabel` stores an English city name, so the location chip shows
  English text in Urdu UI. Pre-existing (city_detail.dart:25); belongs to V-5.
- CLAUDE.md's size-check command needs `--target-platform android-arm64`;
  `--analyze-size` refuses a multi-ABI appbundle.
- `masjidNeedAccess` Urdu was assembled from already-vetted phrases in
  app_ur.arb; worth an eyeball during the V-5 Urdu audit.
- Gradle prints `target value 8 is obsolete` (×3). Java 8 target in
  android/app/build.gradle — harmless today, will break on a future AGP.

**Size baseline (first measurement — no delta yet).** arm64-only release AAB,
`flutter build appbundle --release --analyze-size --target-platform android-arm64`:

| Slice | Size |
|---|---|
| **app-release.aab total** | **15.6 MB** |
| ├ debug symbols (NOT in the user download) | 6 MB |
| ├ base/lib (native, arm64) | 8 MB |
| ├ base/dex | 555 KB |
| ├ base/assets (pk_cities.json + brand) | 120 KB |
| └ package:sukoon (our Dart) | 230 KB |

Within the 12–18 MB budget. The Play download is well under the 25 MB cap: the
6 MB of debug symbols never ships, and Play serves one ABI per device. Compare
future waves against **15.6 MB** using the same single-ABI command.

Also verified by this build: **the Kotlin/native side compiles** (MainActivity,
NativeState, DndController, PrayerAlarmScheduler + all five receivers) — it had
never been through a Gradle build before. Runtime behaviour is still V-2's job.

---

### Review-fix A · 2026-08-24 — qaza ledger stops creeping upward

**Reported:** "as I missed some prayer it automatically increments the one qaza
namaz that I missed. but bug is that when I open app and then close and then
again open it increments 1 again of same that prayer." Also: an unmarked prayer
should become a miss on its own, and correcting it to prayed/jama'at should take
the debt back off.

**Root cause — three faults stacked, not one:**
1. `_autoMissedKeys` was a `Set` living on the tracker widget's state. It died
   with the widget, so every launch re-detected the same prayer as new.
2. Auto-miss never wrote a `prayer_log` row, so `dayLog[prayer]` stayed `null`
   forever — the detector could never see its own past work.
3. `qaza_state.initial_owed` was a mutated counter with no provenance: nothing
   recorded *which* prayer on *which* day it had already counted.

**Fix — remove the counter from the equation.** The ledger is now derived:
`owed = initial_owed (wizard estimate only) + COUNT(qaza_missed rows)`. Nothing
increments, so the number cannot depend on how many times the app was opened.
`PRIMARY KEY(date, prayer)` on `qaza_missed` makes that structural, not careful.

- lib/data/db.dart: schemaVersion 1 → **2**. New `qaza_missed(date, prayer,
  PK(date,prayer))` + `idx_qaza_missed_prayer`; `prayer_log` gains
  `auto INTEGER NOT NULL DEFAULT 0` (1 = swept, 0 = user tap — provenance only).
  `pending_missed` dropped. Hand-written `_v1ToV2` migration, below.
- lib/data/qaza_repository.dart: `reconcileDate` / `reconcileDates` compute the
  desired missed-set for a day, diff it against the rows that exist, and
  insert/delete inside one transaction. Returns `true` only when something
  actually changed. `QazaPrayerState` splits `estimate` / `trackerMissed` /
  `owed` / `repaid` / `remaining` (clamped at 0).
- lib/prayer/prayer_window.dart (pure): a prayer's deadline is its **window
  end**, not its own adhan — fajr→sunrise, zuhr→asr, asr→maghrib,
  maghrib→isha, isha→next fajr (1-hour fallback if next Fajr isn't after Isha).
  This alone killed a second bug: logging a 12:35 Zuhr at 4 PM used to read as
  a miss.
- lib/data/auto_miss_service.dart (new): the sweep. Cursor is
  `Prefs.trackingStart` (a fresh install never back-fills history) resuming at
  `Prefs.autoMissThrough + 1`, capped at `Defaults.autoMissMaxCatchupDays = 60`,
  and it `break`s at the first day that is still open. Overlapping calls share
  one `Future` (`_inFlight`) so launch + tab-build don't race.
- lib/data/prayer_log_repository.dart: `markMissedIfUnlogged` uses
  `INSERT OR IGNORE`, so the sweep can **never** overwrite a status the user set.
  Auto-missed prayers now persist a real row → they finally appear in the
  tracker UI, the heatmap and `stats.missedCount`.
- lib/features/shell/app_shell.dart: sweep runs at bootstrap step 3 and on
  `resumed`, wrapped in try/catch — a ledger problem must not take the app down.
- lib/features/tracker/tracker_screen.dart: `WidgetsBindingObserver` re-sweeps
  on resume (the tab lives in an `IndexedStack` and is never rebuilt); a tap
  cycles `null → prayed → jamaat → missed → null` while the window is open and
  `prayed → jamaat → missed →` (no null) once it has closed; future days are
  read-only.
- lib/features/qaza/{wizard,qaza_screen,dashboard}.dart: both entry points call
  `initLedger` (replaces the estimate, keeps repayments and tracker misses). The
  wizard's witr answer now writes `Prefs.setWitrEnabled`. The dashboard sums
  per-prayer `remaining` and clamps `pct` — repaying a tracker miss and *then*
  correcting it to prayed can leave `repaid > owed`, which used to render as a
  negative.

**v1 → v2 migration, and what it honestly cannot recover.** v1's *explicit*
misses left `prayer_log` rows, so they are recoverable: each is copied into
`qaza_missed` and 1 is taken back off `initial_owed` (floored at 0), landing the
derived total on exactly the number the user saw yesterday — Isha mirrors witr,
`pending_missed` rows copy across as-is since v1 never folded them in. v1's
*auto-detect* increments left no row at all and are indistinguishable from a
wizard estimate, so whatever inflation they caused stays in `initial_owed`. A
closed-test user corrects it once in the ledger editor and it can never drift
again. `test/db_migration_test.dart` pins all of this.

**Tests: 58 → 114, all passing.** `flutter analyze`: 0 issues.
- test/prayer_window_test.dart (new, pure): window ends, `lapsedUnlogged`,
  `dayFullyLapsed`, `windowOpen` — including "Zuhr does NOT end at its own
  adhan" and the degenerate next-Fajr fallback.
- test/qaza_ledger_test.dart (new): **200 reconciles of one missed prayer still
  count 1**; the full "6 launches → 1 debt → user taps prayed → 6 more launches
  → still 0" story; corrections both ways; witr mirroring; excuse round-trip;
  repay cap/undo; `remaining` never negative.
- test/db_migration_test.dart (new): v1→v2 with a realistic seeded install —
  visible total unchanged, repayments intact, exact `qaza_missed` row set,
  prayed rows never become debt, counter never unwinds below 0, and the upgraded
  DB is idempotent across 20 reconciles.
- test/support/test_db.dart (new, test-only): `sqflite_common_ffi` gives
  `flutter test` a real SQLite engine, so migrations run against the same SQL
  the phone runs. Dev dependency, never imported by `lib/` → 0 bytes shipped.
  (No `sqlite3.dll` needed: sqlite3 3.x supplies SQLite via Dart native build
  hooks, and `package:sqlite3/open.dart` no longer exists.)

**Behaviour changes a tester will notice (call these out at hand-off):**
- Prayers left unmarked past their window now turn "missed" by themselves.
  Marking one prayed/jama'at afterwards removes the qaza again.
- `Defaults.jamatOffset` for **Fajr is now 50 min (was 45)**; Asr snaps to 15,
  Zuhr/Isha snap to 30.
- Anyone upgrading from the closed-test build should sanity-check their qaza
  numbers once (see the migration note above) and edit if needed.

**Decision taken during the fix (flagged for review):**
8. **Qaza ledger is derived, never incremented.** The tracker's contribution is
   `COUNT(qaza_missed)`, computed on read. Anything that wants to change the
   count must add or remove a `(date, prayer)` row — never `UPDATE … + 1`.
   `initial_owed` belongs to the wizard/manual estimate alone.

**Size after Review-fix A.** Same arm64-only command as the baseline:

| Slice | V-1 | Review-fix A | Δ |
|---|---|---|---|
| **app-release.aab total** | **15.6 MB** | **19.0 MB** | **+3.4 MB** |
| ├ debug symbols (NOT in the user download) | 6 MB | 6 MB | — |
| ├ base/lib (native, arm64) | 8 MB | 8 MB | — |
| ├ base/dex | 555 KB | 555 KB | — |
| ├ base/assets | 120 KB | 676 KB | +556 KB |
| ├ base/res | *(not recorded at V-1)* | 3 MB | — |
| └ package:sukoon (our Dart) | 230 KB | 269 KB | **+39 KB** |

The +3.4 MB is **not** this wave's code: `android/app/src/main/res` holds 3.65 MB
of launcher-icon + splash densities (flutter_launcher_icons and
flutter_native_splash both ran after the V-1 build), and base/assets grew by the
bundled Nastaliq font. This wave's own cost is the +39 KB of Dart. Play download
is ~13 MB after debug symbols are stripped, one ABI per device — under the 25 MB
cap, though the 12–18 MB budget line is now touching its ceiling: **V-6 should
re-crush the res PNGs and drop the undeclared Medium/SemiBold .ttf files.**

---

### Review-fix B · 2026-08-24 — the phone always gets its ringer back

**Reported:** "when mobile got into silent in namaz time it didn't get back to
normal after the silent time passed."

**Root cause — six separate ways the ringer could be left off**, not one bug:

1. `DndController.enableSilenceUntil` armed **no restore of its own**. The only
   restores in the app were the payload-derived `2000+i` alarms. So any silence
   that did not originate from a payload instant — Masjid Mode, a "+15m"
   re-silence, a direct Dart `enableSilence` call — had nothing scheduled to
   undo it, and the phone stayed quiet until some later prayer's window happened
   to close.
2. `DelayJamatReceiver`'s re-silence armed **no restore at all** — it went
   straight to AlarmManager with its own PendingIntent. This is the guaranteed
   stuck path and the most likely thing the tester actually hit.
3. `cancelAllAndRestore` (master switch off) never cancelled that `5000+delay`
   alarm, because the request code depended on the delay. A pending re-silence
   could therefore silence the phone *after* the user turned the whole feature
   off — with nothing to end it.
4. No `MY_PACKAGE_REPLACED` receiver: installing a new build drops every alarm
   this app owns, so each closed-test update silently stopped the silencing and
   could strand a running session until the user next opened the app.
5. No watchdog on app open. `buildStatus()` reports
   `active = sessionActive && end > now`, so a session whose restore was lost
   rendered as "nothing running" while DND stayed on — the app showed a clean
   status card next to a silent phone and never healed itself.
6. `DelayJamatReceiver` wrote `flutter_jamatOffset_<prayer>` into Flutter's own
   SharedPreferences. Dart caches those in memory, so the write was invisible
   until the next cold start and lost to the next Dart write — and the receiver
   read the *raw* pref, which is absent for a prayer the user never set, so
   "+15" computed `0 + 15` and replaced Fajr's real 50-minute jamat delay with
   15, pulling every following Fajr silence 35 minutes early.

**Fix — the alarm that un-silences is created by the call that silences.**
`enableSilenceUntil` now arms it itself, on a dedicated request code
(`RC_SESSION_END = 3001`) deliberately outside the `2000` block that
`cancelScheduledAlarms` sweeps, so a reschedule mid-session cannot cancel the
way back to normal. Same shape as Review-fix A: make it structural rather than
something every call site has to remember.

- android/…/DndController.kt: `enableSilenceUntil` arms the session restore;
  `restoreRinger` cancels it unconditionally (a stale end-alarm must never
  outlive its session); new `restoreIfLapsed(ctx)` watchdog ends a session whose
  end has passed and touches nothing otherwise — a user who enabled DND
  themselves is left alone. `showSilenceNotification` takes `silenceMs` and
  offers "+15m"/"+30m" only when the window length is actually known.
- android/…/PrayerAlarmScheduler.kt: `armSessionRestore` / `cancelSessionRestore`;
  `armDelayedSilence` owns the re-silence on fixed codes (`5015`/`5030`) that
  `cancelDelayedSilence` can genuinely reach; `scheduleAll` wraps
  `armFromPayload` in `try/finally { reconcileSession }`, so app open, reboot,
  clock change and app update all finish or re-arm an interrupted session **even
  when there is no payload or the master switch is off**. Start intents now
  carry `silenceMs` (`end - start`), so a delayed re-silence lasts as long as the
  window it replaced instead of a hardcoded 30 minutes.
- android/…/Receivers.kt: `DelayJamatReceiver` rewritten — restores, queues the
  delay in native state, delegates to `armDelayedSilence` (which silences via
  `enableSilenceUntil`, so the restore exists). `PrayerAlarmReceiver` calls
  `restoreIfLapsed` when it fires too late to silence, instead of returning
  silently. `BootReceiver` accepts `ACTION_MY_PACKAGE_REPLACED`.
  `RestoreRingerReceiver` gained the collision guard below.
- android/…/NativeState.kt: `pendingOffsets` / `appendPendingOffset` /
  `clearPendingOffsets` — a bounded (40-entry) queue in `sukoon_state`, the
  receiver-safe replacement for writing Flutter's prefs.
- android/…/MainActivity.kt: `onResume` → `restoreIfLapsed`; new
  `drainPendingOffsets` method on `sukoon/alarms` (returns raw JSON, then
  clears — the read-then-clear race can lose at most one tap and is preferred
  over holding the queue open).
- AndroidManifest.xml: second `<intent-filter>` on `.BootReceiver` for
  `MY_PACKAGE_REPLACED`.
- lib/prayer/jamat_offset.dart (new, pure) + lib/native/alarms_channel.dart
  (`drainPendingOffsets`) + lib/native/schedule_sync.dart (`_learnJamatDelays`,
  called before the offsets are read so the pushed schedule already reflects the
  taps): the delay is added to the **effective** offset that
  `Prefs.jamatOffset` resolves, and clamped to the settings slider's 90-minute
  ceiling so a learned value is always one the user can see and undo.

**One more collision, found while wiring the above and fixed here.** A "+15m"
re-silence begins at exactly the instant the dismissed window was due to end, so
the window's own `2000+i` restore and the new silence fire together — and
broadcast order is not guaranteed. The restore could land second and un-silence
the phone the moment it went quiet, making "+15m" look like it did nothing.
Window restores now carry `EXTRA_FOR_END` and skip when the running session ends
more than `RESTORE_SLACK_MS` (60 s) later than the end they were armed for. This
can only ever defer to a *later* session, and every session has its own
`RC_SESSION_END` alarm — so the guard cannot leave a phone silent. The End-now
tap and the session-end alarm carry no extra and always act.

**Tests: 114 → 121.** `flutter analyze`: 0 issues. Kotlin compiles (verified by
the release AAB build).
- test/jamat_offset_test.dart (new, pure): "+15m" on Fajr lands on 65, not 15 —
  the exact regression from fault 6; accumulation across taps; clamped to the
  slider ceiling; a nonsensical delay is a no-op; an out-of-range stored value is
  pulled back into range.

The Kotlin changes are alarm/DND behaviour with no seam a unit test can reach
(that is the point of the design — no Flutter engine in the receivers), so they
are covered by the phone script below rather than by tests. Nothing was weakened
to get green: `test/schedule_payload_test.dart` still asserts `version == 1`
because `silenceMs` is derived natively as `end - start` and the payload shape
did not change.

**Behaviour changes a tester will notice:**
- Opening the app un-silences a phone whose silence window has passed, instead
  of showing "no session" beside a silent phone.
- "+15m"/"+30m" now silences again for the same length as the window it
  replaced (was always 30 minutes), and the learned jamat delay is added to the
  real current value rather than overwriting it.
- The buttons no longer appear on the delayed card itself — one push per window,
  so a window cannot be walked round the clock.
- Installing a new build no longer stops the silencing until the app is opened.

**Size after Review-fix B.** Same arm64-only command:

| Slice | Review-fix A | Review-fix B | Δ |
|---|---|---|---|
| **app-release.aab total** | **19.0 MB** | **19.0 MB** | **—** |
| ├ base/lib (native, arm64) | 8 MB | 8 MB | — |
| ├ base/dex | 555 KB | 556 KB | +1 KB |
| ├ base/assets | 676 KB | 676 KB | — |
| ├ base/res | 3 MB | 3 MB | — |
| └ package:sukoon (our Dart) | 269 KB | 271 KB | **+2 KB** |

Flat: +1 KB of Kotlin, +2 KB of Dart. The res/font situation from Review-fix A
is unchanged and still V-6's job.

### Review-fix C · 2026-08-24 — notifications that actually reach the phone, and a schedule that stays right for a month

**Reported (two asks, one system):** "implement in phone notification so that
user don't miss to enter the namaz he prayed or not for every prayer, and in
night to enter the namaz … I need proper notifications that show in mobile
notifications." And: "namaz time changes with time but I have fixed time for
silent, so research how to make this smart so for every city in Pakistan it gets
silent accurately."

**Why these are one wave.** Both are the same defect seen from two angles: the
native side only ever knew about **7 days** of prayer times, and only ever armed
alarms for windows inside that payload. So (a) there was nowhere for a per-prayer
tracker nudge to live, and (b) a phone left untouched for a week silently stopped
silencing — and even inside the week, the times came from one snapshot, so a city
whose Fajr drifts a minute a day was silenced progressively earlier.

**Root causes**

1. **No log nudges existed at all.** The only notifications were the silence
   status card, the pre-azan card and the nightly *qaza* reminder. Nothing ever
   asked "did you pray Asr?", so a user who forgot to open the app got a miss
   auto-recorded (correctly, per Review-fix A) with no chance to correct it until
   they happened to look.
2. **A 7-day payload with no way to extend itself.** `ScheduleSync.push` built
   7 days; the native side armed every instant it found. Nothing re-derived the
   window in the background, so the last alarm in the payload was the last alarm,
   full stop. Prayer times move ~1 min/day, so by day 7 the stored times were
   already several minutes off the true local time for that city.
3. **`armFromPayload` returned early when `masterEnabled` was false.** Auto-silent
   is one feature of several — this quietly killed the nightly qaza reminder for
   every user who turned silencing off. Pre-existing, found while splitting the
   function.
4. **The nightly qaza reminder used `setInexactRepeating`.** Repeating alarms are
   not `allowWhileIdle`, so in Doze a 21:00 reminder can surface at 02:00. A
   reminder that arrives while you are asleep is not a reminder.
5. **Master-off left a stale payload.** Dart does `setMasterEnabled(false)` →
   `cancelAll()` → `push()`. If the process died between the last two, the stored
   payload still said `masterEnabled: true`, and any later re-arm — reboot, app
   update, the new nightly roll — would silence the phone *after* the user had
   switched the feature off.

**Fix — a 30-day store, a 48-hour arm window, and a nightly alarm that walks the
one forward into the other.**

The design constraint is that Dart never schedules anything (CLAUDE.md) and
receivers have no Flutter engine, so the native side cannot compute prayer times.
The resolution is to make the *store* long and the *armed set* short:

- `ScheduleSync.push` now builds `Defaults.scheduleHorizonDays` (30) days and
  writes them to native prefs — ~150 silence instants + ~150 nudges ≈ 45 KB.
- `PrayerAlarmScheduler.armFromPayload` arms only what falls inside
  `armHorizonHours` (48) — about 10 of each, well under `MAX_INSTANTS`.
- A new `RC_ROLL` alarm at **00:05** (`ScheduleRollReceiver`) calls `scheduleAll`,
  which re-arms the next 48 h from the store **and re-arms itself**. The horizon
  is 2× the roll period on purpose: one missed roll (a hard Doze night, a force
  stop) is survivable, because tomorrow's roll still finds live alarms ahead of
  it. Three other paths also re-arm everything — every app open, boot /
  `MY_PACKAGE_REPLACED`, and any clock/timezone change.

That is what makes it "smart per city": the times come from `adhan` for the
user's actual coordinates, refreshed whenever the app is opened, and the native
side is a dumb 48-hour executor that can never invent a time of its own.

**Notifications**

- **Per-prayer nudge**, `Defaults.logReminderDelayMinutes` (10) after the silence
  window closes — i.e. after jamat, not at azan. Own channel (`CHANNEL_LOG`) so a
  user who finds them chatty can mute exactly these from system settings without
  losing the silence card or the nightly reminder. Two actions, **Prayed** and
  **Jama'at**. There is deliberately **no "Missed" button**: auto-miss already
  covers the negative case, so a button whose only job is to say "no, I didn't
  pray" would put a shaming choice on the lock screen for nothing
  (docs/skills/fiqh_copy_rules.md — gentle, never shaming).
- **Nightly tracker card** at a user-set time (21:45 default), separate from the
  existing qaza reminder: one is "log today", the other is "chip away at the
  backlog".
- Tapping an action writes nothing to sqflite — the receiver has no engine. It
  appends to a bounded 60-entry queue in native prefs and replaces the card
  in place with "Saved ✓" (`setOnlyAlertOnce`, so the confirmation is silent).
  Dart drains the queue on next open.

**Ordering matters more than the queue does.** A tap must reach the tracker
*before* the auto-miss sweep decides what lapsed unlogged — otherwise the prayer
lands as a miss, adds a qaza, and the tap only undoes it on the pass after that.
So the drain lives at the top of `AutoMissService._run()` rather than in a
screen: every caller (launch, resume, tracker tab) inherits the guarantee, and
`_inFlight` coalescing means concurrent callers share one drain. Same structural
approach as Review-fix A — not something each call site has to remember.

**Files**

- lib/prayer/schedule_payload.dart: payload **v1 → v2**. New `ScheduleDay`
  (date + times) so a nudge can carry the *tracker* date rather than deriving it
  from its fire time — an Isha nudge that slides past midnight must still write
  yesterday's row. New `LogReminder`, `buildLogReminders` (deliberately **not**
  gated on `isEnabled`/`masterEnabled`), `armHorizonHours`, `logs`, `logReminder`
  and `nightLog` blocks. The four shared nudge strings are hoisted into
  `strings` instead of repeated per entry — asserted by a test, because 30 days
  of duplicated labels is what would blow the payload up.
- lib/native/schedule_sync.dart: 30-day horizon; builds the nudges; passes the
  new strings.
- lib/data/pending_log.dart + pending_log_service.dart (new): parse and apply the
  queue. `parsePendingLogs` validates the date shape, restricts the prayer to
  `PrayerKeys.five` and accepts only `prayed`/`jamaat` — `missed` is explicitly
  rejected, since the card cannot produce it. `drain()` returns the touched dates
  so `AutoMissService` re-derives the ledger for exactly those days (it returns
  dates rather than importing `AutoMissService`, which would be a cycle).
- lib/data/auto_miss_service.dart: drain-then-reconcile at the top of `_run()`;
  returns `changed || drained` so a caller that only applied taps still learns to
  reload.
- lib/features/settings/settings_screen.dart: two switches + the night-log time
  picker, in the existing reminders card, ordered chronologically (before prayer →
  after prayer → nightly → qaza). No new widgets, no theme literals.
- lib/features/home/home_screen.dart: master-off now re-pushes the payload after
  `cancelAll()`, so the nudges that survive master-off stay armed.
- android/…/PrayerAlarmScheduler.kt: `armFromPayload` split into
  `armSilenceWindows` (the only master-gated one) + `armLogReminders` +
  `armNightLog` + `armQazaReminder`; new `armDailyRoll`, `inexact`
  (`setAndAllowWhileIdle` — Doze-proof but not exact, right for nudges, and no
  exact-alarm quota), `nextDailyAt`, `horizonEnd`, `JSONObject?.str`,
  `setPayloadMasterEnabled`. `cancelAllAndRestore` now writes
  `masterEnabled: false` into the stored payload so no later re-arm can
  resurrect it (fault 5).
- android/…/DndController.kt: `CHANNEL_LOG`, `showLogNotification`,
  `showNightLogNotification`, `confirmLog`.
- android/…/Receivers.kt: `LogReminderReceiver`, `QuickLogReceiver`,
  `ScheduleRollReceiver`. android/…/NativeState.kt: the pending-logs queue.
  android/…/MainActivity.kt: `drainPendingLogs`. AndroidManifest: three
  `exported="false"` receivers.
- l10n: 8 new keys in **both** app_en.arb and app_ur.arb
  (`notifLogTitle`, `notifLogBody`, `notifLogSaved`, `notifNightLogTitle`,
  `notifNightLogBody`, `settingsLogReminder`, `settingsLogReminderHint`,
  `settingsNightLog`), Urdu flagged `TODO-URDU-REVIEW` in the EN `@description`
  where the phrasing needs a native check.

**Tests: 121 → 140.** `flutter analyze`: 0 issues. Kotlin compiles (verified by
the release AAB build).
- test/schedule_payload_test.dart: updated for v2, **not weakened** — all four
  original `buildInstants` assertions kept verbatim, plus a new
  `buildLogReminders` group (fire time = start + silence + delay; the date comes
  from the schedule not the fire time; past nudges dropped and sorted; all five
  prayers present regardless of the silence toggles; a longer window pushes the
  nudge later) and five `buildSchedulePayload` tests (`version == 2`,
  `armHorizonHours`, the shared-strings hoist, the `nightLog` block, nudges
  surviving `masterEnabled: false`, and the two switches being independent).
- test/pending_log_test.dart (new, pure): 9 tests — malformed JSON never throws,
  a bad date does not lose its good neighbours, `witr` and unknown keys rejected,
  `missed` rejected, non-object entries skipped, last tap wins per (date, prayer),
  same prayer on different days kept apart.

The alarm/DND/notification behaviour itself has no seam a unit test can reach —
that is the design (no Flutter engine in the receivers) — so it is covered by the
phone script rather than by tests.

**Deliberate deviations, recorded because they are not obvious from the code:**
1. Payload version bumped to 2. The native side treats a v1 payload as "no
   nudge blocks present" and simply arms nothing extra, so an old stored payload
   degrades to Review-fix B behaviour instead of crashing.
2. 30-day store + 48-hour arm window + a nightly roll, rather than one long
   armed set. AlarmManager slots are a shared system resource and exact-alarm
   quota is real; 150 armed alarms would be antisocial and would still go stale.
3. `armFromPayload` is no longer master-gated as a whole. This changes behaviour
   for existing users: turning auto-silent off used to stop the nightly qaza
   reminder too. That was a bug, but it is a visible change.
4. Nightly reminders moved from `setInexactRepeating` to a one-shot
   `setAndAllowWhileIdle` re-armed by three independent paths. Slightly more
   moving parts in exchange for a reminder that cannot drift into the night.

**Size after Review-fix C.** Same arm64-only command:

| Slice | Review-fix B | Review-fix C | Δ |
|---|---|---|---|
| **app-release.aab total** | **18.96 MB** | **18.97 MB** | **+0.01 MB** |
| ├ base/lib (native, arm64) | 8 MB | 8 MB | — |
| ├ base/dex | 556 KB | 557 KB | +1 KB |
| ├ base/assets | 676 KB | 676 KB | — |
| ├ base/res | 3 MB | 3 MB | — |
| └ package:sukoon (our Dart) | 271 KB | 283 KB | **+12 KB** |

+1 KB of Kotlin, +12 KB of Dart, no new packages and no new assets — the extra
Dart is the payload builders, the pending-log parser and 16 l10n strings. Still
~6 MB under the 25 MB cap.

### Review-fix D · 2026-08-24 — the compass stops crawling

**Reported:** "the movement of compass sucks and not professional — as I rotate
the phone the compass didn't follow and moves like a snail. I have seen too many
professional apps in which qibla tracker works so fine."

**Root cause — two independent defects, and the second is the snail.**

1. **The sensors were sampled at 5 Hz.** `accelerometerEventStream()`,
   `magnetometerEventStream()` and `gyroscopeEventStream()` were all called with
   no `samplingPeriod`, so `sensors_plus` used its default
   `SensorInterval.normalInterval` — **200 ms**. Five updates a second on a
   60–120 Hz display can only ever look like a slideshow.
2. **The animation ran at literally a quarter of real time.** The spring
   integrator lived *inside the sensor stream callback* (qibla_screen.dart:64–98)
   and clamped its own timestep: `dt = dt.clamp(0.008, 0.05)`. Events arrived
   every 200 ms, so each step advanced the simulation by **50 ms while 200 ms of
   wall clock passed**. This is the bug. It is not a tuning problem — a physics
   step clocked by data arrival is wrong at any stiffness, and every attempt to
   fix it by raising `k` would have made it jitter without making it faster.
3. **Four filters in series.** `_vecAlpha = 0.42` on the raw vectors, then a
   `_alpha = 0.34` circular EMA on the azimuth, then a `_magCorrection = 0.11`
   complementary blend, then the spring. At 5 Hz the 0.11 blend alone has a time
   constant near 1.8 s.
4. **The gyro was deliberately scaled to `0.80`**, so a fast turn undershot by
   20% and then had to be dragged the rest of the way by the slowest filter in
   the chain — i.e. the faster you turned, the worse it lagged, which is exactly
   what was reported.
5. **No magnetic declination.** `getOrientation`-style maths yields a heading
   from *magnetic* north, but `qiblaBearing` is a great-circle bearing from
   *true* north. In Pakistan that is a systematic ~2° error against a ±3°
   alignment window.
6. **`setState` on the whole screen per event** — rebuilding the `ListView`, the
   readout, a 40-sample circular-mean noise check and the dial together. Harmless
   at 5 Hz, fatal at 50, so the rate could not simply be raised.
7. **Three sensor streams that never stopped.** `IndexedStack` in the shell keeps
   every tab alive, so the accelerometer, magnetometer and gyroscope ran from
   launch until the process died — on the home tab, the tracker, everywhere.
8. **Calibration inferred from heading scatter.** `isNoisy()` could not tell an
   uncalibrated magnetometer from a user who was walking, and ignored the signal
   the platform actually provides.

**Fix — let the platform do the fusion, and drive motion from frames.**

`TYPE_ROTATION_VECTOR` is fused by Android itself (usually in the sensor hub):
drift-free, already tilt-compensated, available at 50 Hz, and unreachable from
Dart. Moving there deletes the entire hand-rolled filter chain rather than
retuning it, and lets `sensors_plus` go.

- android/…/SukoonCompass.kt (new): `EventChannel.StreamHandler` on
  `sukoon/compass` — the name `lib/constants.dart` has always used. Registers at
  `SENSOR_DELAY_GAME` (20 ms), prefers `TYPE_ROTATION_VECTOR`, falls back to
  `TYPE_GEOMAGNETIC_ROTATION_VECTOR` (gyro-less, cheaper, present on most budget
  phones) and then to raw accel+mag. `getRotationMatrixFromVector` →
  `remapCoordinateSystem` for the current display rotation (without which the
  dial reads 90° out in landscape) → `getOrientation`, then
  `GeomagneticField.declination` for true north. Emits `{heading, accuracy}`,
  skipping sub-0.05° changes so a phone on a table costs nothing. Guards the
  OEM bug where `event.values` has 5 elements and
  `getRotationMatrixFromVector` throws.
- lib/qibla/heading_smoother.dart (new, pure): `1 - e^(-dt/tau)` smoothing with
  tau adapting from 0.13 s at rest to 0.035 s during a turn (square-root
  response, so a modest 10° turn is already snappy). Frame-rate independent by
  construction, which is the property the old integrator lacked. Keeps the value
  **unwrapped** — it may read 725° — because `Transform.rotate` takes an absolute
  angle and a 359°→1° step would otherwise spin the rose the long way round.
- lib/qibla/compass_service.dart: 183 lines of fusion replaced by a ~70-line
  typed channel wrapper. `CompassReading.needsCalibration` reads the platform's
  own accuracy; `isNoisy` deleted.
- lib/features/qibla/qibla_screen.dart: a `Ticker` drives `advance()` once per
  frame with the real elapsed time; readings only move the target. The dial sits
  behind a `RepaintBoundary` + `ValueNotifier` and the readout behind a second
  notifier that updates only when the whole degree **or** the aligned state
  changes — so its lime text can never disagree with the dial's lime border,
  and text layout does not churn 50×/s. Sensors stop when the tab is offscreen
  (`TickerMode.of`) or the app is backgrounded (`didChangeAppLifecycleState`),
  and the smoother resets on restart so returning to the tab snaps rather than
  animating a turn the user never made. The ticker stops itself once settled.
  **No visual constant changed** — same 320 px dial, same tokens, same painter.
- lib/features/shell/app_shell.dart: the qibla child is wrapped in
  `TickerMode(enabled: _index == 3, …)`, which is how the screen learns it is
  offscreen. Fixes fault 7.
- pubspec.yaml: `sensors_plus` removed (with a note saying why, so nobody adds it
  back).

**A crash the tests caught.** `_onReading` first called `ticker.start()`
unconditionally. `Ticker.start()` asserts when already active, and readings
arrive at 50 Hz while the dial is still catching up — so this would have thrown
on the first turn in a debug build. Now guarded by `isActive`, and `_lastFrame`
is cleared on start because `Ticker.elapsed` restarts near zero (a stale stamp
would make the first `dt` negative and silently cost a frame).

**Tests: 140 → 154.** `flutter analyze`: 0 issues. Kotlin compiles (verified by
the release AAB build).
- test/heading_smoother_test.dart (new, pure, 14 tests). The load-bearing one is
  *"is frame-rate independent — the whole point"*: equal wall-clock time must
  produce an equal angle at 30, 60 and 120 fps, which the old integrator failed
  by 4×. Plus: first reading adopted not animated; a zero/negative/NaN timestep
  cannot move the dial; convergence; ≥90% of a 45° flick covered within 250 ms;
  never overshoots; the short way across the 359/0 seam in both directions with
  correct unwrapping past 360 and below 0; a big turn tracked faster than a small
  correction; settles so the ticker can stop, in under ~2 s; a 3 s stalled frame
  snaps without extrapolating past the target; `reset()` makes the next reading
  adopt; and the `e^(-a)·e^(-a) = e^(-2a)` identity the frame-rate independence
  rests on.

The sensor plumbing itself has no seam a unit test can reach, so it is covered by
the phone script rather than by tests. Nothing was weakened: `qibla_math.dart`
and its suite are untouched.

**Known limitation, deliberately not addressed.** The dial assumes the phone is
held roughly flat, as the v0 draft also did and as the rose-dial metaphor
implies; azimuth from `getOrientation` degrades when the device is held upright
because the Z axis goes horizontal. Adding posture switching is a UX change, and
this wave was scoped to responsiveness.

**Size after Review-fix D.** Same arm64-only command:

| Slice | Review-fix C | Review-fix D | Δ |
|---|---|---|---|
| **app-release.aab total** | **18.97 MB** | **18.96 MB** | **−0.01 MB** |
| ├ base/lib (native, arm64) | 8 MB | 8 MB | — |
| ├ base/dex | 557 KB | 557 KB | — |
| ├ base/assets | 676 KB | 673 KB | −3 KB |
| ├ base/res | 3 MB | 3 MB | — |
| └ package:sukoon (our Dart) | 283 KB | 282 KB | −1 KB |

A wave that made the app **smaller**: dropping `sensors_plus` (and its two
plugin packages) more than paid for the new Kotlin file, and
compass_service.dart lost more Dart than heading_smoother.dart added.

### Review-fix E · 2026-08-24 — whole-app sweep: two silent tracker-corruption bugs, a leak, and the per-second rebuild

**Reported:** "you have to go thoroughly on whole app to fix the bugs. and don't
mess up with UI. UI is good. just fix bugs. and add things that are necessary…
if you think other things are not up to the mark you can also fix them just
don't mess up please. at the end run flutter analyze and test they should show
all green."

A read-everything pass over `lib/` and the Kotlin sources. **Zero visual changes
were made** — no widget added or removed, no size, spacing, colour or token
touched. Everything below is either state coherence, lifecycle, or waste.

**Root causes.**

1. **The tracker wrote taps into yesterday's row.** `_selected` and
   `_visibleMonth` were initialised from `DateTime.now()` in their *field
   declarations* and never revisited. The tracker lives in the shell's
   `IndexedStack`, so its `State` is built once and lives as long as the process:
   leave the app open overnight — or just locked, which is the normal case — and
   the next tap on "Fajr" recorded Fajr **for the previous day**, silently
   corrupting the ledger this whole engagement is about. Nothing in the UI
   suggested anything was wrong; the heatmap simply kept a stale "today".
2. **The month chevrons desynchronised the selection from the loaded month.**
   `_shiftMonth` mutated `_visibleMonth` and reloaded `_monthLogs`, but left
   `_selected` pointing at a day in the month it had just left. The check-off
   card reads its statuses out of `_monthLogs[dateKey(_selected)]` — which now
   returned `null` for every prayer. So all five rendered as *unlogged*, and a
   tap computed `PrayerStatus.nextInCycle(null, …)`, **overwriting a real
   `prayed`/`jamaat`/`missed` with the first state of the cycle**. Two chevron
   taps and a stray tap was enough to lose a logged day.
3. **The home screen recomputed the solar tables once a second.**
   `Timer.periodic(1s, …)` called `setState` on the whole screen, rebuilding a
   `ListView` with nine `Switch`es, the animated hero and the permission banner —
   and, because `build` calls `PrayerService.next` and `range`, running roughly
   three full `PrayerTimes` computations **per second**, forever, including while
   backgrounded (the timer was never paused).
4. **`SukoonCompass` could outlive its Activity.** `MainActivity` constructed it
   inline as the argument to `setStreamHandler` and kept no reference, so on an
   Activity destroy that happened while the qibla tab was still streaming, the
   registered `SensorEventListener` had no path to `unregisterListener` — a
   sensor callback holding a dead Activity.
5. **A hardcoded user-facing string.** `formatCountdown` built `'1h 12m'` /
   `'12m 05s'` in Dart. CLAUDE.md is explicit that hardcoded UI strings are a
   bug, and these were the largest text on the home screen — untranslated in
   Urdu.
6. **The `minutesPerQaza` slider still had the pattern the jamat slider was
   fixed for.** `onChanged` did `await Prefs.set…()` before `setState`, i.e. a
   platform-channel round-trip inserted into every drag frame (fixed for the
   jamat sliders in `67c8940`/`2285b91`, missed here).
7. **Dead code in `DndController`.** `showNightLogNotification` was unreferenced
   after Review-fix C routed night nudges through `ReminderReceiver`.

**Fix.**

- lib/prayer/prayer_service.dart: `forDay` memoised behind an insertion-ordered
  `LinkedHashMap` with FIFO eviction at 96 entries (~two months at one place).
  Prayer times are a pure function of (date, place, method, madhab), so this is
  a straight deletion of repeated work — and every caller asks for the same days
  over and over: home (per second), tracker (a month per chevron),
  `schedule_sync` (30 days per resume), `auto_miss_service` (up to 61 on
  catch-up), settings, city detail. **The day's `timeZoneOffset` is part of the
  key on purpose:** adhan returns wall-clock `DateTime`s, so the same date under
  a different timezone or across a DST change is a genuinely different answer,
  and a cached one would be silently an hour out. FIFO rather than LRU because
  callers walk days in sequence, so the oldest entry really is the least useful
  and no re-insert-on-hit is needed.
- lib/features/home/home_screen.dart: the countdown now reads a
  `ValueNotifier<DateTime>` through a `ValueListenableBuilder`, so the
  once-a-second repaint is the one `Text` that actually changes. A full
  `setState` fires only when the tracked `_nextAt` passes — the one moment the
  next prayer, its time and the auto-silence line all change together. The
  ticker is cancelled on pause and restarted on resume: nothing is on screen to
  count down to while backgrounded.
- lib/features/tracker/day_selection.dart (new, pure): the two date rules, out
  of the widget so they are directly testable — `dayInMonth` (keep the day
  number, clamp to the new month's length, never return a future day, so
  walking away and back comes home to today) and `rollToToday` (move a selection
  that was sitting on the old "today"; leave a deliberately chosen older day
  exactly where the user put it).
- lib/features/tracker/tracker_screen.dart: a `_todayAnchor` field records the
  day the screen last anchored to; `_rollDayIfNeeded()` runs on resume and
  delegates to `rollToToday`. `_shiftMonth(delta)` replaces the two duplicated
  chevron bodies and moves `_selected` with the month via `dayInMonth`. The roll
  is deliberately scoped to **resume only** — not `build`, not `_reload` —
  because rolling mid-tap would write the new day's row against a prayer-time
  label computed for the old one, and in real use a screen-lock always produces
  a resume.
- lib/core/dates.dart: `firstOfMonth` and `daysInMonth` added (the latter via
  `DateTime(y, m + 1, 0).day`, which handles leap Februarys with no table);
  heatmap.dart's duplicate local copy of that arithmetic now calls the shared
  helper.
- lib/core/l10n_ext.dart + both ARBs: `formatCountdown` goes through
  AppLocalizations. Five new keys in EN and UR — `countdownHoursMinutes`,
  `countdownMinutesSeconds`, `countdownNow`, `minutesShort`, `minutesShortPlus`.
  The countdown placeholders are typed `String` so intl does not run a
  `NumberFormat` over them and eat the zero padding. Digits stay Latin in Urdu,
  matching `formatTime`. The `+Nm` slider column is a fixed 44 px, so the Urdu
  abbreviation is the single character `م` — **nothing reflows**. Three keys
  carry `TODO-URDU-REVIEW` in their `@description` (the plural گھنٹے vs گھنٹہ,
  the one-letter abbreviation, and RTL sign placement) for Muhammad to settle.
- lib/features/settings/settings_screen.dart: `minutesPerQaza` gets the
  smooth-drag pattern (the pref cache updates synchronously, so awaiting the
  disk write before repainting only added a round-trip per frame); both slider
  labels localised; stray trailing whitespace removed.
- android/…/MainActivity.kt + SukoonCompass.kt: the handler is held in a field,
  and `onDestroy` calls a new `dispose()` (which just re-enters `onCancel` —
  unregistering twice is harmless).
- android/…/DndController.kt: dead `showNightLogNotification` deleted.
  `NOTIF_ID_NIGHT_LOG` is still live via PrayerAlarmScheduler and was left
  alone.

**Tests: 154 → 191.** `flutter analyze`: 0 issues. Kotlin compiles (verified by
the release AAB build — `flutter analyze` never sees Kotlin).
- test/day_selection_test.dart (new, 16 tests): the leap/December-wrap edges of
  the new date helpers; `dayInMonth` clamping Jan 31 → Feb 28/29, never landing
  in the future, keeping an earlier day, and a loop asserting the result is
  *always* inside the month it was asked for; `rollToToday` doing nothing on the
  same day, moving both selection and heatmap across month and year boundaries,
  leaving a deliberately chosen older day alone, and never mistaking a time
  component for a new day.
- test/prayer_service_cache_test.dart (new, 11 tests): identity on a repeat ask;
  a memoised day matching a freshly computed one; the time of day not affecting
  the key (the home screen's per-second `DateTime.now()` must land on one
  entry); every input that changes the answer changing the key — with two tests
  proving the inputs genuinely matter (madhab moves Asr and only Asr; a
  different city moves Fajr), so the key is not over-specified for nothing;
  bounded growth under 200 sequential days with the newest kept and the oldest
  evicted-then-recomputed-identically; a 30-day `range` being all hits the
  second time; `range` crossing a month end; and `next` crossing midnight to
  tomorrow's Fajr.
- test/l10n_ext_test.dart (new, 10 tests): both countdown forms, the surviving
  zero padding, minute/second rollover at 59→60, and `Duration.zero`, sub-second
  and negative durations all reading as "now" — the hero ticks once a second and
  can land a hair past the adhan before the rebuild, so a negative countdown
  must never render. Plus Urdu translated with Latin digits, and the Urdu
  `minutesShort`/`minutesShortPlus` asserted short enough for the 44 px column.

One of these caught my own error rather than the app's: the first draft expected
`dayInMonth` to clamp Feb 2028 to the 29th, forgetting 2028 is in the *future*
and the never-a-future-day rule fires first. The rule was right; the expectation
was wrong. Nothing was weakened or skipped — all 191 pass.

**Deliberately not changed.** `PrayerAlarmScheduler.cancelScheduledAlarms`
rebuilds ~200 `PendingIntent`s per `scheduleAll` — correct, just chatty, and
touching it risks the alarm identity that Review-fix B depends on.
`settingsReminderTime` is reused as the label for both the night-log and
qaza-reminder time rows; harmless, and changing it is a copy decision for V-5.
CLAUDE.md still describes the palette as "Ember Night" (#FF8A4C / lime #D3F158)
while the live theme is "Sukoon Gold" (`accent` #EDB24E, `goldDeep` #C78225) —
worth reconciling in the doc, but the rule that matters (colours come from
theme.dart tokens, never literals in feature code) holds, and repainting the app
would be exactly the "mess up with UI" that was ruled out.

**Size after Review-fix E.** Same arm64-only command:

| Slice | Review-fix D | Review-fix E | Δ |
|---|---|---|---|
| **app-release.aab total** | **18.96 MB** | **18.96 MB** | **—** |
| ├ base/lib (native, arm64) | 8 MB | 8 MB | — |
| ├ base/dex | 557 KB | 557 KB | — |
| ├ base/assets | 673 KB | 673 KB | — |
| ├ base/res | 3 MB | 3 MB | — |
| └ package:sukoon (our Dart) | 282 KB | 288 KB | +6 KB |

Flat at 19,878,651 bytes. The +6 KB of our Dart is the five new ARB messages ×
two locales plus `day_selection.dart`; it does not move the total at MB
resolution. **7.6 MB under the 25 MB cap.**

### Review-fix F · 2026-12-16 — auto-silent + prayer notifications that survive real phones

**Why silence worked only sometimes.** Three independent failure modes stacked:

1. **No exact-alarm access.** Android 12+ (especially 14+) denies
   `SCHEDULE_EXACT_ALARM` by default, and it can be revoked after an update.
   `exactOrBest()` silently fell back to `setAndAllowWhileIdle`, which Doze and
   OEM battery managers delay or batch — hence "sometimes it works, mostly not".
   Nothing re-armed exact alarms when the user granted permission later.
2. **DND save/restore lost the user's real filter.** `enableSilenceUntil` saved
   only `PRIORITY` and mapped everything else to `ALL`, so a user who had
   `ALARMS` or `TOTAL_SILENCE` before a prayer got the wrong filter back.
   `restoreRinger` could also overwrite a DND change made mid-session.
3. **Boot/time recovery gaps.** A reboot resets DND to `ALL`, but an active
   session was only re-armed, never re-applied. Booting inside a prayer window
   missed the rest of that window. Time/timezone changes did not catch up.

**Why notifications did not appear.** `POST_NOTIFICATIONS` was not part of
`DndStatus.coreGranted`, so the UI could claim permissions were complete while
Android 13+ silently blocked every card. `requestPostNotifications()` launched
the system dialog without waiting for `onRequestPermissionsResult`, so callers
refreshed immediately and saw stale state; permanent denial had no route to
system settings. `notifySafe()` dropped notifications with no log when disabled.
The small icon was the full-colour launcher mipmap, which Android renders as a
white blob or refuses. Log nudges, the nightly log card and the qaza reminder
were all armed with inexact alarms.

**Also: jamat timing looked like lateness.** Auto-silence intentionally fires at
*jamat* time (defaults: Fajr +50m, Maghrib +5m, Asr next 15-min mark, Zuhr/Isha
next 30-min mark). Home showed the next *adhan*, so between adhan and jamat the
hero could jump to the following prayer and hide the imminent silence.

**Fix.**
- `android/.../DndController.kt`: save and restore the exact interruption
  filter (`ALL`/`PRIORITY`/`ALARMS`/`TOTAL_SILENCE`), never shorten an
  overlapping session, and only restore when the current filter is still our
  `ALARMS` unless boot recovery forces it. Added `reapplySilenceIfActive()`
  for boot, `SukoonDnd` logs for apply/restore/drop, channel creation inside
  `notifySafe`, default alert sound/vibration on reminders/log cards, and the
  proper monochrome `ic_stat_sukoon` status icon.
- `android/.../PrayerAlarmScheduler.kt`: `exactOrBest()` logs exact-permission
  fallback; `scheduleAll`/`rescheduleAfterBoot` take `catchUp` and a separate
  `forceRestore`; catch-up silences the remainder of a window when booting or
  changing time inside one; log nudges/night-log/qaza reminders now use
  `exactOrBest`.
- `android/.../Receivers.kt`: boot runs catch-up + `reapplySilenceIfActive`;
  package-replace re-arms; new `ExactAlarmPermissionReceiver` re-arms the
  moment "Alarms & reminders" is granted; time/timezone changes catch up;
  receiver logs record success/late/cannot-silence.
- `android/.../MainActivity.kt`: creates channels at startup; awaits the
  `POST_NOTIFICATIONS` dialog via `onRequestPermissionsResult`; detects
  permanent denial and opens notification settings; adds `openAppSettings` and
  fallbacks for exact-alarm/DND/battery screens; status uses
  `areNotificationsEnabled()`.
- `android/.../NativeState.kt`: stores `notif_perm_asked`.
- `AndroidManifest.xml`: registers `ExactAlarmPermissionReceiver`; new
  `res/drawable/ic_stat_sukoon.xml` and `res/raw/keep.xml` (release shrinking).
- `lib/native/dnd_channel.dart`: `coreGranted` now requires notifications;
  `requestPostNotifications()` returns the real result; added
  `openAppSettings()`.
- `lib/prayer/jamat_offset.dart`: pure `nextSilenceTarget(...)` finds the next
  actual jamat/silence time.
- `lib/features/home/home_screen.dart`: shows the next real auto-silence target
  (`{prayer} auto-silent at {time}`), including the adhan→jamat gap, and
  refreshes native status when a target passes.
- `lib/features/settings/primers.dart` + both ARBs: scrollable permission sheet,
  OEM background/autostart guidance, "Open app settings", corrected copy.
- Tests: `test/next_silence_test.dart` (4) and `test/dnd_status_test.dart` (2).

**Validation.** `flutter analyze`: 0 issues. `flutter test`: **197 passed**
(191 → 197). `:app:compileDebugKotlin` and `:app:assembleDebug`: BUILD
SUCCESSFUL; APK at `build/app/outputs/flutter-apk/app-debug.apk`.
`build/l10n_untranslated.txt` is `{}`.

**Platform note.** This fix is Android-only. iOS does not expose a public API
for an app to toggle the ringer or Do Not Disturb programmatically; the iOS
runner is still the stock Flutter scaffold with no native scheduler. iPhone
users must use iOS Focus/Silent mode manually (or Shortcuts automation).




