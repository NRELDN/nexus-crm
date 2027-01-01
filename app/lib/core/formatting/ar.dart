import '../i18n/lang.dart';

/// Arabic formatting helpers. Dates and money are formatted by hand so the
/// client never depends on locale data being downloaded at runtime.
abstract final class Ar {
  static const List<String> _monthsAr = <String>[
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];

  static const List<String> _monthsEn = <String>[
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  static const List<String> _weekdaysAr = <String>[
    'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد',
  ];

  static const List<String> _weekdaysEn = <String>[
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday',
  ];

  static List<String> get months => isEnglish ? _monthsEn : _monthsAr;

  static List<String> get weekdays => isEnglish ? _weekdaysEn : _weekdaysAr;

  static String weekday(DateTime d) => weekdays[d.weekday - 1];

  static String month(DateTime d) => months[d.month - 1];

  static String fullDate(DateTime d) => '${weekday(d)} ${d.day} ${month(d)} ${d.year}';

  static String shortDate(DateTime d) => '${d.day} ${month(d)}';

  static String clock(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  /// 1234567 -> "1,234,567"
  static String thousands(num value) {
    final String digits = value.round().abs().toString();
    final StringBuffer out = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
      out.write(digits[i]);
    }
    return '${value < 0 ? '-' : ''}$out';
  }

  /// 4_820_000 -> "4.82 مليون"
  static String compact(num value) {
    final double abs = value.abs().toDouble();
    final String sign = value < 0 ? '-' : '';
    if (isEnglish) {
      if (abs >= 1000000000) return '$sign${(abs / 1000000000).toStringAsFixed(2)}B';
      if (abs >= 1000000) return '$sign${(abs / 1000000).toStringAsFixed(2)}M';
      if (abs >= 1000) return '$sign${(abs / 1000).toStringAsFixed(1)}K';
      return '$sign${abs.round()}';
    }
    if (abs >= 1000000000) return '$sign${(abs / 1000000000).toStringAsFixed(2)} مليار';
    if (abs >= 1000000) return '$sign${(abs / 1000000).toStringAsFixed(2)} مليون';
    if (abs >= 1000) return '$sign${(abs / 1000).toStringAsFixed(1)} ألف';
    return '$sign${abs.round()}';
  }

  static String money(num value) =>
      isEnglish ? 'EGP ${thousands(value)}' : '${thousands(value)} ج.م';

  static String compactMoney(num value) =>
      isEnglish ? 'EGP ${compact(value)}' : '${compact(value)} ج.م';

  static String percent(num value, {int digits = 1}) =>
      '${value.toStringAsFixed(digits)}%';

  static String signedPercent(num value, {int digits = 1}) {
    final String sign = value > 0 ? '+' : '';
    return '$sign${value.toStringAsFixed(digits)}%';
  }

  /// Keeps a phone number or any numeric run in logical order inside an RTL
  /// paragraph. The isolate also stops a leading "+" from jumping to the far
  /// end of the line, which is what made stored numbers look reversed.
  static String ltr(String value) => '\u2066$value\u2069';

  /// Arabic counts a noun in four forms, not two.
  static String count(int n,
      {required String one,
      required String two,
      required String few,
      required String many}) {
    if (n == 1) return one;
    if (n == 2) return two;
    if (n >= 3 && n <= 10) return '$n $few';
    return '$n $many';
  }

  /// "قبل 3 ساعات" / "أمس" / "الآن" - and "3 hours ago" / "yesterday" in English.
  static String ago(DateTime time, {DateTime? now}) {
    final DateTime ref = now ?? DateTime.now();
    final Duration diff = ref.difference(time);
    if (isEnglish) {
      if (diff.inMinutes < 2) return 'just now';
      if (diff.inMinutes < 60) {
        return '${diff.inMinutes} ${diff.inMinutes == 1 ? 'minute' : 'minutes'} ago';
      }
      if (diff.inHours < 24) {
        return '${diff.inHours} ${diff.inHours == 1 ? 'hour' : 'hours'} ago';
      }
      if (diff.inDays == 1) return 'yesterday';
      if (diff.inDays < 7) {
        return '${diff.inDays} ${diff.inDays == 1 ? 'day' : 'days'} ago';
      }
      return shortDate(time);
    }
    if (diff.inMinutes < 2) return 'الآن';
    if (diff.inMinutes < 60) {
      return 'قبل ${count(diff.inMinutes, one: 'دقيقة واحدة', two: 'دقيقتين', few: 'دقائق', many: 'دقيقة')}';
    }
    if (diff.inHours < 24) {
      return 'قبل ${count(diff.inHours, one: 'ساعة واحدة', two: 'ساعتين', few: 'ساعات', many: 'ساعة')}';
    }
    if (diff.inDays == 1) return 'أمس';
    if (diff.inDays < 7) {
      return 'قبل ${count(diff.inDays, one: 'يوم واحد', two: 'يومين', few: 'أيام', many: 'يوم')}';
    }
    return shortDate(time);
  }

  /// Days until a date, phrased for a due chip.
  static String due(DateTime time, {DateTime? now}) {
    final DateTime ref = now ?? DateTime.now();
    final DateTime today = DateTime(ref.year, ref.month, ref.day);
    final DateTime day = DateTime(time.year, time.month, time.day);
    final int diff = day.difference(today).inDays;
    if (isEnglish) {
      if (diff == 0) return 'today ${clock(time)}';
      if (diff == 1) return 'tomorrow ${clock(time)}';
      if (diff == -1) return 'yesterday ${clock(time)}';
      if (diff < 0) return '${diff.abs()} ${diff.abs() == 1 ? 'day' : 'days'} overdue';
      if (diff < 7) return 'in $diff ${diff == 1 ? 'day' : 'days'}';
      return shortDate(time);
    }
    if (diff == 0) return 'اليوم ${clock(time)}';
    if (diff == 1) return 'غداً ${clock(time)}';
    if (diff == -1) return 'أمس ${clock(time)}';
    if (diff < 0) {
      return 'متأخرة ${count(diff.abs(), one: 'يوم واحد', two: 'يومين', few: 'أيام', many: 'يوم')}';
    }
    if (diff < 7) {
      return 'بعد ${count(diff, one: 'يوم واحد', two: 'يومين', few: 'أيام', many: 'يوم')}';
    }
    return shortDate(time);
  }
}
