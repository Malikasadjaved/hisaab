import 'package:flutter_test/flutter_test.dart';

import 'package:hisaab/services/format.dart';
import 'package:hisaab/services/phone.dart';

void main() {
  group('PhoneUtils.normalise', () {
    test('accepts the shapes Pakistanis actually type', () {
      const expected = '03001234567';
      for (final input in [
        '03001234567',
        '0300-1234567',
        '0300 123 4567',
        '+923001234567',
        '92 300 1234567',
        '00923001234567',
        '3001234567',
      ]) {
        expect(PhoneUtils.normalise(input), expected, reason: input);
      }
    });

    test('rejects anything that is not a PK mobile', () {
      for (final input in ['', '0300123', '042111222333', '0212345678', 'abcd']) {
        expect(PhoneUtils.normalise(input), isNull, reason: input);
      }
    });

    test('builds the auth email and the wa.me number', () {
      final n = PhoneUtils.normalise('0300-1234567')!;
      expect(PhoneUtils.toEmail(n), '03001234567@hisaab.pk');
      expect(PhoneUtils.toWhatsApp(n), '923001234567');
      expect(PhoneUtils.pretty(n), '0300-1234567');
    });
  });

  group('Fmt', () {
    test('adds months across a year boundary', () {
      expect(Fmt.addMonths('2026-08', 0), '2026-08');
      expect(Fmt.addMonths('2026-08', 5), '2027-01');
      expect(Fmt.addMonths('2026-12', 1), '2027-01');
      expect(Fmt.addMonths('2026-01', 12), '2027-01');
    });

    test('groups PKR in thousands', () {
      expect(Fmt.pkr(500), contains('500'));
      expect(Fmt.pkr(10000), contains('10,000'));
      expect(Fmt.pkr(1234567), contains('1,234,567'));
    });

    test('initials handle one and two part names', () {
      expect(Fmt.initials('Ayesha'), 'A');
      expect(Fmt.initials('Ayesha Khan'), 'AK');
      expect(Fmt.initials('  '), '?');
    });
  });
}
