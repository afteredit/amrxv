import 'package:flutter_test/flutter_test.dart';
import 'package:amir_os/core/formatters.dart';

void main() {
  group('digits', () {
    test('toFa converts ASCII to Persian', () {
      expect(Fmt.toFa('1234567890'), '۱۲۳۴۵۶۷۸۹۰');
      expect(Fmt.toFa(''), '');
      expect(Fmt.toFa(null), '');
      expect(Fmt.toFa(42), '۴۲');
    });

    test('toEn converts Persian and Arabic-Indic to ASCII', () {
      expect(Fmt.toEn('۱۲۳'), '123');
      expect(Fmt.toEn('١٢٣'), '123');
      expect(Fmt.toEn(1500), '1500');
      expect(Fmt.toEn(1500.0), '1500'); // no trailing .0
      expect(Fmt.toEn(12.5), '12.5');
      expect(Fmt.toEn(null), '');
    });
  });

  group('grouping', () {
    test('Persian grouping uses ٬ separators', () {
      expect(Fmt.grouping(1234567), '۱٬۲۳۴٬۵۶۷');
      expect(Fmt.grouping(999), '۹۹۹');
      expect(Fmt.grouping(1000), '۱٬۰۰۰');
      expect(Fmt.grouping(0), '۰');
    });

    test('English grouping uses , separators', () {
      expect(Fmt.grouping(1234567, fa: false), '1,234,567');
      expect(Fmt.grouping(42, fa: false), '42');
    });

    test('negatives keep an explicit minus', () {
      expect(Fmt.grouping(-1500), '−۱٬۵۰۰');
      expect(Fmt.grouping(-1500, fa: false), '-1,500');
    });
  });

  group('compact', () {
    test('scales large values', () {
      expect(Fmt.compact(0), '۰');
      expect(Fmt.compact(42000), '۴۲ هزار');
      expect(Fmt.compact(1250000), '۱٫۲۵ میلیون');
      expect(Fmt.compact(3000000000), '۳ میلیارد');
    });

    test('stays precise for small values', () {
      expect(Fmt.compact(9999), '۹٬۹۹۹');
      expect(Fmt.compact(1500), '۱٬۵۰۰');
    });

    test('English suffixes when fa is false', () {
      expect(Fmt.compact(1250000, fa: false), '1.25M');
      expect(Fmt.compact(42000, fa: false), '42K');
    });
  });

  group('money', () {
    test('defaults to grouped digits', () {
      expect(Fmt.money(1250000), '۱٬۲۵۰٬۰۰۰');
      expect(Fmt.money(1250000, fa: false), '1,250,000');
    });

    test('appends the unit on demand', () {
      expect(Fmt.money(5000, currency: 'IRR', showUnit: true), '۵٬۰۰۰ ریال');
      expect(Fmt.money(5000, currency: 'IRT', showUnit: true), '۵٬۰۰۰ تومان');
      expect(Fmt.money(5, currency: 'USD', showUnit: true, fa: false), '5 USD');
    });
  });

  group('dates', () {
    final d = DateTime(2026, 12, 12, 14, 5);

    test('isoDate is storage-safe ASCII', () {
      expect(Fmt.isoDate(d), '2026-12-12');
      expect(Fmt.isoDate(DateTime(2026, 3, 4)), '2026-03-04');
    });

    test('jalali renders Persian digits', () {
      expect(Fmt.jalali(d), '۱۴۰۵/۰۹/۲۱');
      expect(Fmt.jalali(d, fa: false), '1405/09/21');
    });

    test('jalaliLong renders month name', () {
      expect(Fmt.jalaliLong(d), '۲۱ آذر ۱۴۰۵');
    });

    test('gregorian renders both ways', () {
      expect(Fmt.gregorian(d), '۲۰۲۶/۱۲/۱۲');
      expect(Fmt.gregorian(d, fa: false), '2026/12/12');
    });

    test('clock renders HH:mm', () {
      expect(Fmt.clock(d), '۱۴:۰۵');
      expect(Fmt.clock(DateTime(2026, 1, 1, 9, 7)), '۰۹:۰۷');
      expect(Fmt.clock(d, fa: false), '14:05');
    });

    test('dateTime combines date and clock', () {
      expect(Fmt.dateTime(d), '۱۴۰۵/۰۹/۲۱ ۱۴:۰۵');
    });

    test('dayName follows the Persian week', () {
      // 2026-12-12 is a Saturday -> شنبه
      expect(Fmt.dayName(d), 'شنبه');
      expect(Fmt.dayName(DateTime(2026, 12, 18)), 'جمعه');
      expect(Fmt.dayName(d, fa: false), 'Saturday');
    });
  });

  group('relativeDay', () {
    test('accepts DateTime and ISO strings', () {
      final now = DateTime.now();
      expect(Fmt.relativeDay(now), 'امروز');
      expect(Fmt.relativeDay(now.add(const Duration(days: 1))), 'فردا');
      expect(Fmt.relativeDay(now.subtract(const Duration(days: 1))), 'دیروز');
      expect(
        Fmt.relativeDay(now.add(const Duration(days: 3))),
        '۳ روز دیگر',
      );
      expect(
        Fmt.relativeDay(now.subtract(const Duration(days: 2))),
        '۲ روز پیش',
      );
      expect(Fmt.relativeDay(now.add(const Duration(days: 40))).isNotEmpty, isTrue);
    });

    test('parses yyyy-MM-dd strings without a time component', () {
      final iso = Fmt.isoDate(DateTime.now());
      expect(Fmt.relativeDay(iso), 'امروز');
      expect(Fmt.relativeDay(''), '');
      expect(Fmt.relativeDay(null), '');
      expect(Fmt.relativeDay('not a date'), '');
    });

    test('English variants', () {
      final now = DateTime.now();
      expect(Fmt.relativeDay(now, fa: false), 'Today');
      expect(Fmt.relativeDay(now.add(const Duration(days: 1)), fa: false),
          'Tomorrow');
    });
  });

  group('timer', () {
    test('formats hours/minutes/seconds', () {
      expect(Fmt.timer(const Duration(hours: 1, minutes: 5, seconds: 3)),
          '۰۱:۰۵:۰۳');
      expect(
        Fmt.timer(const Duration(minutes: 9, seconds: 5), fa: false),
        '00:09:05',
      );
    });
  });

  group('labels', () {
    test('category keys map to Persian', () {
      expect(Fmt.categoryFa('food'), 'خوراک');
      expect(Fmt.categoryFa('salary'), 'حقوق');
      expect(Fmt.categoryFa('unknown_key'), 'unknown_key');
      expect(Fmt.categoryFa(''), 'عمومی');
    });

    test('folder keys map to Persian', () {
      expect(Fmt.folderFa('business'), 'کسب‌وکار');
      expect(Fmt.folderFa('journal'), 'روزنامه');
      expect(Fmt.folderFa('x'), 'x');
    });

    test('categoryKeys exposes the filter list', () {
      expect(Fmt.categoryKeys, contains('food'));
      expect(Fmt.categoryKeys, contains('salary'));
    });
  });
}
