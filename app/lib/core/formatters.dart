import 'jalali.dart';

export 'jalali.dart';

/// Number/date formatting for Persian (primary) and English (secondary).
///
/// Every helper defaults to Persian output (`fa: true`) so call sites stay
/// short; pass `fa: false` for the English secondary rendering.
class Fmt {
  Fmt._();

  static const List<String> _faDigits = [
    '۰',
    '۱',
    '۲',
    '۳',
    '۴',
    '۵',
    '۶',
    '۷',
    '۸',
    '۹',
  ];
  static const List<String> _enDigits = [
    '0',
    '1',
    '2',
    '3',
    '4',
    '5',
    '6',
    '7',
    '8',
    '9',
  ];

  /// Convert ASCII digits to Persian digits. Accepts anything printable.
  static String toFa(Object? input) => '${input ?? ''}'.replaceAllMapped(
        RegExp(r'[0-9]'),
        (m) => _faDigits[int.parse(m[0]!)],
      );

  /// Convert Persian/Arabic-Indic digits to ASCII digits.
  ///
  /// Numbers are rendered without a trailing `.0` so they can be edited in a
  /// text field directly.
  static String toEn(Object? input) {
    if (input is num) {
      final isIntegral = input is int || input == input.roundToDouble();
      return isIntegral
          ? input.round().toString()
          : input.toString();
    }
    var out = '${input ?? ''}';
    for (var i = 0; i < 10; i++) {
      out = out.replaceAll(_faDigits[i], _enDigits[i]);
    }
    // Arabic-Indic digits (U+0660..U+0669) too.
    for (var i = 0; i < 10; i++) {
      out = out.replaceAll(String.fromCharCode(0x0660 + i), _enDigits[i]);
    }
    return out;
  }

  /// Localized digits: `fa` true -> Persian digits, false -> ASCII.
  static String digits(Object? input, {bool fa = true}) =>
      fa ? toFa(input) : toEn(input);

  /// `1234567` -> `۱٬۲۳۴٬۵۶۷` (fa) or `1,234,567` (en).
  static String grouping(num value, {bool fa = true}) {
    final negative = value < 0;
    final abs = value.abs().round().toString();
    final buf = StringBuffer();
    for (var i = 0; i < abs.length; i++) {
      if (i > 0 && (abs.length - i) % 3 == 0) {
        buf.write(fa ? '٬' : ',');
      }
      buf.write(abs[i]);
    }
    final s = buf.toString();
    if (!fa) return negative ? '-$s' : s;
    return toFa(negative ? '−$s' : s);
  }

  /// Short scale label for dashboards and charts:
  /// `1250000` -> `۱٫۲۵ میلیون`, `42000` -> `۴۲ هزار`.
  static String compact(num value, {bool fa = true}) {
    final negative = value < 0;
    final abs = value.abs().toDouble();
    String body;
    if (abs >= 1000000000) {
      body = '${_trim(abs / 1000000000)}${fa ? ' میلیارد' : 'B'}';
    } else if (abs >= 1000000) {
      body = '${_trim(abs / 1000000)}${fa ? ' میلیون' : 'M'}';
    } else if (abs >= 10000) {
      body = '${_trim(abs / 1000)}${fa ? ' هزار' : 'K'}';
    } else {
      return grouping(value, fa: fa);
    }
    // Persian renders the decimal point with the Arabic separator '٫'.
    return (negative ? '−' : '') + (fa ? toFa(body).replaceAll('.', '٫') : body);
  }

  static String _trim(double v) {
    final s = v.toStringAsFixed(v >= 100 ? 0 : (v >= 10 ? 1 : 2));
    if (!s.contains('.')) return s;
    return s.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  }

  /// Money amount with grouping. The unit is omitted by default because the
  /// surrounding UI labels the currency; pass `showUnit: true` to append it.
  static String money(num value,
      {String currency = 'IRR', bool fa = true, bool showUnit = false}) {
    final n = grouping(value, fa: fa);
    if (!showUnit) return n;
    final label = currencyLabel(currency, fa: fa);
    return label.isEmpty ? n : '$n $label';
  }

  /// Human name of an ISO currency code.
  static String currencyLabel(String code, {bool fa = true}) {
    switch (code) {
      case 'IRR':
        return fa ? 'ریال' : 'IRR';
      case 'IRT':
      case 'TOMAN':
        return fa ? 'تومان' : 'TOMAN';
      case 'USD':
        return fa ? 'دلار' : 'USD';
      case 'EUR':
        return fa ? 'یورو' : 'EUR';
      default:
        return code;
    }
  }

  /// `yyyy-MM-dd` (always ASCII — safe for storage and comparisons).
  static String isoDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  /// Jalali date: `۱۴۰۵/۰۹/۲۱`.
  static String jalali(DateTime date, {bool fa = true}) {
    final j = Jalali.fromDateTime(date);
    final raw = '$j';
    return fa ? toFa(raw) : raw;
  }

