import 'package:intl/intl.dart';

String two(int n) => n.toString().padLeft(2, '0');

/// yyyy-MM-dd, the storage format used everywhere in the app.
String ymd(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';

DateTime parseYmd(String s) {
  final List<String> parts = s.split('-');
  if (parts.length == 3) {
    final int y = int.tryParse(parts[0]) ?? 2000;
    final int m = int.tryParse(parts[1]) ?? 1;
    final int d = int.tryParse(parts[2]) ?? 1;
    return DateTime(y, m, d);
  }
  return DateTime(2000, 1, 1);
}

String prettyDate(String s) {
  if (s.trim().isEmpty) return '-';
  final DateTime d = parseYmd(s);
  if (d.year == 2000) return s;
  return DateFormat('dd MMM yyyy').format(d);
}

String prettyDateTime(DateTime d) => DateFormat('dd MMM yyyy, hh:mm a').format(d);

String monthShort(DateTime d) => DateFormat('MMM').format(d);

/// Indian digit grouping: 1,23,456
String inr(num value) {
  final String digits = value.abs().round().toString();
  String out = '';
  if (digits.length <= 3) {
    out = digits;
  } else {
    final String last3 = digits.substring(digits.length - 3);
    String rest = digits.substring(0, digits.length - 3);
    final List<String> groups = <String>[];
    while (rest.length > 2) {
      groups.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) groups.insert(0, rest);
    out = '${groups.join(',')},$last3';
  }
  return '${value < 0 ? '-' : ''}\u20b9$out';
}

String percentText(double v) => '${v.toStringAsFixed(1)}%';

String initialsOf(String name) {
  final List<String> parts = name.trim().split(RegExp(r'\s+'));
  if (parts.isEmpty || parts.first.isEmpty) return '?';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
}
