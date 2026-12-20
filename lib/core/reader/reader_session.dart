// I/O-free reader state: reading order, page index, and progression.
//
// port: ui/reader_logic.py

import '../util/py_compat.dart';
import '../util/url.dart';

const String kDefaultPageMime = 'image/jpeg';

/// Reading order entries from an OPDS/Readium manifest (`readingOrder`,
/// falling back to `spine`). Entries without an href are skipped.
List<Map<String, dynamic>> parseReadingOrder(Object? manifest) {
  if (manifest is! Map) return [];
  final ro = pyOr(pyOr(manifest['readingOrder'], manifest['spine']), const []);
  if (ro is! List) return [];
  return [
    for (final item in ro)
      if (item is Map<String, dynamic> && pyTruthy(item['href'])) item,
  ];
}

/// Resolves a possibly relative [href] against [baseUrl], treating the base
/// as a directory.
String resolveHref(String? baseUrl, String? href) {
  if (href == null || href.isEmpty) return '';
  if (href.startsWith('http://') || href.startsWith('https://')) return href;
  var base = baseUrl ?? '';
  while (base.endsWith('/')) {
    base = base.substring(0, base.length - 1);
  }
  return urljoin('$base/', href);
}

/// Best-effort MIME type for a reading order entry.
String guessMime(Object? item, {String defaultMime = kDefaultPageMime}) {
  if (item is! Map) return defaultMime;
  final mime = pyOr(pyOr(item['type'], item['mediaType']), defaultMime);
  if (mime is! String || mime.isEmpty) return defaultMime;
  return mime;
}

/// Clamps [idx] to `[0, total - 1]`; 0 when there are no pages.
int clampIndex(int idx, int total) {
  if (total <= 0 || idx < 0) return 0;
  if (idx >= total) return total - 1;
  return idx;
}

/// Python `float(v)` for progression values; 0.0 when not convertible.
double _toDouble(Object? v) {
  if (v is num) return v.toDouble();
  if (v is bool) return v ? 1.0 : 0.0;
  if (v is String) return double.tryParse(v.trim()) ?? 0.0;
  return 0.0;
}

/// Page index for a progression fraction (0..1): `int(progress * total)`,
/// clamped. NaN and non-numeric input count as 0.
int indexFromProgression(Object? progressPct, int total) {
  if (total <= 0) return 0;
  var pct = _toDouble(progressPct);
  if (pct.isNaN) pct = 0.0;
  final raw = pct * total;
  if (!raw.isFinite) return clampIndex(raw > 0 ? total : 0, total);
  return clampIndex(raw.truncate(), total);
}

/// UI-agnostic reader state machine.
class ReaderSession {
  final String baseUrl;
  final List<Map<String, dynamic>> readingOrder;
  int index;

  ReaderSession({required this.baseUrl, required this.readingOrder, this.index = 0});

  int get total => readingOrder.length;

  int setIndex(int idx) => index = clampIndex(idx, total);

  int setProgression(Object? progressPct) => index = indexFromProgression(progressPct, total);

  Map<String, dynamic>? currentItem() {
    if (total <= 0 || index < 0 || index >= total) return null;
    return readingOrder[index];
  }

  String currentHref() {
    final href = currentItem()?['href'];
    return href is String ? href : '';
  }

  String currentUrl() => resolveHref(baseUrl, currentHref());

  bool canNext() => total > 0 && index < total - 1;

  bool canPrev() => total > 0 && index > 0;

  int next() {
    if (canNext()) index++;
    return index;
  }

  int prev() {
    if (canPrev()) index--;
    return index;
  }

  int jump(int idx) => setIndex(idx);
}
