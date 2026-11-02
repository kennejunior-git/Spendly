class Fmt {
  static const List<CurrencyOption> currencies = [
    CurrencyOption('USD', 'US Dollar', '\$'),
    CurrencyOption('EUR', 'Euro', '€'),
    CurrencyOption('GBP', 'British Pound', '£'),
    CurrencyOption('XAF', 'Central African CFA Franc', 'FCFA', decimals: 0),
    CurrencyOption('XOF', 'West African CFA Franc', 'CFA', decimals: 0),
    CurrencyOption('NGN', 'Nigerian Naira', '₦'),
    CurrencyOption('GHS', 'Ghanaian Cedi', 'GH₵'),
    CurrencyOption('KES', 'Kenyan Shilling', 'KSh'),
    CurrencyOption('ZAR', 'South African Rand', 'R'),
    CurrencyOption('INR', 'Indian Rupee', '₹'),
    CurrencyOption('CAD', 'Canadian Dollar', 'C\$'),
  ];

  /// The selected currency (change it from Profile > Currency).
  static CurrencyOption current = currencies.first;

  static CurrencyOption byCode(String code) => currencies.firstWhere(
        (c) => c.code == code,
    orElse: () => currencies.first,
  );

  static String get currency => current.symbol;

  /// Symbol as a prefix: short symbols stick to the number, codes get a space.
  static String _prefixOf(CurrencyOption c) =>
      c.symbol.length > 1 ? '${c.symbol} ' : c.symbol;

  static String get prefix => _prefixOf(current);

  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];
  static const _short = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  /// An amount in the current currency.
  static String money(double v, {bool signed = false}) =>
      moneyIn(v, current, signed: signed);

  /// An amount in any currency (CFA francs have no cents).
  static String moneyIn(double v, CurrencyOption c, {bool signed = false}) {
    final parts = v.abs().toStringAsFixed(c.decimals).split('.');
    final whole = parts[0]
        .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
    final number = c.decimals > 0 ? '$whole.${parts[1]}' : whole;
    final text = '${_prefixOf(c)}$number';
    if (v < 0) return '-$text';
    return signed ? '+$text' : text;
  }

  /// Short label for chart bars: 12.5, 54.3, 120, 1.2k
  static String compact(double v) {
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(1)}k';
    if (v == v.roundToDouble() || v >= 100) return v.toStringAsFixed(0);
    return v.toStringAsFixed(1);
  }

  static String percent(double ratio) => '${(ratio * 100).round()}%';

  static String monthYear(DateTime d) => '${_months[d.month - 1]} ${d.year}';
  static String shortDate(DateTime d) => '${_short[d.month - 1]} ${d.day}';
  static String dayName(DateTime d) => _days[d.weekday - 1];

  static bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String dayLabel(DateTime d) {
    final now = DateTime.now();
    if (sameDay(d, now)) return 'Today';
    if (sameDay(d, now.subtract(const Duration(days: 1)))) return 'Yesterday';
    return '${dayName(d)}, ${shortDate(d)}';
  }

  static String greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }
}

class CurrencyOption {
  final String code;
  final String name;
  final String symbol;
  final int decimals;
  const CurrencyOption(this.code, this.name, this.symbol, {this.decimals = 2});
}
