// Value coercion for parsing OPDS JSON, following pydantic v2 "lax" mode as
// used by the PyQt app's models.
//
// Where pydantic would reject a value (and so fail the whole feed), these are
// lenient instead: they return null or a best-effort value. On valid data the
// result matches pydantic exactly; that is what the parity tests check.

import '../util/py_compat.dart';

final RegExp _intString = RegExp(r'^\s*[+-]?\d+\s*$');

const Set<String> _trueStrings = {'1', 'on', 't', 'true', 'y', 'yes'};
const Set<String> _falseStrings = {'0', 'off', 'f', 'false', 'n', 'no'};

/// `Optional[str]`. Non-string scalars are stringified (pydantic would reject).
String? asStr(Object? v) {
  if (v == null || v is String) return v as String?;
  if (v is num || v is bool) return pyStr(v);
  return null;
}

/// `Optional[int]`: ints, integral floats, and integer strings.
int? asInt(Object? v) {
  if (v is int) return v;
  if (v is double) return (v.isFinite && v == v.truncateToDouble()) ? v.toInt() : null;
  if (v is String && _intString.hasMatch(v)) return int.parse(v.trim());
  return null;
}

/// `Optional[bool]`: bools, 0/1, and pydantic's accepted strings.
bool? asBool(Object? v) {
  if (v is bool) return v;
  if (v is int) return v == 1 ? true : (v == 0 ? false : null);
  if (v is String) {
    final s = v.trim().toLowerCase();
    if (_trueStrings.contains(s)) return true;
    if (_falseStrings.contains(s)) return false;
  }
  return null;
}

/// `Optional[Union[float, str]]` (series position): numbers become doubles,
/// strings are kept as strings.
Object? asFloatOrStr(Object? v) {
  if (v is bool) return v ? 1.0 : 0.0;
  if (v is num) return v.toDouble();
  if (v is String) return v;
  return null;
}

/// `Optional[Union[str, List[str]]]` (rel, language, conformsTo).
Object? asStrOrStrList(Object? v) {
  if (v is String) return v;
  if (v is List) return v.map(asStr).whereType<String>().toList();
  return asStr(v);
}

/// `Optional[Dict[str, Any]]`.
Map<String, dynamic>? asMap(Object? v) => v is Map ? Map<String, dynamic>.from(v) : null;

/// Parses `Optional[List[T]]` with [parse], skipping entries it rejects.
List<T>? asList<T>(Object? v, T? Function(Object? item) parse) {
  if (v is! List) return null;
  return v.map(parse).whereType<T>().toList();
}

/// The entries of [json] whose keys are not in [declared]: pydantic's
/// `extra='allow'` keeps them on the model and dumps them back out.
Map<String, dynamic> extrasOf(Map<String, dynamic> json, Set<String> declared) => {
      for (final e in json.entries)
        if (!declared.contains(e.key)) e.key: e.value,
    };
