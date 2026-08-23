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
| Review-fix C | real phone notifications + 30-day smart schedule | ⬜ pending |
| Review-fix D | professional compass (native rotation vector) | ⬜ pending |
| Review-fix E | polish sweep + final green gate | ⬜ pending |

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
4. **Compass:** `sensors_plus` rotation-vector math instead of the
   flutter_qiblah package (one less transitive dependency; qibla_math.dart
   is ours and unit-tested).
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