  /// Jalali date with month name: `۲۱ آذر ۱۴۰۵`.
  static String jalaliLong(DateTime date, {bool fa = true}) {
    final j = Jalali.fromDateTime(date);
    final raw = '${j.day} ${Jalali.monthNames[j.month - 1]} ${j.year}';
    return fa ? toFa(raw) : raw;
  }

  /// Weekday name in the Persian (Saturday-first) week.
  static String dayName(DateTime date, {bool fa = true}) =>
      weekday(date, fa: fa);

  /// Alias of [dayName] kept for readability at call sites.
  static String weekday(DateTime date, {bool fa = true}) {
    final i = persianWeekday(date);
    return fa ? Jalali.weekdayNames[i] : Jalali.weekdayNamesEn[i];
  }

  /// Gregorian date `2026/12/12`.
  static String gregorian(DateTime date, {bool fa = true}) {
    final raw = '${date.year.toString().padLeft(4, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.day.toString().padLeft(2, '0')}';
    return fa ? toFa(raw) : raw;
  }

  /// Clock `14:05`.
  static String clock(DateTime date, {bool fa = true}) {
    final raw = '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
    return fa ? toFa(raw) : raw;
  }

  /// Full local timestamp: `۱۴۰۵/۰۹/۲۱ ۱۴:۰۵`.
  static String dateTime(DateTime date, {bool fa = true}) =>
      '${jalali(date, fa: fa)} ${clock(date, fa: fa)}';

  /// Compact relative label: `امروز`, `فردا`, `۳ روز دیگر`.
  ///
  /// Accepts a `DateTime` or an ISO date string.
  static String relativeDay(Object? date, {bool fa = true}) {
    final d = _asDate(date);
    if (d == null) return '';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(d.year, d.month, d.day);
    final diff = target.difference(today).inDays;
    if (diff == 0) return fa ? 'امروز' : 'Today';
    if (diff == 1) return fa ? 'فردا' : 'Tomorrow';
    if (diff == -1) return fa ? 'دیروز' : 'Yesterday';
    if (diff > 1 && diff < 7) {
      return fa ? '${toFa(diff)} روز دیگر' : 'in $diff days';
    }
    if (diff < -1 && diff > -7) {
      return fa ? '${toFa(-diff)} روز پیش' : '${-diff}d ago';
    }
    return jalali(d, fa: fa);
  }

  static DateTime? _asDate(Object? v) {
    if (v is DateTime) return v;
    if (v is String) {
      if (v.length >= 10 && v[4] == '-' && v[7] == '-') {
        final y = int.tryParse(v.substring(0, 4));
        final m = int.tryParse(v.substring(5, 7));
        final d = int.tryParse(v.substring(8, 10));
        if (y != null && m != null && d != null) return DateTime(y, m, d);
      }
      return DateTime.tryParse(v);
    }
    return null;
  }

  /// Minutes/seconds timer `۰۱:۰۵:۰۳`.
  static String timer(Duration d, {bool fa = true}) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    final raw = '$h:$m:$s';
    return fa ? toFa(raw) : raw;
  }

  // ------------------------------------------------------------ labels

  static const Map<String, String> _categoryFa = {
    'general': 'عمومی',
    'food': 'خوراک',
    'transport': 'حمل‌ونقل',
    'rent': 'اجاره',
    'health': 'سلامت',
    'education': 'آموزش',
    'entertainment': 'سرگرمی',
    'salary': 'حقوق',
    'investment': 'سرمایه‌گذاری',
    'project': 'پروژه',
    'personal': 'شخصی',
    'business': 'کسب‌وکار',
    'meeting': 'جلسه',
    'life': 'سبک زندگی',
    'learning': 'یادگیری',
    'artist': 'هنری',
    'reference': 'مرجع',
    'journal': 'روزنامه',
    'customer': 'مشتری',
    'supplier': 'تأمین‌کننده',
    'utility': 'قبوض',
    'clothing': 'پوشاک',
    'travel': 'سفر',
    'gift': 'هدیه',
    'repair': 'تعمیرات',
    'other': 'سایر',
  };

  static const Map<String, String> _folderFa = {
    'general': 'عمومی',
    'business': 'کسب‌وکار',
    'artist': 'هنری',
    'reference': 'مرجع',
    'journal': 'روزنامه',
  };

  /// Persian label for a finance/life category key.
  static String categoryFa(String key) =>
      _categoryFa[key] ?? (key.isEmpty ? 'عمومی' : key);

  /// Persian label for a note folder key.
  static String folderFa(String key) =>
      _folderFa[key] ?? (key.isEmpty ? 'عمومی' : key);

  /// All known category keys (used by filter chips).
  static List<String> get categoryKeys => _categoryFa.keys.toList();
}
