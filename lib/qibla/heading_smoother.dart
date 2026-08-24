import 'dart:math' as math;

import 'package:sukoon/qibla/qibla_math.dart';

/// Frame-rate-independent smoothing for a compass heading.
///
/// **The bug this replaces.** The v0 draft integrated a spring *inside the
/// sensor stream callback* and clamped its timestep to 50 ms. Sensor events
/// arrived every 200 ms, so every step advanced the simulation by 50 ms while
/// 200 ms of wall clock went by: the dial ran at a literal quarter of real
/// time. That is not a tuning problem — a physics step clocked by data arrival
/// is wrong at any stiffness. Here the caller drives [advance] once per frame
/// with the real elapsed time, and sensor events only move [advance]'s target.
///
/// The smoothing factor is `1 - e^(-dt/tau)` rather than a fixed alpha, which
/// is what makes it frame-rate independent: two 8 ms steps land in the same
/// place as one 16 ms step, so the dial behaves identically at 60, 90 and
/// 120 Hz, and a dropped frame does not stall it.
///
/// The stored value is deliberately **unwrapped** — it may be 725° or -40° —
/// because `Transform.rotate` takes an absolute angle, so a 359° → 1° step
/// would otherwise spin the rose the long way round. Normalize only for display.
class HeadingSmoother {
  /// Time constant at rest. Long enough that magnetometer noise does not make
  /// a 320 px dial shimmer while the phone sits on a table.
  static const tauCalm = 0.13;

  /// Time constant during a deliberate turn — 63% of the way in 35 ms, which
  /// reads as the dial being stuck to the phone.
  static const tauQuick = 0.035;

  /// Error at which [tauQuick] is reached. Beyond this it cannot get faster.
  static const responseSpanDeg = 60.0;

  /// Closer than this and there is no pixel left to move, so stop.
  static const settleDeg = 0.15;

  /// A frame this long means the app stalled or resumed; treat it as a snap
  /// rather than extrapolating a huge step.
  static const maxStepSeconds = 0.1;

  double? _value;
  bool _settled = true;

  /// Unwrapped current angle, or null before the first reading.
  double? get value => _value;

  bool get hasValue => _value != null;

  /// True when the displayed angle has reached its target — lets the caller
  /// skip repaints instead of asymptoting forever.
  bool get settled => _settled;

  /// Forget the current angle. Call when the sensor stream restarts after a
  /// pause: the phone may be pointing somewhere entirely different, and
  /// snapping to it beats a 300° spin the user did not perform.
  void reset() {
    _value = null;
    _settled = true;
  }

  /// Advances the displayed angle toward [target] by [dt] seconds and returns
  /// the new unwrapped value. The first call adopts [target] exactly.
  double advance({required double target, required double dt}) {
    final current = _value;
    if (current == null) {
      _value = target;
      _settled = true;
      return target;
    }
    if (dt <= 0 || dt.isNaN) return current;

    final error = angleDelta(current, target);
    final absError = error.abs();
    if (absError < settleDeg) {
      _value = current + error;
      _settled = true;
      return _value!;
    }

    // Square root so a modest 10° turn already feels responsive instead of
    // only fast spins doing so.
    final response =
        math.sqrt((absError / responseSpanDeg).clamp(0.0, 1.0));
    final tau = tauCalm + (tauQuick - tauCalm) * response;

    final step = dt > maxStepSeconds ? maxStepSeconds : dt;
    final alpha = 1.0 - math.exp(-step / tau);

    _value = current + error * alpha;
    _settled = false;
    return _value!;
  }
}
