// Python-semantics helpers for ported logic.
//
// The PyQt app's logic works on loosely typed data (comicbox dicts, OPDS
// JSON, DB rows) and leans on Python's truthiness and str() rules. Ported
// code uses these helpers where those rules matter, so the Dart output
// matches the golden fixtures exactly.

/// Python truthiness: None, False, 0, 0.0, "", and empty collections are false.
bool pyTruthy(Object? v) {
  if (v == null) return false;
  if (v is bool) return v;
  if (v is num) return v != 0;
  if (v is String) return v.isNotEmpty;
  if (v is Iterable) return v.isNotEmpty;
  if (v is Map) return v.isNotEmpty;
  return true;
}

/// Python `a or b`.
Object? pyOr(Object? a, Object? b) => pyTruthy(a) ? a : b;

/// Python `str(v)` for the value types found in JSON-like data.
String pyStr(Object? v) {
  if (v == null) return 'None';
  if (v is bool) return v ? 'True' : 'False';
  if (v is int) return v.toString();
  if (v is double) return pyFloatStr(v);
  if (v is String) return v;
  if (v is Map || v is List) return pyRepr(v);
  return v.toString();
}

/// Python `repr(v)` for JSON-like values (used where Python stringifies a
/// dict or list, e.g. `str(some_dict)`).
String pyRepr(Object? v) {
  if (v is String) {
    // Python prefers single quotes unless the string contains one and no double quote.
    final useDouble = v.contains("'") && !v.contains('"');
    final q = useDouble ? '"' : "'";
    final escaped = v.replaceAll(r'\', r'\\').replaceAll('\n', r'\n').replaceAll('\r', r'\r').replaceAll('\t', r'\t');
    return '$q${useDouble ? escaped : escaped.replaceAll("'", r"\'")}$q';
  }
  if (v is Map) {
    return '{${v.entries.map((e) => '${pyRepr(e.key)}: ${pyRepr(e.value)}').join(', ')}}';
  }
  if (v is List) return '[${v.map(pyRepr).join(', ')}]';
  return pyStr(v);
}

/// Python `repr(float)`: shortest round-trip digits, always a decimal point
/// or exponent, exponent form below 1e-4 or from 1e16.
String pyFloatStr(double v) {
  if (v.isNaN) return 'nan';
  if (v.isInfinite) return v > 0 ? 'inf' : '-inf';
  if (v == 0) return v.isNegative ? '-0.0' : '0.0';
  final mag = v.abs();
  if (mag >= 1e16 || mag < 1e-4) {
    // Dart: "1e-5" / "1.5e+16"; Python: "1e-05" / "1.5e+16".
    final s = v.toStringAsExponential();
    final m = RegExp(r'^(-?[\d.]+)e([+-])(\d+)$').firstMatch(s)!;
    return '${m.group(1)}e${m.group(2)}${m.group(3)!.padLeft(2, '0')}';
  }
  if (v == v.truncateToDouble()) return '${v.toInt()}.0';
  return v.toString();
}

final RegExp _asciiDigits = RegExp(r'^[0-9]+$');

/// Python `str.isdigit()` for ASCII input.
bool pyIsDigit(String s) => _asciiDigits.hasMatch(s);

/// Python `s[:n]`.
String pyPrefix(String s, int n) => s.length <= n ? s : s.substring(0, n);

/// Characters Python's `str.isspace()` accepts (used by strip and int()).
bool pyIsSpace(int c) =>
    (c >= 0x09 && c <= 0x0D) ||
    (c >= 0x1C && c <= 0x20) ||
    c == 0x85 ||
    c == 0xA0 ||
    c == 0x1680 ||
    (c >= 0x2000 && c <= 0x200A) ||
    c == 0x2028 ||
    c == 0x2029 ||
    c == 0x202F ||
    c == 0x205F ||
    c == 0x3000;

/// Python `s.strip()` (Dart's `trim` uses a different whitespace set).
String pyStrip(String s) {
  var start = 0, end = s.length;
  while (start < end && pyIsSpace(s.codeUnitAt(start))) {
    start++;
  }
  while (end > start && pyIsSpace(s.codeUnitAt(end - 1))) {
    end--;
  }
  return s.substring(start, end);
}

final RegExp _pyIntLiteral = RegExp(r'^[+-]?[0-9]+(_[0-9]+)*$');

/// Python `int(s)` for a string: surrounding whitespace, a sign and single
/// underscores between digits are allowed. Throws [FormatException] where
/// Python raises ValueError. (Non-ASCII decimal digits are not supported.)
int pyInt(String s) {
  final t = pyStrip(s);
  if (!_pyIntLiteral.hasMatch(t)) throw FormatException('invalid literal for int(): $s');
  return int.parse(t.replaceAll('_', ''));
}

/// Python `a // b` for ints (floors toward negative infinity).
int pyFloorDiv(int a, int b) {
  final q = a ~/ b;
  return (q * b != a && (a < 0) != (b < 0)) ? q - 1 : q;
}
