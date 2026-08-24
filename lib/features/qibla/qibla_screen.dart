import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:sukoon/core/prefs.dart';
import 'package:sukoon/features/common/widgets.dart';
import 'package:sukoon/l10n/gen/app_localizations.dart';
import 'package:sukoon/qibla/compass_service.dart';
import 'package:sukoon/qibla/heading_smoother.dart';
import 'package:sukoon/qibla/qibla_math.dart';
import 'package:sukoon/theme.dart';

/// Qibla compass — Islam-360-style live dial: the rose rotates as the phone
/// turns, a drawn Kaaba marker sits at the qibla bearing, and the dial
/// glows + pulses gold→sage with a haptic when aligned (±3°).
///
/// **Motion is driven by the frame ticker, not by sensor events.** Readings only
/// move a target; [HeadingSmoother] closes the gap once per frame with the real
/// elapsed time. The draft integrated its spring inside the stream callback with
/// a timestep clamped to 50 ms while events arrived every 200 ms, so the dial
/// advanced 50 ms of simulation per 200 ms of wall clock — a quarter speed that
/// no stiffness value can undo.
///
/// Only the dial and the readout rebuild per frame, each behind its own
/// [ValueNotifier] and the dial behind a [RepaintBoundary]. Calling `setState`
/// on this whole `ListView` 50 times a second is itself enough to drop frames on
/// an entry-level phone, which reads as exactly the lag we are fixing.
class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  static const _alignedWithinDeg = 3.0;

  /// Low accuracy has to persist this long before we nag. Registering a sensor
  /// often reports UNRELIABLE for the first instant.
  static const _calibrationGrace = Duration(seconds: 2);

  StreamSubscription<CompassReading>? _sub;
  Ticker? _ticker;
  Duration? _lastFrame;

  final _smoother = HeadingSmoother();

  /// Latest reading from the platform — the target, not what is drawn.
  double? _target;

  /// Unwrapped smoothed angle, straight to `Transform.rotate`. Unwrapped so a
  /// 359°→1° step does not spin the rose the long way round.
  final _dialHeading = ValueNotifier<double>(0);

  /// The readout has nothing to show between whole degrees, so it updates only
  /// when the number changes — or when alignment flips, so its lime text can
  /// never disagree with the dial's lime border.
  final _readoutHeading = ValueNotifier<double>(0);
  int? _shownDeg;
  bool _shownAligned = false;

  bool _hasFix = false;
  bool _noSensor = false;
  bool _needsCalibration = false;
  Timer? _calibrationTimer;

  bool _visible = true;
  bool _foreground = true;

  late final AnimationController _pulse;
  bool _wasAligned = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The shell keeps every tab alive in an IndexedStack, so without this the
    // magnetometer ran from launch until the app died — on the home tab, on the
    // tracker, everywhere. TickerMode.of registers a dependency, so this fires
    // when the qibla tab is selected or left.
    final visible = TickerMode.of(context);
    if (visible != _visible) {
      _visible = visible;
      _applySensorState();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    if (foreground != _foreground) {
      _foreground = foreground;
      _applySensorState();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _calibrationTimer?.cancel();
    _stop();
    _ticker?.dispose();
    _dialHeading.dispose();
    _readoutHeading.dispose();
    _pulse.dispose();
    super.dispose();
  }

  void _applySensorState() {
    if (_visible && _foreground) {
      _start();
    } else {
      _stop();
    }
  }

  void _start() {
    if (_sub != null) return;
    // Coordinates are read here rather than once in initState, so returning to
    // this tab after changing city picks up the new location and declination.
    _sub = CompassService()
        .readings(lat: Prefs.lat, lng: Prefs.lng)
        .listen(_onReading, onError: _onSensorError);
  }

  void _stop() {
    _sub?.cancel();
    _sub = null;
    _ticker?.stop();
    _lastFrame = null;
    // The phone may be pointing somewhere else entirely by the time we come
    // back; snapping there beats animating a turn the user never made.
    _smoother.reset();
    _target = null;
    _pulse.stop();
    _pulse.value = 0;
    _wasAligned = false;
  }

  void _onSensorError(Object _) {
    if (mounted && !_noSensor) setState(() => _noSensor = true);
  }

  void _onReading(CompassReading r) {
    _target = r.heading;
    _trackCalibration(r.needsCalibration);

    if (!_hasFix) {
      if (!mounted) return;
      setState(() => _hasFix = true);
    }
    // Readings land at 50 Hz and the ticker keeps running while the dial
    // catches up — Ticker.start() asserts if it is already active.
    final ticker = _ticker ??= createTicker(_onFrame);
    if (!ticker.isActive) {
      // Ticker.elapsed restarts near zero, so a stamp from the previous run
      // would make the first dt negative and cost a frame.
      _lastFrame = null;
      ticker.start();
    }
  }

  void _onFrame(Duration elapsed) {
    final target = _target;
    if (target == null) return;

    final last = _lastFrame;
    _lastFrame = elapsed;
    // First frame after a start has no previous stamp; one 60 Hz step is a
    // safe stand-in and the smoother is frame-rate independent anyway.
    final dt = last == null
        ? 1 / 60
        : (elapsed - last).inMicroseconds / Duration.microsecondsPerSecond;

    final heading = _smoother.advance(target: target, dt: dt);
    _dialHeading.value = heading;

    final shown = normalizeDegrees(heading);
    final aligned =
        angleDelta(shown, qiblaBearing(Prefs.lat, Prefs.lng)).abs() <=
            _alignedWithinDeg;

    if (shown.round() != _shownDeg || aligned != _shownAligned) {
      _shownDeg = shown.round();
      _shownAligned = aligned;
      _readoutHeading.value = heading;
    }

    if (aligned != _wasAligned) {
      _wasAligned = aligned;
      if (aligned) {
        HapticFeedback.mediumImpact();
        _pulse.repeat(reverse: true);
      } else {
        _pulse.stop();
        _pulse.value = 0;
      }
    }

    // Nothing left to move and no new reading pending — stop burning frames.
    if (_smoother.settled) _ticker?.stop();
  }

  /// Debounced so a momentary UNRELIABLE at registration never flashes the
  /// banner, while a genuine recovery clears it at once.
  void _trackCalibration(bool needs) {
    if (!needs) {
      _calibrationTimer?.cancel();
      _calibrationTimer = null;
      if (_needsCalibration && mounted) {
        setState(() => _needsCalibration = false);
      }
      return;
    }
    if (_needsCalibration || _calibrationTimer != null) return;
    _calibrationTimer = Timer(_calibrationGrace, () {
      _calibrationTimer = null;
      if (mounted) setState(() => _needsCalibration = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final qibla = qiblaBearing(Prefs.lat, Prefs.lng);

    return SafeArea(
      child: ListView(
        padding: kScreenPad,
        children: [
          Text(l10n.tabQibla, style: t.titleLarge),
          const SizedBox(height: 16),
          if (_noSensor)
            _StaticFallback(qibla: qibla, pulse: _pulse)
          else if (!_hasFix)
            const Padding(
              padding: EdgeInsets.only(top: 96),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            RepaintBoundary(
              child: ValueListenableBuilder<double>(
                valueListenable: _dialHeading,
                builder: (_, heading, __) => _Dial(
                  heading: heading,
                  qibla: qibla,
                  pulse: _pulse,
                  live: true,
                ),
              ),
            ),
            const SizedBox(height: 20),
            ValueListenableBuilder<double>(
              valueListenable: _readoutHeading,
              builder: (_, heading, __) =>
                  _Readout(heading: heading, qibla: qibla),
            ),
            const SizedBox(height: 16),
            if (_needsCalibration)
              SectionCard(
                borderColor: SukoonColors.warning,
                child: Row(
                  children: [
                    const Icon(Icons.gesture, color: SukoonColors.warning),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(l10n.qiblaCalibrate,
                          style: t.bodyMedium?.copyWith(
                              color: SukoonColors.textSecondary)),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            Center(
              child: Text(l10n.qiblaStaticInfo(qibla.round()),
                  style: t.labelSmall
                      ?.copyWith(color: SukoonColors.textFaint)),
            ),
          ],
        ],
      ),
    );
  }
}

class _Dial extends StatelessWidget {
  const _Dial({
    required this.heading,
    required this.qibla,
    required this.pulse,
    required this.live,
  });

  final double heading;
  final double qibla;
  final AnimationController pulse;
  final bool live;

  @override
  Widget build(BuildContext context) {
    final aligned = live && angleDelta(heading, qibla).abs() <= 3.0;
    const dialSize = 320.0;
    return Center(
      child: AnimatedBuilder(
        animation: pulse,
        builder: (context, _) {
          final glow = aligned ? 0.25 + 0.25 * pulse.value : 0.0;
          return Container(
            width: dialSize,
            height: dialSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: SukoonColors.surface,
              border: Border.all(
                color: aligned
                    ? SukoonColors.lime
                    : (live ? SukoonColors.stroke : SukoonColors.accentDim),
                width: aligned ? 2.4 : 1.2,
              ),
              boxShadow: aligned
                  ? [
                      BoxShadow(
                        color: SukoonColors.lime.withValues(alpha: glow),
                        blurRadius: 44,
                        spreadRadius: 6,
                      ),
                    ]
                  : const [],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // The rose rotates opposite the heading; top = phone's
                // current facing direction.
                Transform.rotate(
                  angle: -heading * math.pi / 180.0,
                  child: SizedBox(
                    width: dialSize,
                    height: dialSize,
                    child: Stack(
                      children: [
                        CustomPaint(
                          size: const Size(dialSize, dialSize),
                          painter: _RosePainter(qibla: qibla, aligned: aligned),
                        ),
                        _RingQiblaMarker(qibla: qibla, dialSize: dialSize),
                      ],
                    ),
                  ),
                ),
                // Fixed pointer at the top (what you're facing).
                const Positioned(
                  top: 6,
                  child: Icon(Icons.keyboard_arrow_up,
                      size: 30, color: SukoonColors.accent),
                ),
                // Center needle pointing up.
                Icon(
                  Icons.navigation,
                  size: 52,
                  color: aligned
                      ? SukoonColors.lime
                      : (live ? SukoonColors.accent : SukoonColors.textSecondary),
                ),
                Container(
                  width: 14,
                  height: 14,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: SukoonColors.accent,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Readout extends StatelessWidget {
  const _Readout({required this.heading, required this.qibla});

  final double heading;
  final double qibla;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final shown = normalizeDegrees(heading);
    final diff = angleDelta(shown, qibla);
    final aligned = diff.abs() <= 3.0;
    final shownCardinal = _bearingCardinal(shown);
    final qiblaCardinal = _bearingCardinal(qibla);

    return Column(
      children: [
        Text('${shown.round()}° $shownCardinal',
            style: t.displayMedium?.copyWith(
                color: aligned ? SukoonColors.lime : SukoonColors.text)),
        const SizedBox(height: 6),
        Text('${qibla.round()}° $qiblaCardinal',
            style: t.titleMedium?.copyWith(color: SukoonColors.textSecondary)),
        const SizedBox(height: 4),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: aligned
              ? Row(
                  key: const ValueKey('ok'),
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.check_circle,
                        size: 18, color: SukoonColors.lime),
                    const SizedBox(width: 6),
                    Text(l10n.qiblaFacing,
                        style: t.titleMedium
                            ?.copyWith(color: SukoonColors.lime)),
                  ],
                )
              : Row(
                  key: const ValueKey('off'),
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      diff > 0
                          ? Icons.rotate_right
                          : Icons.rotate_left,
                      size: 18,
                      color: SukoonColors.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      l10n.qiblaDegrees(diff.abs().round()),
                      style: t.titleMedium
                          ?.copyWith(color: SukoonColors.textSecondary),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        Text(l10n.qiblaFromCity(Prefs.locationLabel),
            style: t.bodySmall?.copyWith(color: SukoonColors.textSecondary)),
      ],
    );
  }
}

class _StaticFallback extends StatelessWidget {
  const _StaticFallback({required this.qibla, required this.pulse});

  final double qibla;
  final AnimationController pulse;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    return Column(
      children: [
        SectionCard(
          borderColor: SukoonColors.warning,
          child: Row(
            children: [
              const Icon(Icons.explore_off, color: SukoonColors.warning),
              const SizedBox(width: 10),
              Expanded(
                child: Text(l10n.qiblaNoSensor,
                    style: t.titleSmall?.copyWith(color: SukoonColors.text)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _Dial(heading: 0, qibla: qibla, pulse: pulse, live: false),
        const SizedBox(height: 20),
        SectionCard(
          child: Column(
            children: [
              // Drawn Kaaba marker — no emoji.
              const _QiblaHeroIcon(size: 44),
              const SizedBox(height: 8),
              Text('${qibla.round()}° ${_bearingCardinal(qibla)}',
                  style: t.headlineSmall, textAlign: TextAlign.center),
              const SizedBox(height: 4),
              Text(l10n.qiblaStaticInfo(qibla.round()),
                  style: t.bodyMedium
                      ?.copyWith(color: SukoonColors.textSecondary),
                  textAlign: TextAlign.center),
              const SizedBox(height: 4),
              Text(l10n.qiblaFromCity(Prefs.locationLabel),
                  style: t.bodySmall
                      ?.copyWith(color: SukoonColors.textSecondary)),
            ],
          ),
        ),
      ],
    );
  }
}

class _QiblaHeroIcon extends StatelessWidget {
  const _QiblaHeroIcon({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55000000),
            blurRadius: 8,
            spreadRadius: 0.5,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: SvgPicture.asset('assets/illustrations/qibla_kaaba.svg'),
    );
  }
}

class _RingQiblaMarker extends StatelessWidget {
  const _RingQiblaMarker({required this.qibla, required this.dialSize});

  final double qibla;
  final double dialSize;

  @override
  Widget build(BuildContext context) {
    const markerSize = 30.0;
    final radius = dialSize / 2;
    final markerRadius = radius - 84;
    final qa = (qibla - 90) * math.pi / 180.0;
    final cx = radius + markerRadius * math.cos(qa) - markerSize / 2;
    final cy = radius + markerRadius * math.sin(qa) - markerSize / 2;

    return Positioned(
      left: cx,
      top: cy,
      child: Transform.rotate(
        angle: qa + math.pi / 2,
        child: const _QiblaHeroIcon(size: markerSize),
      ),
    );
  }
}

String _bearingCardinal(double degrees) {
  const points = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
  final idx = ((normalizeDegrees(degrees) + 22.5) / 45.0).floor() % 8;
  return points[idx];
}

class _RosePainter extends CustomPainter {
  _RosePainter({required this.qibla, required this.aligned});

  final double qibla;
  final bool aligned;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;

    // qibla alignment zone arc (±3°)
    final zoneRect = Rect.fromCircle(center: center, radius: r - 12);
    final zonePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..color = (aligned ? SukoonColors.lime : SukoonColors.accent)
          .withValues(alpha: aligned ? 0.95 : 0.55);
    final start = (qibla - 3 - 90) * math.pi / 180.0;
    canvas.drawArc(zoneRect, start, 6 * math.pi / 180.0, false, zonePaint);

    // outer ring
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = SukoonColors.stroke;
    canvas.drawCircle(center, r - 22, ring);

    // ticks every 5°, longer every 15°
    final tick = Paint()..color = SukoonColors.textFaint;
    for (var deg = 0; deg < 360; deg += 5) {
      final major = deg % 15 == 0;
      final a = (deg - 90) * math.pi / 180.0;
      final outer = Offset(center.dx + (r - 26) * math.cos(a),
          center.dy + (r - 26) * math.sin(a));
      final inner = Offset(
          center.dx + (r - (major ? 40 : 33)) * math.cos(a),
          center.dy + (r - (major ? 40 : 33)) * math.sin(a));
      tick
        ..strokeWidth = major ? 2.2 : 1.0
        ..color =
            major ? SukoonColors.textSecondary : SukoonColors.textFaint;
      canvas.drawLine(inner, outer, tick);
    }

    void label(String text, double deg, Color color, double fontSize) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: color,
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final a = (deg - 90) * math.pi / 180.0;
      final pos = Offset(
        center.dx + (r - 58) * math.cos(a) - tp.width / 2,
        center.dy + (r - 58) * math.sin(a) - tp.height / 2,
      );
      tp.paint(canvas, pos);
    }

    label('N', 0, SukoonColors.accent, 18);
    label('E', 90, SukoonColors.textSecondary, 14);
    label('S', 180, SukoonColors.textSecondary, 14);
    label('W', 270, SukoonColors.textSecondary, 14);

    // qibla pointer triangle at the rim
    final qa = (qibla - 90) * math.pi / 180.0;
    final tip = Offset(center.dx + (r - 6) * math.cos(qa),
        center.dy + (r - 6) * math.sin(qa));
    final baseL = Offset(center.dx + (r - 20) * math.cos(qa - 0.045),
        center.dy + (r - 20) * math.sin(qa - 0.045));
    final baseR = Offset(center.dx + (r - 20) * math.cos(qa + 0.045),
        center.dy + (r - 20) * math.sin(qa + 0.045));
    canvas.drawPath(
      Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(baseL.dx, baseL.dy)
        ..lineTo(baseR.dx, baseR.dy)
        ..close(),
      Paint()
        ..color = aligned ? SukoonColors.lime : SukoonColors.accent,
    );
  }

  @override
  bool shouldRepaint(_RosePainter old) =>
      old.qibla != qibla || old.aligned != aligned;
}
