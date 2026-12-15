/// Jalali (Persian) calendar conversion.
///
/// Port of the battle-tested `jalaali-js` Borkowski algorithm
/// (https://github.com/jalaali/jalaali-js) — kept dependency-free so the
/// logic can be unit-tested without any package resolution.
library;

/// Backwards-compatible alias: the value type used to be called `JalaliDate`.
typedef JalaliDate = Jalali;

/// A single Jalali calendar date plus the static conversion helpers.
class Jalali {
  const Jalali(this.year, this.month, this.day);

  final int year;
  final int month; // 1..12
  final int day; // 1..monthLength

  @override
  bool operator ==(Object other) =>
      other is Jalali &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() =>
      '$year/${month.toString().padLeft(2, '0')}/${day.toString().padLeft(2, '0')}';

  /// Saturday-based Persian week index (0 = شنبه ... 6 = جمعه).
  /// Gregorian equivalent of this Jalali date (midnight, local time).
  DateTime toGregorian() => gregorianFromJalali(year, month, day);

  int get weekday => persianWeekday(gregorianFromJalali(year, month, day));

  static const List<int> _breaks = [
    -61, 9, 38, 199, 426, 686, 756, 818, 1111, 1181, 1210, 1635, 2060, 2097,
    2192, 2262, 2324, 2394, 2456, 3178,
  ];

  static const int minYear = -61;
  static const int maxYear = 3177;

  static const List<String> monthNames = [
    'فروردین',
    'اردیبهشت',
    'خرداد',
    'تیر',
    'مرداد',
    'شهریور',
    'مهر',
    'آبان',
    'آذر',
    'دی',
    'بهمن',
    'اسفند',
  ];

  /// Same as [monthNames] — shorter alias used across the UI.
  static const List<String> monthNamesFa = monthNames;

  static const List<String> monthNamesShort = [
    'فر',
    'ارد',
    'خر',
    'تیر',
    'مر',
    'شهر',
    'مهر',
    'آبا',
    'آذر',
    'دی',
    'بهم',
    'اسف',
  ];

  static const List<String> monthNamesEn = [
    'Farvardin',
    'Ordibehesht',
    'Khordad',
    'Tir',
    'Mordad',
    'Shahrivar',
    'Mehr',
    'Aban',
    'Azar',
    'Dey',
    'Bahman',
    'Esfand',
  ];

  static const List<String> weekdayNames = [
    'شنبه',
    'یکشنبه',
    'دوشنبه',
    'سه‌شنبه',
    'چهارشنبه',
    'پنجشنبه',
    'جمعه',
  ];

  /// Same as [weekdayNames].
  static const List<String> weekdayNamesFa = weekdayNames;

  static const List<String> weekdayNamesEn = [
    'Saturday',
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
  ];

  // Integer division matching JS `~~(a / b)` (truncation toward zero).
  static int _div(int a, int b) => a ~/ b;

  // Mathematical modulo matching the JS reference implementation.
  static int _mod(int a, int b) => a - _div(a, b) * b;

  static bool isLeap(int jy) => _jalCalLeap(jy) == 0;

  /// Alias of [isLeap].
  static bool isLeapYear(int jy) => isLeap(jy);

  static int monthLength(int jy, int jm) {
    if (jm <= 6) return 31;
    if (jm <= 11) return 30;
    return isLeap(jy) ? 30 : 29;
  }

  static bool isValid(int jy, int jm, int jd) =>
      jy >= minYear &&
      jy <= maxYear &&
      jm >= 1 &&
      jm <= 12 &&
      jd >= 1 &&
      jd <= monthLength(jy, jm);

  static int _g2d(int gy, int gm, int gd) {
    var d = _div((gy + _div(gm - 8, 6) + 100100) * 1461, 4) +
        _div(153 * _mod(gm + 9, 12) + 2, 5) +
        gd -
        34840408;
    d = d - _div(_div(gy + 100100 + _div(gm - 8, 6), 100) * 3, 4) + 752;
    return d;
  }

  static List<int> _d2g(int jdn) {
    var j = 4 * jdn + 139361631;
    j = j + _div(_div(4 * jdn + 183187720, 146097) * 3, 4) * 4 - 3908;
    final i = _div(_mod(j, 1461), 4) * 5 + 308;
    final gd = _div(_mod(i, 153), 5) + 1;
    final gm = _mod(_div(i, 153), 12) + 1;
    final gy = _div(j, 1461) - 100100 + _div(8 - gm, 6);
    return <int>[gy, gm, gd];
  }

