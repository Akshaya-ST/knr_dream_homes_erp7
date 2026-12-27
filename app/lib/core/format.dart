/// Formats a number using Indian digit grouping, e.g. 4250000 -> ₹42,50,000.
String inr(num value, {bool symbol = true}) {
  final negative = value < 0;
  final digits = value.abs().round().toString();
  String grouped;
  if (digits.length <= 3) {
    grouped = digits;
  } else {
    final last3 = digits.substring(digits.length - 3);
    var rest = digits.substring(0, digits.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    grouped = '${parts.join(',')},$last3';
  }
  return '${negative ? '-' : ''}${symbol ? '₹' : ''}$grouped';
}

/// Compact lakh format: 1850000 -> ₹18.5L
String lakhs(num value) => '₹${(value / 100000).toStringAsFixed(1)}L';

String _two(int n) => n.toString().padLeft(2, '0');

/// dd-MM-yyyy
String dmy(DateTime d) => '${_two(d.day)}-${_two(d.month)}-${d.year}';

DateTime? parseDmy(String text) {
  final p = text.trim().split('-');
  if (p.length != 3) return null;
  final d = int.tryParse(p[0]);
  final m = int.tryParse(p[1]);
  final y = int.tryParse(p[2]);
  if (d == null || m == null || y == null) return null;
  if (m < 1 || m > 12 || d < 1 || d > 31) return null;
  return DateTime(y, m, d);
}
