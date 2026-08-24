import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:sukoon/qibla/heading_smoother.dart';
import 'package:sukoon/qibla/qibla_math.dart';

/// Runs [seconds] of wall clock through the smoother at [fps], holding the
/// target still. Returns the final unwrapped angle.
double simulate(
  HeadingSmoother s, {
  required double target,
  required double seconds,
  required double fps,
}) {
  final dt = 1 / fps;
  final steps = (seconds * fps).round();
  var out = s.value ?? 0;
  for (var i = 0; i < steps; i++) {
    out = s.advance(target: target, dt: dt);
  }
  return out;
}

void main() {
  group('HeadingSmoother', () {
    test('adopts the first reading exactly, with no animation', () {
      final s = HeadingSmoother();
      expect(s.hasValue, isFalse);
      expect(s.advance(target: 123.5, dt: 1 / 60), 123.5);
      expect(s.hasValue, isTrue);
      expect(s.settled, isTrue);
    });

    test('a zero or negative timestep cannot move the dial', () {
      final s = HeadingSmoother()..advance(target: 0, dt: 1 / 60);
      expect(s.advance(target: 90, dt: 0), 0);
      expect(s.advance(target: 90, dt: -1), 0);
      expect(s.advance(target: 90, dt: double.nan), 0);
    });

    test('converges on the target', () {
      final s = HeadingSmoother()..advance(target: 0, dt: 1 / 60);
      final end = simulate(s, target: 90, seconds: 1.0, fps: 60);
      expect(end, closeTo(90, 0.2));
      expect(s.settled, isTrue);
    });

    test('is frame-rate independent — the whole point', () {
      // This is the regression. The draft integrated its spring inside the
      // sensor callback with dt clamped to 50 ms while events arrived every
      // 200 ms, so the same wall-clock second produced a quarter of the motion.
      // Equal wall time must produce an equal angle at any frame rate.
      final at30 = simulate(HeadingSmoother()..advance(target: 0, dt: 1 / 60),
          target: 90, seconds: 0.2, fps: 30);
      final at60 = simulate(HeadingSmoother()..advance(target: 0, dt: 1 / 60),
          target: 90, seconds: 0.2, fps: 60);
      final at120 = simulate(HeadingSmoother()..advance(target: 0, dt: 1 / 60),
          target: 90, seconds: 0.2, fps: 120);

      expect(at60, closeTo(at30, 1.5));
      expect(at120, closeTo(at60, 1.5));
    });

    test('reaches most of the way inside 250 ms — it must feel attached', () {
      // 45° flick of the wrist. A professional compass is essentially on the
      // phone; the old one covered a fraction of this in the same time.
      final s = HeadingSmoother()..advance(target: 0, dt: 1 / 60);
      final after = simulate(s, target: 45, seconds: 0.25, fps: 60);
      expect(after, greaterThan(45 * 0.9));
    });

    test('never overshoots', () {
      final s = HeadingSmoother()..advance(target: 0, dt: 1 / 60);
      for (var i = 0; i < 120; i++) {
        final v = s.advance(target: 90, dt: 1 / 60);
        expect(v, lessThanOrEqualTo(90.0 + 1e-9));
        expect(v, greaterThanOrEqualTo(0.0));
      }
    });

    test('takes the short way across the 359/0 seam, unwrapping past 360', () {
      final s = HeadingSmoother()..advance(target: 359, dt: 1 / 60);
      final end = simulate(s, target: 5, seconds: 1.0, fps: 60);
      // Continuous rotation: 359 → 365, not 359 → 5 (which Transform.rotate
      // would render as a 354° spin backwards).
      expect(end, closeTo(365, 0.2));
      expect(normalizeDegrees(end), closeTo(5, 0.2));
    });

    test('unwraps the other way too, going below zero', () {
      final s = HeadingSmoother()..advance(target: 2, dt: 1 / 60);
      final end = simulate(s, target: 355, seconds: 1.0, fps: 60);
      expect(end, closeTo(-5, 0.2));
      expect(normalizeDegrees(end), closeTo(355, 0.2));
    });

    test('a big turn is tracked faster than a small correction', () {
      // Adaptive tau: sensor jitter should be damped, a real turn should not be.
      double covered(double delta) {
        final s = HeadingSmoother()..advance(target: 0, dt: 1 / 60);
        final end = simulate(s, target: delta, seconds: 1 / 30, fps: 60);
        return end / delta; // fraction of the way there
      }

      expect(covered(120), greaterThan(covered(4)));
    });

    test('settles rather than asymptoting, so the ticker can stop', () {
      final s = HeadingSmoother()..advance(target: 0, dt: 1 / 60);
      var frames = 0;
      // Mirrors the screen's ticker loop exactly: advance, *then* ask whether
      // to stop. The first reading is already settled by definition, so the
      // order matters — checking first would stop before moving at all.
      do {
        s.advance(target: 30, dt: 1 / 60);
        frames++;
      } while (!s.settled && frames < 600);
      expect(s.settled, isTrue, reason: 'must settle within 10s');
      expect(s.value, closeTo(30, 1e-9));
      expect(frames, lessThan(120), reason: 'and settle within ~2s');
    });

    test('a stalled frame snaps instead of extrapolating a wild step', () {
      final s = HeadingSmoother()..advance(target: 0, dt: 1 / 60);
      // App was backgrounded for 3 s. dt is clamped, so this behaves like one
      // long frame — a large but bounded move, never past the target.
      final v = s.advance(target: 90, dt: 3.0);
      expect(v, lessThanOrEqualTo(90.0));
      expect(v, greaterThan(45.0));
    });

    test('reset drops the angle so the next reading is adopted, not animated',
        () {
      final s = HeadingSmoother()..advance(target: 10, dt: 1 / 60);
      s.reset();
      expect(s.hasValue, isFalse);
      expect(s.advance(target: 300, dt: 1 / 60), 300);
    });

    test('exponential factor stays in range across absurd inputs', () {
      final s = HeadingSmoother()..advance(target: 0, dt: 1 / 60);
      for (final dt in [1e-6, 0.001, 1.0, 1e6]) {
        final v = s.advance(target: 180, dt: dt);
        expect(v.isFinite, isTrue, reason: 'dt=$dt produced $v');
        expect(v.abs(), lessThanOrEqualTo(180.0 + 1e-9));
      }
    });
  });

  group('smoothing math', () {
    test('1 - e^(-dt/tau) composes over substeps', () {
      // Sanity check on the identity the frame-rate independence rests on:
      // applying the factor twice at dt/2 leaves the same remaining error as
      // once at dt, because the remainders multiply — e^(-a) * e^(-a) = e^(-2a).
      const tau = 0.08;
      const dt = 1 / 30;
      final onceRemaining = math.exp(-dt / tau);
      final twiceRemaining =
          math.exp(-(dt / 2) / tau) * math.exp(-(dt / 2) / tau);
      expect(twiceRemaining, closeTo(onceRemaining, 1e-12));
    });
  });
}
