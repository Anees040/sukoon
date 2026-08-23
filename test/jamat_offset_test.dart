import 'package:flutter_test/flutter_test.dart';

import 'package:sukoon/prayer/jamat_offset.dart';

/// Folding a "+15m"/"+30m" notification tap into the stored jamat delay.
///
/// The bug this guards: the native receiver used to add the delay to Flutter's
/// *raw* stored pref, which reads 0 when nothing has been stored. Tapping
/// "+15m" on Fajr therefore replaced its real 50-minute default with 15,
/// pulling the silence 35 minutes earlier — every day after.
void main() {
  group('learnJamatOffset', () {
    test('adds the delay to the effective offset, not to zero', () {
      // Fajr's default is 50; a "+15m" tap must land on 65, not on 15.
      expect(learnJamatOffset(effective: 50, delayMinutes: 15), 65);
    });

    test('a prayer with no delay set yet still starts from its default', () {
      expect(learnJamatOffset(effective: 5, delayMinutes: 30), 35);
    });

    test('accumulates across repeated taps', () {
      var offset = 15;
      offset = learnJamatOffset(effective: offset, delayMinutes: 15);
      offset = learnJamatOffset(effective: offset, delayMinutes: 15);
      expect(offset, 45);
    });

    test('clamps to the widest value the settings slider can show', () {
      // Anything the user cannot see and undo on the slider is a trap.
      expect(learnJamatOffset(effective: 85, delayMinutes: 30),
          maxJamatOffsetMinutes);
      expect(learnJamatOffset(effective: 90, delayMinutes: 30),
          maxJamatOffsetMinutes);
    });

    test('a nonsensical delay leaves the offset alone', () {
      expect(learnJamatOffset(effective: 20, delayMinutes: 0), 20);
      expect(learnJamatOffset(effective: 20, delayMinutes: -5), 20);
    });

    test('an out-of-range stored value is pulled back into range', () {
      expect(learnJamatOffset(effective: 500, delayMinutes: 0),
          maxJamatOffsetMinutes);
      expect(learnJamatOffset(effective: -10, delayMinutes: 0), 0);
    });

    test('the slider ceiling is the one the settings screen uses', () {
      // settings_screen.dart: Slider(min: 0, max: 90, divisions: 18).
      expect(maxJamatOffsetMinutes, 90);
    });
  });
}
