import 'package:flutter_test/flutter_test.dart';
import 'package:sukoon/native/dnd_channel.dart';

void main() {
  group('DndStatus.coreGranted', () {
    DndStatus make({
      bool policy = true,
      bool exact = true,
      bool notif = true,
    }) =>
        DndStatus(
          policyGranted: policy,
          exactAllowed: exact,
          batteryExempt: false,
          notifGranted: notif,
          sessionActive: false,
          sessionEndMillis: -1,
        );

    test('requires DND, exact alarms and notifications', () {
      expect(make().coreGranted, isTrue);
      expect(make(policy: false).coreGranted, isFalse);
      expect(make(exact: false).coreGranted, isFalse);
      expect(make(notif: false).coreGranted, isFalse);
    });

    test('fromMap reads notifGranted', () {
      final st = DndStatus.fromMap({
        'policyGranted': true,
        'exactAllowed': true,
        'notifGranted': false,
        'batteryExempt': true,
        'sessionActive': false,
        'sessionEnd': -1,
      });
      expect(st.notifGranted, isFalse);
      expect(st.coreGranted, isFalse);
    });
  });
}
