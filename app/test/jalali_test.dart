import 'package:flutter_test/flutter_test.dart';
import 'package:amir_os/core/jalali.dart';

/// Golden values generated from the reference implementation `jalaali-js`
/// (npm), which is itself a port of Behdad Esfahbod's Borkowski algorithm.
void main() {
  group('Gregorian -> Jalali', () {
    const cases = <String, (int, int, int)>{
      '2026-01-01': (1404, 10, 11),
      '2026-03-20': (1404, 12, 29),
      '2026-03-21': (1405, 1, 1),
      '2026-06-15': (1405, 3, 25),
      '2026-12-12': (1405, 9, 21),
      '2026-12-21': (1405, 9, 30),
      '2026-12-22': (1405, 10, 1),
      '2024-03-20': (1403, 1, 1),
      '1979-02-11': (1357, 11, 22),
      '2000-01-01': (1378, 10, 11),
    };

    cases.forEach((date, expected) {
      test('$date -> $expected', () {
        final p = date.split('-').map(int.parse).toList();
        final j = Jalali.fromGregorian(p[0], p[1], p[2]);
        expect((j.year, j.month, j.day), expected);
      });
    });
  });

  group('Jalali -> Gregorian', () {
    const cases = <String, (int, int, int)>{
      '1404-01-01': (2025, 3, 21),
      '1405-01-01': (2026, 3, 21),
      '1399-01-01': (2020, 3, 20),
      '1403-01-01': (2024, 3, 20),
      '1378-01-01': (1999, 3, 21),
      '1406-01-01': (2027, 3, 21),
    };

    cases.forEach((date, expected) {
      test('$date -> $expected', () {
        final p = date.split('-').map(int.parse).toList();
        final g = Jalali(p[0], p[1], p[2]).toGregorian();
        expect((g.year, g.month, g.day), expected);
      });
    });
  });

  test('round trip across a decade', () {
    for (var g = DateTime(2015, 1, 1);
        g.isBefore(DateTime(2026, 1, 1));
        g = g.add(const Duration(days: 17))) {
      final j = Jalali.fromDateTime(g);
      final back = j.toGregorian();
      expect(
        DateTime(back.year, back.month, back.day),
        DateTime(g.year, g.month, g.day),
        reason: 'round trip failed for $g (-> $j)',
      );
    }
  });

  group('leap years', () {
    test('1403 leaps, 1404 does not', () {
      expect(Jalali.isLeap(1403), isTrue);
      expect(Jalali.isLeap(1404), isFalse);
      expect(Jalali.isLeap(1399), isTrue);
      expect(Jalali.isLeapYear(1404), isFalse);
    });

    test('month lengths follow the leap rule', () {
      expect(Jalali.monthLength(1403, 12), 30);
      expect(Jalali.monthLength(1404, 12), 29);
      for (var m = 1; m <= 6; m++) {
        expect(Jalali.monthLength(1404, m), 31, reason: 'month $m');
      }
      for (var m = 7; m <= 11; m++) {
        expect(Jalali.monthLength(1404, m), 30, reason: 'month $m');
      }
    });
  });

  group('addDays', () {
    test('crosses a year boundary forward', () {
      final next = Jalali.addDays(const Jalali(1404, 12, 29), 1);
      expect((next.year, next.month, next.day), (1405, 1, 1));
    });

    test('crosses a year boundary backward', () {
      final prev = Jalali.addDays(const Jalali(1405, 1, 1), -1);
      expect((prev.year, prev.month, prev.day), (1404, 12, 29));
    });

    test('adds a full Farvardin', () {
      final plus = Jalali.addDays(const Jalali(1404, 1, 1), 31);
      expect((plus.year, plus.month, plus.day), (1404, 2, 1));
    });
  });

  group('helpers', () {
    test('names are Persian and correctly sized', () {
      expect(Jalali.monthNamesFa, hasLength(12));
      expect(Jalali.monthNamesFa[0], 'فروردین');
      expect(Jalali.monthNamesFa[11], 'اسفند');
      expect(Jalali.monthNamesShort, hasLength(12));
      expect(Jalali.monthNamesEn, hasLength(12));
      expect(Jalali.weekdayNamesFa, hasLength(7));
      expect(Jalali.weekdayNamesFa[0], 'شنبه');
      expect(Jalali.weekdayNamesFa[6], 'جمعه');
    });

    test('weekStart puts Saturday at index 0', () {
      expect(Jalali.weekStart(DateTime(2026, 12, 12)), DateTime(2026, 12, 12));
      expect(Jalali.weekStart(DateTime(2026, 12, 13)), DateTime(2026, 12, 12));
      // Friday belongs to the week that began the previous Saturday.
      expect(Jalali.weekStart(DateTime(2026, 12, 18)), DateTime(2026, 12, 12));
    });

    test('instance weekday is Saturday-based', () {
      expect(const Jalali(1405, 9, 21).weekday, 0); // 2026-12-12 is Saturday
      expect(const Jalali(1405, 9, 22).weekday, 1); // Sunday
    });

    test('dayOfYear is 1-based and increases', () {
      expect(Jalali.dayOfYear(const Jalali(1404, 1, 1)), 1);
      expect(Jalali.dayOfYear(const Jalali(1404, 2, 1)), 32);
      expect(Jalali.dayOfYear(const Jalali(1405, 1, 1)), 1);
      // Day 1 of Bahman (month 11) after six 31-day + four 30-day months.
      expect(Jalali.dayOfYear(const Jalali(1404, 11, 1)), 6 * 31 + 4 * 30 + 1);
    });

    test('isValid rejects impossible dates', () {
      expect(Jalali.isValid(1404, 13, 1), isFalse);
      expect(Jalali.isValid(1404, 12, 30), isFalse);
      expect(Jalali.isValid(1403, 12, 30), isTrue);
      expect(Jalali.isValid(1404, 6, 31), isTrue);
      expect(Jalali.isValid(1404, 6, 32), isFalse);
      expect(Jalali.isValid(1404, 0, 1), isFalse);
    });

    test('toString pads month and day', () {
      expect(const Jalali(1405, 3, 5).toString(), '1405/03/05');
      expect(const Jalali(1405, 11, 21).toString(), '1405/11/21');
    });
  });
}
