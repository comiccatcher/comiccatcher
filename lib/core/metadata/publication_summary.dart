// Mini-detail summary data for an OPDS publication.
//
// port: ui/components/mini_detail_popover.py (format_opds_publication)

import '../opds/models.dart';
import '../util/py_compat.dart';
import 'formatting.dart';

const String kOpds12Marker = 'opds1_2';
const String kHtmlMime = 'text/html';
const String kAcquisitionRelMarker = 'acquisition';

/// Credit roles shown in the mini-detail, in order, with their labels.
/// `writer` is not a declared OPDS field; some servers send it anyway and it
/// is read from the metadata's extra fields.
const List<(String, String)> _creditRoles = [
  ('author', ''), // label depends on OPDS version, see formatOpdsPublication
  ('writer', 'Writer'),
  ('penciler', 'Penciller'),
  ('artist', 'Artist'),
  ('inker', 'Inker'),
  ('colorist', 'Colorist'),
  ('letterer', 'Letterer'),
];

/// Contributors for a role key: a declared field, or a raw extra value.
Object? _contributorsFor(Metadata meta, String key) {
  for (final role in ContributorRole.values) {
    if (role.key == key) return meta[role];
  }
  return meta.extras[key];
}

/// Python: `", ".join(getattr(c, "name", str(c)) for c in contributors)`.
String _names(Object contributors) {
  if (contributors is List) {
    return contributors.map((c) => c is Contributor ? c.name : pyStr(c)).join(', ');
  }
  return pyStr(contributors);
}

/// Python `x in conformsTo` for a str (substring) or list (membership).
bool _conformsContains(Object? conformsTo, String marker) {
  if (conformsTo is String) return conformsTo.contains(marker);
  if (conformsTo is List) return conformsTo.contains(marker);
  return false;
}

/// [conformsTo] (a feed's or a publication's) marks OPDS 1.2: an Atom
/// feed converted by the 1.2 parser.
bool conformsToOpds12(Object? conformsTo) =>
    pyTruthy(conformsTo) && (_conformsContains(conformsTo, kOpds12Marker) || conformsTo == kOpds12Marker);

/// Mini-detail data for [pub]: credits, selective series line, publisher,
/// published date, summary, web links, page and byte counts.
Map<String, dynamic> formatOpdsPublication(Publication pub) {
  final meta = pub.metadata;
  if (meta == null) return {};

  // OPDS 1.2 feeds use Author as the primary credit.
  final conforms = meta.conformsTo;
  final isOpds12 = conformsToOpds12(conforms);

  final creds = <String>[];
  for (final (key, label) in _creditRoles) {
    final contributors = _contributorsFor(meta, key);
    if (!pyTruthy(contributors)) continue;
    final shown = key == 'author' ? (isOpds12 ? 'Author' : 'Writer') : label;
    creds.add('$shown: ${_names(contributors!)}');
  }

  String? seriesText;
  final bt = pyTruthy(meta.belongsTo) ? meta.belongsTo : pub.belongsTo;
  if (bt != null) {
    final series = bt.series ?? const [];
    final colls = bt.collection ?? const [];
    final coll = series.isNotEmpty ? series.first : (colls.isNotEmpty ? colls.first : null);
    if (coll != null) seriesText = selectiveSeriesText(meta.title, coll.name, coll.position);
  }

  final publishers = meta[ContributorRole.publisher];
  final publisher = pyTruthy(publishers) ? publishers!.map((c) => c.name).join(', ') : null;

  final date = parseOpdsDate(meta.published);

  final links = pub.links ?? const <Link>[];
  final webUrls = [
    for (final l in links)
      if (l.type == kHtmlMime && pyTruthy(l.href)) l.href!,
  ];

  Object? pages = meta.numberOfPages;
  final ro = pub.readingOrder;
  if (!pyTruthy(pages) && ro != null && ro.isNotEmpty) pages = ro.length;

  Object? bytes = meta.numberOfBytes;
  if (!pyTruthy(bytes)) {
    for (final l in links) {
      final rel = l.rel;
      if (!pyTruthy(rel)) continue;
      if (pyStr(rel).contains(kAcquisitionRelMarker) && pyTruthy(l.size)) {
        bytes = l.size;
        break;
      }
    }
  }

  return {
    'credits': creds.join('\n'),
    'publisher': publisher,
    // For the mini details: short month names.
    'published': formatPublicationDate(date.month, date.year, short: true),
    'summary': meta.description,
    'series': seriesText,
    'web': webUrls.isNotEmpty ? webUrls.join(', ') : null,
    'title': meta.title,
    'subtitle': meta.subtitle,
    'pages': pages,
    'bytes': bytes,
  };
}
