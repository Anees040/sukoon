import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:sukoon/core/l10n_ext.dart';
import 'package:sukoon/l10n/gen/app_localizations.dart';

void main() {
  late AppLocalizations en;
  late AppLocalizations ur;

  setUpAll(() async {
    en = await AppLocalizations.delegate.load(const Locale('en'));
    ur = await AppLocalizations.delegate.load(const Locale('ur'));
  });

  group('formatCountdown', () {
    test('over an hour shows hours and minutes', () {
      expect(formatCountdown(en, const Duration(hours: 1, minutes: 12)),
          '1h 12m');
      expect(
          formatCountdown(en, const Duration(hours: 5, minutes: 0)), '5h 00m');
    });

    test('under an hour shows minutes and seconds', () {
      expect(formatCountdown(en, const Duration(minutes: 12, seconds: 5)),
          '12m 05s');
      expect(formatCountdown(en, const Duration(seconds: 9)), '0m 09s');
    });

    test('the zero padding survives the placeholder', () {
      // The ARB placeholders are typed String precisely so intl does not run a
      // NumberFormat over them and eat the leading zero.
      expect(formatCountdown(en, const Duration(hours: 2, minutes: 3)),
          '2h 03m');
      expect(formatCountdown(en, const Duration(minutes: 1, seconds: 1)),
          '1m 01s');
    });

    test('minutes and seconds roll over, they do not accumulate', () {
      expect(formatCountdown(en, const Duration(minutes: 59, seconds: 59)),
          '59m 59s');
      expect(formatCountdown(en, const Duration(minutes: 60)), '1h 00m');
      expect(formatCountdown(en, const Duration(hours: 25)), '25h 00m');
    });

    test('zero and past-due both read as "now"', () {
      // The hero card ticks once a second and can land a hair past the adhan
      // before the rebuild; a negative countdown must never be rendered.
      expect(formatCountdown(en, Duration.zero), 'now');
      expect(formatCountdown(en, const Duration(milliseconds: 400)), 'now');
      expect(formatCountdown(en, const Duration(seconds: -1)), 'now');
      expect(formatCountdown(en, const Duration(hours: -3)), 'now');
    });

    test('Urdu is translated, and keeps Latin digits like formatTime', () {
      final s = formatCountdown(ur, const Duration(hours: 1, minutes: 12));
      expect(s, contains('1'));
      expect(s, contains('12'));
      expect(s, isNot(contains('h')));
      expect(s, isNot(contains('m')));
      expect(formatCountdown(ur, Duration.zero), isNot('now'));
    });
  });

  group('minutesShort / minutesShortPlus', () {
    test('render in both locales', () {
      expect(en.minutesShort(20), '20m');
      expect(en.minutesShortPlus(20), '+20m');
      // The +N column is 44px wide; the Urdu form must stay just as short.
      expect(ur.minutesShort(20).length, lessThanOrEqualTo(4));
      expect(ur.minutesShortPlus(20).length, lessThanOrEqualTo(5));
      expect(ur.minutesShortPlus(20), contains('+'));
    });

    test('zero is shown, not blanked', () {
      expect(en.minutesShortPlus(0), '+0m');
      expect(ur.minutesShortPlus(0), contains('0'));
    });
  });
}
