import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:sukoon/constants.dart';
import 'package:sukoon/core/dates.dart';
import 'package:sukoon/core/l10n_ext.dart';
import 'package:sukoon/core/prefs.dart';
import 'package:sukoon/data/auto_miss_service.dart';
import 'package:sukoon/data/prayer_log_repository.dart';
import 'package:sukoon/features/common/widgets.dart';
import 'package:sukoon/features/tracker/day_selection.dart';
import 'package:sukoon/features/tracker/heatmap.dart';
import 'package:sukoon/features/tracker/streak.dart';
import 'package:sukoon/l10n/gen/app_localizations.dart';
import 'package:sukoon/prayer/prayer_service.dart';
import 'package:sukoon/prayer/prayer_window.dart';
import 'package:sukoon/theme.dart';

class TrackerScreen extends StatefulWidget {
  const TrackerScreen({super.key});

  @override
  State<TrackerScreen> createState() => _TrackerScreenState();
}

class _TrackerScreenState extends State<TrackerScreen>
    with WidgetsBindingObserver {
  /// The date that was "today" when this screen last re-anchored itself. The
  /// tab is built once and lives inside an IndexedStack, so it can outlive
  /// midnight — see [_rollDayIfNeeded].
  DateTime _todayAnchor = dateOnly(DateTime.now());

  /// Always date-only, and always inside [_visibleMonth]: the check-off card
  /// reads this day out of [_monthLogs], which only ever holds one month.
  DateTime _selected = dateOnly(DateTime.now());
  DateTime _visibleMonth = firstOfMonth(DateTime.now()); // shown in heatmap

  Map<String, Map<String, String>> _monthLogs = {};
  Set<String> _monthPeriods = {};
  Map<String, Map<String, String>> _streakLogs = {};
  Set<String> _streakPeriods = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sweepThenReload();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The tab lives inside an IndexedStack, so it is never rebuilt from
    // scratch. Windows close while the app is backgrounded — re-sweep so what
    // is on screen is not a stale snapshot from hours ago.
    if (state == AppLifecycleState.resumed && mounted) {
      _rollDayIfNeeded();
      _sweepThenReload();
    }
  }

  /// Re-anchors the screen to the real "today".
  ///
  /// [_selected] was set from `DateTime.now()` when the tab was first built, and
  /// this State survives for the life of the app. Cross midnight with it still
  /// pointing at yesterday and the check-off card writes a tap into yesterday's
  /// row, while the heatmap outlines yesterday as the selection.
  ///
  /// Resume is the trigger: the screen locking is what ends a real overnight
  /// session, and there is no timer on this screen. The rule itself lives in
  /// [rollToToday].
  void _rollDayIfNeeded() {
    final today = dateOnly(DateTime.now());
    final roll = rollToToday(
      anchor: _todayAnchor,
      selected: _selected,
      visibleMonth: _visibleMonth,
      today: today,
    );
    _todayAnchor = today;
    if (roll == null) return;
    setState(() {
      _selected = roll.selected;
      if (roll.visibleMonth != _visibleMonth) {
        _visibleMonth = roll.visibleMonth;
        // The loaded month is the wrong one now; spin rather than paint an
        // empty heatmap until _reload lands.
        _loading = true;
      }
    });
  }

  /// Moves the heatmap [delta] months and keeps [_selected] inside it.
  ///
  /// The check-off card reads `_monthLogs[dateKey(_selected)]` and [_monthLogs]
  /// only ever holds the visible month. Leaving the selection behind in another
  /// month made every prayer render as unlogged — and worse, a tap then read its
  /// current status as null and overwrote the real one.
  void _shiftMonth(int delta) {
    final target = DateTime(_visibleMonth.year, _visibleMonth.month + delta, 1);
    setState(() {
      _visibleMonth = target;
      _selected = dayInMonth(
        month: target,
        day: _selected.day,
        today: DateTime.now(),
      );
      _loading = true;
    });
    _reload();
  }

  String get _monthPrefix =>
      '${_visibleMonth.year.toString().padLeft(4, '0')}-${_visibleMonth.month.toString().padLeft(2, '0')}';

  /// Catch up on lapsed prayers before painting, so what the user sees already
  /// matches the ledger. The sweep is idempotent — AppShell runs it too.
  Future<void> _sweepThenReload() async {
    try {
      await AutoMissService.run();
    } catch (e, st) {
      debugPrint('Auto-miss sweep failed: $e\n$st');
    }
    await _reload();
  }

  Future<void> _reload() async {
    try {
      final from = dateKey(
          dateOnly(DateTime.now()).subtract(const Duration(days: 400)));
      final results = await Future.wait([
        PrayerLogRepository.month(_monthPrefix),
        PrayerLogRepository.periodDaysInMonth(_monthPrefix),
        PrayerLogRepository.since(from),
        PrayerLogRepository.periodDaysSince(from),
      ]);
      if (!mounted) return;
      setState(() {
        _monthLogs = results[0] as Map<String, Map<String, String>>;
        _monthPeriods = results[1] as Set<String>;
        _streakLogs = results[2] as Map<String, Map<String, String>>;
        _streakPeriods = results[3] as Set<String>;
        _loading = false;
        _error = null;
      });
    } catch (e, st) {
      // A DB error must never leave the screen spinning forever. Surface it
      // so it can be diagnosed (e.g. a stale schema needing app-data clear).
      debugPrint('Tracker load failed: $e\n$st');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  /// Window-end map for [day] — needs the following day too, because Isha runs
  /// until the next Fajr.
  Map<String, DateTime> _windowEnds(DateTime day) {
    DayTimes at(DateTime d) => PrayerService.forDay(
          day: d,
          lat: Prefs.lat,
          lng: Prefs.lng,
          method: Prefs.method,
          madhab: Prefs.madhab,
        );
    return PrayerService.windowEndsFor(
      at(day),
      at(DateTime(day.year, day.month, day.day + 1)),
    );
  }

  Future<void> _cycle(String prayer, DateTime prayerTime) async {
    final l10n = AppLocalizations.of(context);
    final key = dateKey(_selected);
    final current = _monthLogs[key]?[prayer];

    // While the window is open an accidental tap can be cleared; once it has
    // closed the prayer is either done or qaza, and the cycle stays inside
    // missed → prayed → jamat so nothing can silently leave the ledger.
    final open = windowOpen(
      prayer: prayer,
      start: prayerTime,
      windowEnds: _windowEnds(_selected),
      now: DateTime.now(),
    );
    final next = PrayerStatus.nextInCycle(current, windowOpen: open);

    HapticFeedback.selectionClick();
    await PrayerLogRepository.setStatus(key, prayer, next);
    // One call, whatever the transition was: the ledger is re-derived from the
    // day's log rather than nudged up and down.
    await AutoMissService.reconcileDay(key);
    await _reload();

    if (next == PrayerStatus.missed && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(l10n.trackerMissedAdded(prayerName(l10n, prayer))),
          action: SnackBarAction(
            label: l10n.undo,
            onPressed: () async {
              await PrayerLogRepository.setStatus(key, prayer, current);
              await AutoMissService.reconcileDay(key);
              await _reload();
            },
          ),
        ));
    }
  }

  Future<void> _togglePeriod() async {
    final key = dateKey(_selected);
    final on = _monthPeriods.contains(key);
    await PrayerLogRepository.setPeriodDay(key, !on);
    // An excused day owes nothing; un-excusing it puts back exactly what the
    // log says. Both directions go through the same reconciliation.
    await AutoMissService.reconcileDay(key);
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;

    if (_loading) {
      return const SafeArea(
          child: Center(child: CircularProgressIndicator()));
    }
    if (_error != null) {
      return SafeArea(
        child: _TrackerError(
          message: l10n.trackerLoadError,
          detail: _error!,
          retryLabel: l10n.retry,
          onRetry: () {
            setState(() {
              _loading = true;
              _error = null;
            });
            _reload();
          },
        ),
      );
    }

    final today = dateOnly(DateTime.now());
    final now = DateTime.now();
    final selKey = dateKey(_selected);
    final isPeriodDay = _monthPeriods.contains(selKey);

    final streak = currentStreak(
        logsByDate: _streakLogs, periodDays: _streakPeriods, today: today);
    final best = bestStreak(
        logsByDate: _streakLogs, periodDays: _streakPeriods, today: today);
    final stats = monthStats(
      monthLogs: _monthLogs,
      periodDays: _monthPeriods,
      year: _visibleMonth.year,
      month: _visibleMonth.month,
      today: today,
    );

    final dayTimes = PrayerService.forDay(
      day: _selected,
      lat: Prefs.lat,
      lng: Prefs.lng,
      method: Prefs.method,
      madhab: Prefs.madhab,
    ).toMap();

    final doneCount = <String, int>{
      for (final e in _monthLogs.entries)
        e.key: e.value.values
            .where((s) => s == PrayerStatus.prayed || s == PrayerStatus.jamaat)
            .length,
    };

    return SafeArea(
      child: ListView(
        padding: kScreenPad,
        children: [
          Text(l10n.tabTracker, style: t.titleLarge),
          const SizedBox(height: 12),

          // Streak header
          Row(
            children: [
              Expanded(
                child: SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        const Icon(Icons.local_fire_department,
                            size: 16, color: SukoonColors.accent),
                        const SizedBox(width: 6),
                        Text(l10n.trackerStreakLabel,
                            style: t.labelMedium?.copyWith(
                                color: SukoonColors.textSecondary)),
                      ]),
                      const SizedBox(height: 4),
                      CountUpText(streak,
                          style: t.headlineMedium
                              ?.copyWith(color: SukoonColors.accent)),
                      Text(l10n.trackerDays(streak),
                          style: t.labelSmall?.copyWith(
                              color: SukoonColors.textFaint)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.trackerBestLabel,
                          style: t.labelMedium?.copyWith(
                              color: SukoonColors.textSecondary)),
                      const SizedBox(height: 4),
                      CountUpText(best,
                          style: t.headlineMedium
                              ?.copyWith(color: SukoonColors.lime)),
                      Text(
                          l10n.trackerCompletion(
                              stats.completionPct.round()),
                          style: t.labelSmall?.copyWith(
                              color: SukoonColors.textFaint)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Selected day check-off card
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                          formatShortDate(l10n.localeName, _selected),
                          style: t.titleMedium),
                    ),
                    FilterChip(
                      label: Text(l10n.trackerPeriodDay),
                      selected: isPeriodDay,
                      onSelected: (_) => _togglePeriod(),
                    ),
                  ],
                ),
                if (isPeriodDay)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(l10n.trackerPeriodHint,
                        style: t.bodySmall?.copyWith(
                            color: SukoonColors.textSecondary)),
                  )
                else ...[
                  const SizedBox(height: 6),
                  for (final prayer in PrayerKeys.five)
                    _PrayerRow(
                      prayer: prayer,
                      time: dayTimes[prayer]!,
                      status: _monthLogs[selKey]?[prayer],
                      // Nothing to log before the adhan — on any date, so a
                      // future day in the heatmap is read-only too.
                      locked: dayTimes[prayer]!.isAfter(now),
                      onTap: () => _cycle(prayer, dayTimes[prayer]!),
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Month heatmap + nav
          SectionCard(
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left),
                      onPressed: () => _shiftMonth(-1),
                    ),
                    Expanded(
                      child: Text(
                        '${_visibleMonth.year}-${_visibleMonth.month.toString().padLeft(2, '0')}',
                        textAlign: TextAlign.center,
                        style: t.titleSmall,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right),
                      onPressed: _visibleMonth.year == today.year &&
                              _visibleMonth.month == today.month
                          ? null
                          : () => _shiftMonth(1),
                    ),
                  ],
                ),
                MonthHeatmap(
                  year: _visibleMonth.year,
                  month: _visibleMonth.month,
                  doneCountByDate: doneCount,
                  periodDays: _monthPeriods,
                  today: today,
                  selected: _selected,
                  onTapDay: (d) => setState(() => _selected = d),
                ),
                const SizedBox(height: 8),
                Text(l10n.heatmapHint,
                    style: t.labelSmall
                        ?.copyWith(color: SukoonColors.textFaint)),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Month stats
          Row(
            children: [
              _StatPill(
                  label: l10n.statusPrayed,
                  value: stats.prayedCount - stats.jamaatCount,
                  color: SukoonColors.accent),
              const SizedBox(width: 8),
              _StatPill(
                  label: l10n.statusJamaat,
                  value: stats.jamaatCount,
                  color: SukoonColors.lime),
              const SizedBox(width: 8),
              _StatPill(
                  label: l10n.statusMissed,
                  value: stats.missedCount,
                  color: SukoonColors.danger),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _PrayerRow extends StatelessWidget {
  const _PrayerRow({
    required this.prayer,
    required this.time,
    required this.status,
    required this.locked,
    required this.onTap,
  });

  final String prayer;
  final DateTime time;
  final String? status;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;

    final (icon, color, label) = switch (status) {
      PrayerStatus.prayed => (
          Icons.check_circle,
          SukoonColors.accent,
          l10n.statusPrayed
        ),
      PrayerStatus.jamaat => (
          Icons.groups,
          SukoonColors.lime,
          l10n.statusJamaat
        ),
      PrayerStatus.missed => (
          Icons.cancel,
          SukoonColors.danger,
          l10n.statusMissed
        ),
      _ => (
          Icons.radio_button_unchecked,
          SukoonColors.textFaint,
          l10n.statusNone
        ),
    };

    return InkWell(
      onTap: locked ? null : onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            SizedBox(
              width: 76,
              child: Text(formatTime(l10n.localeName, time),
                  style: t.bodySmall
                      ?.copyWith(color: SukoonColors.textSecondary)),
            ),
            Expanded(
              child: Text(prayerName(l10n, prayer),
                  style: t.titleMedium?.copyWith(
                      color:
                          locked ? SukoonColors.textFaint : SukoonColors.text)),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (child, anim) => ScaleTransition(
                scale:
                    CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
                child: child,
              ),
              child: Row(
                key: ValueKey(status),
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label,
                      style: t.labelMedium?.copyWith(
                          color: locked ? SukoonColors.textFaint : color)),
                  const SizedBox(width: 6),
                  Icon(icon,
                      color: locked ? SukoonColors.textFaint : color,
                      size: 22),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill(
      {required this.label, required this.value, required this.color});

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: SukoonColors.card,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text('$value',
                style: t.titleMedium?.copyWith(
                    color: color, fontWeight: FontWeight.w700)),
            Text(label,
                style:
                    t.labelSmall?.copyWith(color: SukoonColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}

/// Shown when the tracker's database load fails, instead of an endless spinner.
/// Keeps the raw error visible (dimmed) so it can be reported/diagnosed.
class _TrackerError extends StatelessWidget {
  const _TrackerError({
    required this.message,
    required this.detail,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String detail;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: kScreenPad,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline,
                size: 40, color: SukoonColors.danger),
            const SizedBox(height: 12),
            Text(message, style: t.titleMedium, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(detail,
                style: t.bodySmall?.copyWith(color: SukoonColors.textFaint),
                textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: Text(retryLabel)),
          ],
        ),
      ),
    );
  }
}
