import 'package:decimal/decimal.dart';
import 'package:intl/intl.dart';

/// Display formatters. The API sends money as strings ("48500.00");
/// they are parsed with Decimal (never double) and shown in Indian grouping.
abstract final class Fmt {
  static final _money0 = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );
  static final _money2 = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );
  static final _count = NumberFormat.decimalPattern('en_IN');
  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// Money everywhere: "48500.00" → "₹48,500"; with paise both digits are
  /// kept: "0.11" → "₹0.11", "800.5" → "₹800.50". The value is rounded to
  /// paise (half up) first, so it never shows more than 2 decimals.
  static String money(String? value) {
    final amount = (Decimal.tryParse(value ?? '') ?? Decimal.zero).round(
      scale: 2,
    );
    final whole = amount == amount.truncate();
    return (whole ? _money0 : _money2).format(amount.toDouble());
  }

  /// Receipts (04-UI-UX §11): always 2 decimals, "48500" → "₹48,500.00".
  static String moneyFixed(String? value) => _money2.format(
    (Decimal.tryParse(value ?? '') ?? Decimal.zero).round(scale: 2).toDouble(),
  );

  /// Short money for tight spots (a donut centre): below a lakh it is the
  /// whole rupees ("₹48,500"); from a lakh "₹2.52L", from a crore "₹1.2Cr"
  /// (up to 2 decimals, trailing zeros dropped).
  static String moneyCompact(String? value) {
    final d = Decimal.tryParse(value ?? '') ?? Decimal.zero;
    final abs = d.abs().toDouble();
    final sign = d < Decimal.zero ? '-' : '';
    String short(double v, String unit) =>
        '$sign₹${NumberFormat('0.##', 'en_IN').format(v)}$unit';
    if (abs >= 1e7) return short(abs / 1e7, 'Cr');
    if (abs >= 1e5) return short(abs / 1e5, 'L');
    return _money0.format(d.round().toDouble());
  }

  /// 12400 or "12400.00" → "12,400" (quantities, counts). Keeps up to 2 decimals.
  static String count(Object? value) {
    final d = Decimal.tryParse(value?.toString() ?? '') ?? Decimal.zero;
    final isWhole = d == d.truncate();
    return isWhole
        ? _count.format(d.toBigInt().toInt())
        : NumberFormat('#,##,##0.##', 'en_IN').format(d.toDouble());
  }

  /// Business date "2026-11-08" → "08 Nov 2026" (never timezone-converted).
  static String date(String? ymd) {
    if (ymd == null || ymd.isEmpty) return '—';
    final p = ymd.split('-');
    if (p.length != 3) return ymd;
    return '${p[2].padLeft(2, '0')} ${_months[int.parse(p[1]) - 1]} ${p[0]}';
  }

  /// Month "2026-11" → "Nov 2026".
  static String month(String ym) {
    final p = ym.split('-');
    if (p.length < 2) return ym;
    return '${_months[int.parse(p[1]) - 1]} ${p[0]}';
  }

  /// API timestamp in UTC ("2026-11-08T14:55:46.000Z") -> device local time
  /// "08 Nov 2026, 8:25 PM". Null/invalid -> "—".
  static String dateTime(String? iso) {
    final parsed = iso == null ? null : DateTime.tryParse(iso);
    if (parsed == null) return '—';
    final d = parsed.toLocal();
    final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final minute = d.minute.toString().padLeft(2, '0');
    final ampm = d.hour < 12 ? 'AM' : 'PM';
    final day = d.day.toString().padLeft(2, '0');
    return '$day ${_months[d.month - 1]} ${d.year}, $hour:$minute $ampm';
  }

  /// Initials for avatars: "Rahim Traders" → "RT", "kartik" → "KA".
  static String initials(String name) {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return '?';
    if (words.length == 1) {
      final w = words.first;
      return (w.length >= 2 ? w.substring(0, 2) : w).toUpperCase();
    }
    return (words.first[0] + words[1][0]).toUpperCase();
  }
}
