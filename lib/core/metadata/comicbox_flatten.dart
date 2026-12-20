// Flattening of comicbox metadata into the flat fields the UI and library
// database use.
//
// port: ui/local_comicbox.py (_inner, _get, _names_for_role, flatten_comicbox)

import '../util/py_compat.dart';

/// Status key set on flattened results (passthrough errors, or "empty").
const String kComicboxStatusKey = '_comicbox_status';
const String kComicboxErrorKey = '_comicbox_error';
const String kComicboxStatusEmpty = 'empty';

/// comicbox credit role names, mapped to their flat field names.
const Map<String, String> kCreditRoleFields = {
  'Writer': 'writer',
  'Penciller': 'penciller',
  'Inker': 'inker',
  'Colorist': 'colorist',
  'Letterer': 'letterer',
  'Editor': 'editor',
  'CoverArtist': 'cover_artist',
};

/// comicbox returns `{"comicbox": {...}}`; older shapes are unwrapped.
Map<String, dynamic> _inner(Map<String, dynamic> d) {
  final inner = d['comicbox'];
  return inner is Map<String, dynamic> ? inner : d;
}

/// Nested lookup returning null as soon as a level is not a map.
Object? _get(Object? d, List<String> keys) {
  Object? cur = d;
  for (final k in keys) {
    if (cur is! Map) return null;
    cur = cur[k];
  }
  return cur;
}

/// Names of credited people holding [role]. Credits look like
/// `{"Alan Moore": {"roles": {"Writer": {...}}}}`.
List<String> namesForRole(Object? credits, String role) {
  final out = <String>[];
  if (credits is! Map) return out;
  credits.forEach((name, info) {
    if (info is! Map) return;
    final roles = info['roles'];
    if (roles is Map && roles.containsKey(role)) out.add(pyStr(name));
  });
  return out;
}

/// Joins a list/set or map keys with ", ", as Python does for summary/genres.
String? _joinCollection(Object? v) {
  if (v is Iterable) return v.map(pyStr).join(', ');
  if (v is Map) return v.keys.map(pyStr).join(', ');
  return null;
}

/// Python: `v not in (None, "", [], {})`.
bool _isPresent(Object? v) {
  if (v == null) return false;
  if (v is String) return v.isNotEmpty;
  if (v is List) return v.isNotEmpty;
  if (v is Map) return v.isNotEmpty;
  return true;
}

/// Convert comicbox output into the flat fields the UI expects. Values keep
/// their source types (e.g. `year` may be an int), matching Python.
Map<String, dynamic> flattenComicbox(Object? d) {
  if (d is! Map<String, dynamic>) return {};
  final status = d[kComicboxStatusKey];
  if (pyTruthy(status)) {
    return {kComicboxStatusKey: status, kComicboxErrorKey: d[kComicboxErrorKey]};
  }

  final inner = _inner(d);
  final flat = <String, dynamic>{};

  flat['title'] = _get(inner, ['title']);
  flat['series'] = _get(inner, ['series', 'name']);
  flat['issue'] = pyOr(_get(inner, ['issue', 'name']), _get(inner, ['issue', 'number']));
  flat['volume'] = pyOr(_get(inner, ['volume', 'number']), _get(inner, ['volume']));
  flat['year'] = pyOr(_get(inner, ['date', 'year']), _get(inner, ['date', 'cover_date']));
  flat['month'] = _get(inner, ['date', 'month']);
  flat['publisher'] = _get(inner, ['publisher', 'name']);

  final summary = _get(inner, ['summary']);
  flat['summary'] = _joinCollection(summary) ?? summary;

  flat['page_count'] = _get(inner, ['page_count']);
  flat['manga'] = _get(inner, ['manga']);
  flat['notes'] = _get(inner, ['notes']);
  flat['imprint'] = pyOr(_get(inner, ['imprint', 'name']), _get(inner, ['imprint']));

  final genres = _get(inner, ['genres']);
  flat['genre'] = _joinCollection(genres) ?? (pyTruthy(genres) ? pyStr(genres) : '');

  final webUrls = <String>[];
  final web = _get(inner, ['web']);
  if (web is List) {
    webUrls.addAll(web.where(pyTruthy).map(pyStr));
  } else if (pyTruthy(web)) {
    webUrls.add(pyStr(web));
  }
  final identifiers = _get(inner, ['identifiers']);
  if (identifiers is Map) {
    for (final info in identifiers.values) {
      if (info is Map) {
        final u = info['url'];
        if (pyTruthy(u)) webUrls.add(pyStr(u));
      }
    }
  }
  // De-duplicate preserving first-seen order (LinkedHashSet).
  flat['web'] = webUrls.toSet().join(', ');

  final credits = _get(inner, ['credits']);
  kCreditRoleFields.forEach((role, field) {
    flat[field] = namesForRole(credits, role).join(', ');
  });

  final hasAny = flat.entries.any((e) => !e.key.startsWith('_') && _isPresent(e.value));
  if (!hasAny) flat[kComicboxStatusKey] = kComicboxStatusEmpty;
  return flat;
}
