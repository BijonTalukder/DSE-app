import 'lang.dart';
import 'package:intl/intl.dart';

/// Number formatting in the Bangladeshi style: ৳1,03,412.60 (lakh grouping).
class Fmt {
  Fmt._();

  /// Clock for time-of-day text. Tests can replace it.
  static DateTime Function() now = DateTime.now;

  /// When true, digits are shown as Bangla numerals (০-৯). Set from settings.
  static bool banglaDigits = false;

  static final NumberFormat _money = NumberFormat('#,##,##0.00', 'en_US');
  static final NumberFormat _int = NumberFormat('#,##,##0', 'en_US');
  static final NumberFormat _compact = NumberFormat('#,##,##0.##', 'en_US');

  static const _bn = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];

  static String digits(String s) {
    if (!banglaDigits) return s;
    return s.replaceAllMapped(RegExp(r'\d'), (m) => _bn[int.parse(m[0]!)]);
  }

  /// "1,03,412.60"
  static String amount(num? v) => v == null ? '—' : digits(_money.format(v));

  /// "৳1,03,412.60"; with [sign] a leading +/− is added.
  static String taka(num? v, {bool sign = false}) {
    if (v == null) return '—';
    final s = _money.format(v.abs());
    final prefix = sign ? (v > 0 ? '+' : (v < 0 ? '−' : '')) : (v < 0 ? '−' : '');
    return digits('$prefix৳$s');
  }

  /// Splits "৳1,03,412.60" into ("৳1,03,412", ".60") so decimals can be dimmed.
  static (String, String) takaParts(num? v) {
    final s = taka(v);
    final i = s.lastIndexOf(banglaDigits ? '.' : '.');
    if (i < 0) return (s, '');
    return (s.substring(0, i), s.substring(i));
  }

  /// Compact money for small spaces: ৳1.03L, ৳2.5Cr.
  static String takaShort(num? v) {
    if (v == null) return '—';
    final a = v.abs();
    String s;
    if (a >= 10000000) {
      s = '${_compact.format(a / 10000000)}Cr';
    } else if (a >= 100000) {
      s = '${_compact.format(a / 100000)}L';
    } else if (a >= 1000) {
      s = '${_compact.format(a / 1000)}K';
    } else {
      s = _compact.format(a);
    }
    return digits('${v < 0 ? '−' : ''}৳$s');
  }

  static String integer(num? v) => v == null ? '—' : digits(_int.format(v));

  /// "+2.10%" / "−0.42%"
  static String pct(num? v, {bool sign = true}) {
    if (v == null) return '—';
    final s = v.abs().toStringAsFixed(2);
    final p = !sign ? '' : (v > 0 ? '+' : (v < 0 ? '−' : ''));
    return digits('$p$s%');
  }

  /// "+4.50" / "−0.90"
  static String change(num? v) {
    if (v == null) return '—';
    final p = v > 0 ? '+' : (v < 0 ? '−' : '');
    return digits('$p${_money.format(v.abs())}');
  }

  static String price(num? v) => v == null ? '—' : digits(_money.format(v));

  static String volume(num? v) {
    if (v == null) return '—';
    if (v >= 10000000) return digits(tr('${_compact.format(v / 10000000)} Cr', '${_compact.format(v / 10000000)} কোটি'));
    if (v >= 100000) return digits(tr('${_compact.format(v / 100000)} Lac', '${_compact.format(v / 100000)} লাখ'));
    return integer(v);
  }

  static List<String> get _months => [tr('Jan', 'জানু'), tr('Feb', 'ফেব্রু'), tr('Mar', 'মার্চ'), tr('Apr', 'এপ্রি'), tr('May', 'মে'), tr('Jun', 'জুন'), tr('Jul', 'জুলাই'), tr('Aug', 'আগ'), tr('Sep', 'সেপ্টে'), tr('Oct', 'অক্টো'), tr('Nov', 'নভে'), tr('Dec', 'ডিসে')];

  /// Dhaka local date "28 অক্টো".
  static String date(DateTime? d) {
    if (d == null) return '—';
    final l = d.toUtc().add(const Duration(hours: 6));
    return digits('${l.day} ${_months[l.month - 1]}');
  }

  /// Dhaka local time "11:23".
  static String time(DateTime? d) {
    if (d == null) return '—';
    final l = d.toUtc().add(const Duration(hours: 6));
    return digits('${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}');
  }

  static String dateTime(DateTime? d) => d == null ? '—' : '${date(d)}, ${time(d)}';
}