  static List<int> _jalCalCore(int jy) {
    final gy = jy + 621;
    var leapJ = -14;
    var jp = _breaks.first;
    var jm = 0;
    var jump = 0;
    for (var i = 1; i < _breaks.length; i++) {
      jm = _breaks[i];
      jump = jm - jp;
      if (jy < jm) break;
      leapJ = leapJ + _div(jump, 33) * 8 + _div(_mod(jump, 33), 4);
      jp = jm;
    }
    final n = jy - jp;
    leapJ = leapJ + _div(n, 33) * 8 + _div(_mod(n, 33) + 3, 4);
    if (_mod(jump, 33) == 4 && jump - n == 4) leapJ += 1;
    final leapG = _div(gy, 4) - _div((_div(gy, 100) + 1) * 3, 4) - 150;
    return <int>[gy, 20 + leapJ - leapG, jump, n];
  }

  static int _leapFromCycle(int jump, int n) {
    var adjusted = n;
    if (jump - n < 6) {
      adjusted = n - jump + _div(jump + 4, 33) * 33;
    }
    var leap = _mod(_mod(adjusted + 1, 33) - 1, 4);
    if (leap == -1) leap = 4;
    return leap;
  }

  static int _jalCalLeap(int jy) {
    var jp = _breaks.first;
    var jm = 0;
    var jump = 0;
    for (var i = 1; i < _breaks.length; i++) {
      jm = _breaks[i];
      jump = jm - jp;
      if (jy < jm) break;
      jp = jm;
    }
    return _leapFromCycle(jump, jy - jp);
  }

  static int _j2d(int jy, int jm, int jd) {
    final core = _jalCalCore(jy);
    return _g2d(core[0], 3, core[1]) +
        (jm - 1) * 31 -
        _div(jm, 7) * (jm - 7) +
        jd -
        1;
  }

  static Jalali _d2j(int jdn) {
    final gy = _d2g(jdn)[0];
    var jy = gy - 621;
    if (jy > maxYear) jy = maxYear;
    final core = _jalCalCore(jy);
    final leap = _leapFromCycle(core[2], core[3]);
    var k = jdn - _g2d(core[0], 3, core[1]);
    if (k >= 0) {
      if (k <= 185) {
        return Jalali(jy, 1 + _div(k, 31), _mod(k, 31) + 1);
      }
      k -= 186;
    } else {
      jy -= 1;
      k += 179;
      if (leap == 1) k += 1;
    }
    return Jalali(jy, 7 + _div(k, 30), _mod(k, 30) + 1);
  }

  /// Gregorian -> Jalali (date part only, time is ignored).
  static Jalali fromDateTime(DateTime date) =>
      _d2j(_g2d(date.year, date.month, date.day));

  /// Alias of [fromDateTime] taking explicit Gregorian components.
  static Jalali fromGregorian(int gy, int gm, int gd) =>
      _d2j(_g2d(gy, gm, gd));

  /// Jalali -> Gregorian (midnight is returned).
  static DateTime gregorianFromJalali(int jy, int jm, int jd) {
    final g = _d2g(_j2d(jy, jm, jd));
    return DateTime(g[0], g[1], g[2]);
  }

  /// First day (Saturday) of the week containing [date].
  static DateTime weekStart(DateTime date) {
    final wd = persianWeekday(date); // 0 = Saturday
    return DateTime(date.year, date.month, date.day - wd);
  }

  /// Adds [days] to a Jalali date.
  static Jalali addDays(Jalali d, int days) {
    final g = gregorianFromJalali(d.year, d.month, d.day);
    return fromDateTime(DateTime(g.year, g.month, g.day + days));
  }

  /// Day-of-year for a Jalali date (1-based).
  static int dayOfYear(Jalali d) {
    final start = _j2d(d.year, 1, 1);
    final current = _j2d(d.year, d.month, d.day);
    return current - start + 1;
  }
}

/// Saturday-based Persian week index (0 = شنبه ... 6 = جمعه).
int persianWeekday(DateTime date) {
  // Dart: Monday=1 .. Sunday=7. Persian week starts Saturday.
  final iso = date.weekday; // 1..7
  return (iso + 1) % 7; // Sat(6)->0, Sun(7)->1, Mon(1)->2 ... Fri(5)->6
}
