// Text order as people read it: letters without regard to case, and runs
// of digits by their value, so "Batman #2" comes before "Batman #10" and
// "batman" sits with "Batman". Not in Python, which compares plain text.

final RegExp _chunks = RegExp(r'\d+|\D+');
final RegExp _digits = RegExp(r'^\d');

/// Compares [a] and [b] in natural order: case-insensitive, numbers by
/// value. Text equal that way falls back to plain order, so the result is
/// still a total order.
int naturalCompare(String a, String b) {
  final ca = _chunks.allMatches(a).map((m) => m[0]!).toList();
  final cb = _chunks.allMatches(b).map((m) => m[0]!).toList();
  for (var i = 0; i < ca.length && i < cb.length; i++) {
    final x = ca[i], y = cb[i];
    final int cmp;
    if (_digits.hasMatch(x) && _digits.hasMatch(y)) {
      cmp = _compareNumbers(x, y);
    } else {
      cmp = x.toLowerCase().compareTo(y.toLowerCase());
    }
    if (cmp != 0) return cmp;
  }
  final byLength = ca.length.compareTo(cb.length);
  return byLength != 0 ? byLength : a.compareTo(b);
}

/// Digit runs by value, of any length (leading zeros aside).
int _compareNumbers(String x, String y) {
  final a = x.replaceFirst(RegExp(r'^0+(?=\d)'), '');
  final b = y.replaceFirst(RegExp(r'^0+(?=\d)'), '');
  final byLength = a.length.compareTo(b.length);
  return byLength != 0 ? byLength : a.compareTo(b);
}
