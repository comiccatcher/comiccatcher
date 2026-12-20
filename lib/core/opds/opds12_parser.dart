// OPDS 1.2 (Atom + PSE) into the OPDS 2 model.
//
// port: api/opds12_parser.py (parse_opds12 and helpers)
//
// Python fetches OpenSearch description documents while parsing. Here the
// parser stays pure: call [opds12OsddUrls] first, fetch those documents, then
// pass them to [parseOpds12]. Missing or null documents count as failed
// fetches, which Python skips.
//
// The parser builds the same JSON the Python models dump and reads it with
// [OPDSFeed.fromJson], so normalisation (contributors, coercion) is shared
// with OPDS 2.
//
// XML is read with ElementTree semantics (see core/util/etree.dart).

import 'package:xml/xml.dart';

import '../util/etree.dart';
import '../util/py_compat.dart';
import '../util/url.dart';
import 'models.dart';
import 'opensearch.dart';

const String kOpds12Conformance = 'opds1_2';
const String kAtomEntryType = 'application/atom+xml;type=entry';
const String kDefaultFacetGroup = 'Options';

const String _nsThread = 'http://purl.org/syndication/thread/1.0';
const String _nsOpdsCatalog = 'http://opds-spec.org/2010/catalog';
const String _nsOpdsLegacy = 'http://opds-spec.org/';
const String _nsPse = 'http://vaemendis.net/opds-pse/ns';
const String _nsPseLegacy = 'http://vaemendis.net/opds-pse';

const String _relPseStream = 'http://vaemendis.net/opds-pse/stream';
const String _relAcquisitionPrefix = 'http://opds-spec.org/acquisition';
const String _relSort = 'http://opds-spec.org/sort';
const String _relFacet = 'http://opds-spec.org/facet';
const String _relShelf = 'http://vaemendis.net/opds-ps/shelf';
const Set<String> _paginationRels = {'next', 'previous', 'first', 'last'};
const Set<String> _entryNavRels = {'start', 'subsection', _relSort, _relFacet};
const Set<String> _navHrefRels = {'start', 'subsection', _relSort};

/// Width substituted into PSE page URL templates.
const String kPseDefaultWidth = '1600';

/// Kavita reading-progress icons stripped from titles.
const List<String> _kavitaIcons = ['⭘', '◔', '◑', '◐', '◕', '⬤'];

/// Query keys that make a same-path navigation entry a sort/filter option.
const List<String> _facetQueryKeys = ['orderBy', 'orderReverse', 'filter', 'facet'];

final RegExp _gutenbergMutilated = RegExp(r'https?:<a\s+href="(?://|https?://)');

// ---------------------------------------------------------------------------
// Parsing
// ---------------------------------------------------------------------------

String _cleanKavitaTitle(String? title) {
  if (title == null || title.isEmpty) return '';
  var t = title;
  for (final icon in _kavitaIcons) {
    t = t.replaceAll(icon, '');
  }
  return pyStrip(t);
}

bool _isInlineImage(String href) => href.startsWith('image/') || href.contains(';base64,');

String _asDataUri(String href) => href.startsWith('data:') ? href : 'data:$href';

Map<String, dynamic> _link({
  String? rel,
  String? href,
  String? type,
  String? title,
  Map<String, dynamic>? properties,
  int? size,
  bool? templated,
}) => {
  if (rel != null) 'rel': rel,
  if (href != null) 'href': href,
  if (type != null) 'type': type,
  if (title != null) 'title': title,
  if (properties != null) 'properties': properties,
  if (size != null) 'size': size,
  if (templated != null) 'templated': templated,
};

/// `{"count": n}` from a thread count attribute (Python raises on bad values).
Map<String, dynamic>? _threadProps(XmlElement e) {
  final count = etGetAttrib(e, 'count', _nsThread);
  return pyTruthy(count) ? {'count': pyInt(count!)} : null;
}

List<Map<String, dynamic>> _authors(XmlElement parent) => [
  for (final c in etChildren(parent))
    if (etLocal(c) == 'author')
      for (final n in etChildren(c))
        if (etLocal(n) == 'name' && pyTruthy(etText(n))) {'name': etText(n)},
];

/// OpenSearch description URLs [parseOpds12] will want for [xml].
List<String> opds12OsddUrls(String xml, String sourceUrl) {
  final root = etParse(xml);
  return [
    for (final c in etChildren(root))
      if (etLocal(c) == 'link' &&
          etGet(c, 'rel') == 'search' &&
          etGet(c, 'type') == kOpenSearchDescriptionType &&
          pyTruthy(etGet(c, 'href')))
        _resolveRootHref(etGet(c, 'href')!, sourceUrl),
  ];
}

String _resolveRootHref(String href, String sourceUrl) {
  if (href.startsWith('data:') || _isInlineImage(href)) return _asDataUri(href);
  return urljoin(sourceUrl, href);
}

/// Parses an OPDS 1.2 Atom feed fetched from [sourceUrl].
///
/// [osdd] holds the OpenSearch description documents listed by
/// [opds12OsddUrls] (null or absent = fetch failed). Throws
/// [FormatException] for malformed XML, as Python raises ValueError.
OPDSFeed parseOpds12(String xml, String sourceUrl, {Map<String, String?> osdd = const {}}) {
  final root = etParse(xml);

  final rootAuthors = _authors(root);
  final metadata = <String, dynamic>{
    'title': _cleanKavitaTitle(etGetText(root, 'title')),
    'subtitle': etGetText(root, 'subtitle'),
    'identifier': etGetText(root, 'id'),
    'author': rootAuthors.isNotEmpty ? rootAuthors : null,
    'conformsTo': [kOpds12Conformance],
  };

  final links = <Map<String, dynamic>>[];
  final publications = <Map<String, dynamic>>[];
  final navigation = <Map<String, dynamic>>[];
  final facetsRaw = <String, List<Map<String, dynamic>>>{};

  int? tryInt(String? s) {
    if (s == null) return null;
    try {
      return pyInt(s);
    } on FormatException {
      return null;
    }
  }

  for (final child in etChildren(root)) {
    final tag = etLocal(child);
    if (tag == 'totalResults') {
      final v = tryInt(etText(child));
      if (v != null) metadata['numberOfItems'] = v;
    } else if (tag == 'itemsPerPage') {
      final v = tryInt(etText(child));
      if (v != null) metadata['itemsPerPage'] = v;
    } else if (tag == 'startIndex') {
      final v = tryInt(etText(child));
      final ipp = metadata['itemsPerPage'] as int?;
      final divisor = (ipp == null || ipp == 0) ? 1 : ipp;
      if (v != null) metadata['currentPage'] = pyFloorDiv(v, divisor) + 1;
    } else if (tag == 'icon' || tag == 'logo') {
      final href = etText(child);
      if (pyTruthy(href)) {
        final resolved = _isInlineImage(href!) ? _asDataUri(href) : urljoin(sourceUrl, href);
        links.add(_link(rel: tag, href: resolved));
      }
    } else if (tag == 'link') {
      _rootLink(child, sourceUrl, osdd, links, facetsRaw);
    } else if (tag == 'entry') {
      _entry(child, sourceUrl, publications, navigation, facetsRaw);
    }
  }

  // De-duplicate navigation by (title, href).
  final seenNav = <String>{};
  final dedupedNav = [
    for (final n in navigation)
      if (seenNav.add('${n['title']}\u0000${n['href']}')) n,
  ];

  final facets = <Map<String, dynamic>>[];
  facetsRaw.forEach((groupName, groupLinks) {
    final seen = <String>{};
    facets.add({
      'metadata': {'title': groupName},
      'links': [
        for (final l in groupLinks)
          if (seen.add('${l['title']}\u0000${l['href']}')) l,
      ],
    });
  });

  return OPDSFeed.fromJson({
    'metadata': metadata,
    'links': links,
    if (publications.isNotEmpty) 'publications': publications,
    if (dedupedNav.isNotEmpty) 'navigation': dedupedNav,
    if (facets.isNotEmpty) 'facets': facets,
  });
}

void _rootLink(
  XmlElement child,
  String sourceUrl,
  Map<String, String?> osdd,
  List<Map<String, dynamic>> links,
  Map<String, List<Map<String, dynamic>>> facetsRaw,
) {
  final rel = etGet(child, 'rel');
  final rawHref = etGet(child, 'href');
  final type = etGet(child, 'type');
  final title = etGet(child, 'title');
  if (!pyTruthy(rel) || !pyTruthy(rawHref)) return;
  final href = _resolveRootHref(rawHref!, sourceUrl);
  final props = _threadProps(child);

  if (_paginationRels.contains(rel)) {
    links.add(_link(rel: rel, href: href, type: type, properties: props));
  } else if (rel == 'search' && type == kOpenSearchDescriptionType) {
    final doc = osdd[href];
    // Python resolves 1.2 templates against the feed URL, and keeps icons.
    if (doc != null) links.addAll(openSearchLinks(doc, sourceUrl, includeIcons: true).map((l) => l.toJson()));
  } else if (rel!.contains('facet')) {
    var group = etGetAttrib(child, 'facetGroup', _nsOpdsCatalog);
    if (!pyTruthy(group)) group = etGetAttrib(child, 'facetGroup', _nsOpdsLegacy);
    final groupName = pyTruthy(group) ? group! : kDefaultFacetGroup;
    var active = etGetAttrib(child, 'activeFacet', _nsOpdsCatalog) == 'true';
    if (!active) active = etGetAttrib(child, 'activeFacet', _nsOpdsLegacy) == 'true';
    final facetProps = <String, dynamic>{...?props};
    if (active) facetProps['active'] = true;
    facetsRaw
        .putIfAbsent(groupName, () => [])
        .add(_link(rel: rel, href: href, type: type, title: title, properties: facetProps.isEmpty ? null : facetProps));
  } else {
    links.add(_link(rel: rel, href: href, type: type, title: title, properties: props));
  }
}

String? _entrySummary(XmlElement entry) {
  for (final e in etChildren(entry)) {
    final tag = etLocal(e);
    if (tag != 'summary' && tag != 'content') continue;
    String? summary;
    if ((etGet(e, 'type') ?? 'text') == 'xhtml') {
      summary = pyStrip(etChildren(e).map(etSerializeHtml).join());
      if (summary.isEmpty) summary = etText(e);
    } else {
      summary = etText(e);
    }
    if (pyTruthy(summary)) {
      var s = pyStrip(summary!);
      // Repair protocol-relative and Gutenberg-style mutilated links.
      if (s.contains('//')) {
        s = s
            .replaceAll(_gutenbergMutilated, '<a href="https://')
            .replaceAll('href="//', 'href="https://')
            .replaceAll('>//', '>https://');
      }
      return s;
    }
  }
  return null;
}

void _entry(
  XmlElement child,
  String sourceUrl,
  List<Map<String, dynamic>> publications,
  List<Map<String, dynamic>> navigation,
  Map<String, List<Map<String, dynamic>>> facetsRaw,
) {
  var entryTitle = _cleanKavitaTitle(etGetText(child, 'title'));
  final entrySubtitle = etGetText(child, 'subtitle');
  var entryId = etGetText(child, 'id');
  if (pyTruthy(entryId)) entryId = urljoin(sourceUrl, entryId);

  final entrySummary = _entrySummary(child);

  final authors = <Map<String, dynamic>>[];
  final subjects = <String>[];
  String? language;
  final rights = etGetText(child, 'rights');
  String? publisher;
  String? issued;
  var pages = etGetText(child, 'numberOfPages') ?? etGetText(child, 'pages');
  var bytes = etGetText(child, 'numberOfBytes') ?? etGetText(child, 'size');

  // PSE page count element (Ubooquity).
  var entryPseCount = etGetText(child, 'count');
  if (!pyTruthy(entryPseCount)) {
    for (final e in etChildren(child)) {
      if (etLocal(e) == 'count' && etTag(e).contains('vaemendis')) {
        entryPseCount = etText(e);
        break;
      }
    }
  }

  for (final e in etChildren(child)) {
    switch (etLocal(e)) {
      case 'author':
        for (final n in etChildren(e)) {
          if (etLocal(n) == 'name' && pyTruthy(etText(n))) authors.add({'name': etText(n)});
        }
      case 'category':
        final term = etGet(e, 'term');
        final label = etGet(e, 'label');
        if (pyTruthy(label) || pyTruthy(term)) subjects.add(pyTruthy(label) ? label! : term!);
      case 'language':
        language = etText(e);
      case 'publisher' || 'Publisher':
        publisher = etText(e);
      case 'issued' || 'date' || 'issuedDate':
        issued = etText(e);
      case 'pages' || 'numberOfPages':
        pages = etText(e);
      case 'size' || 'numberOfBytes':
        bytes = etText(e);
    }
  }

  final published = etGetText(child, 'published');
  int? digitsOrNull(String? s) => (pyTruthy(s) && pyIsDigit(s!)) ? pyInt(s) : null;

  final meta = <String, dynamic>{
    'title': entryTitle,
    'subtitle': entrySubtitle,
    'identifier': entryId,
    'description': entrySummary,
    'published': pyTruthy(published) ? published : issued,
    'author': authors.isNotEmpty ? authors : null,
    'subject': subjects.isNotEmpty ? subjects : null,
    'language': language,
    'publisher': publisher,
    'conformsTo': [kOpds12Conformance],
    'numberOfPages': digitsOrNull(pages),
    'numberOfBytes': digitsOrNull(bytes),
  };
  if (pyTruthy(rights) && pyTruthy(meta['description'])) {
    meta['description'] = '${meta['description']} \n\nRights: $rights';
  }

  final entryLinks = <Map<String, dynamic>>[];
  final images = <Map<String, dynamic>>[];
  final readingOrder = <Map<String, dynamic>>[];
  var isAcquisition = false;
  var isNavigation = false;
  var hasSelf = false;
  final series = <Map<String, dynamic>>[];

  for (final e in etChildren(child)) {
    if (etLocal(e) != 'link') continue;
    final rel = etGet(e, 'rel') ?? '';
    var href = etGet(e, 'href');
    final type = etGet(e, 'type') ?? '';
    final title = etGet(e, 'title');
    final length = etGet(e, 'length');
    final size = (pyTruthy(length) && pyIsDigit(length!)) ? pyInt(length) : null;

    if (pyTruthy(href)) {
      href = urljoin(sourceUrl, href);
      // Ubooquity labels HTML reader URLs as images; use the page endpoint.
      if (href.contains('/opds/comicreader/') && (type.toLowerCase().contains('image') || rel == _relPseStream)) {
        href = href.replaceAll('/opds/comicreader/', '/pagereader/');
      }
    }
    final props = _threadProps(e);
    Map<String, dynamic> full() => _link(rel: rel, href: href, type: type, title: title, properties: props, size: size);

    if (rel == 'self') {
      hasSelf = true;
      entryLinks.add(full());
    } else if (rel.startsWith(_relAcquisitionPrefix) || rel == _relPseStream) {
      isAcquisition = true;
      entryLinks.add(full());

      var linkCount = etGetAttrib(e, 'count', _nsPse);
      if (!pyTruthy(linkCount)) linkCount = etGetAttrib(e, 'count', _nsPseLegacy);
      final pseCount = pyTruthy(linkCount) ? linkCount : entryPseCount;
      if (pyTruthy(pseCount)) {
        try {
          meta['numberOfPages'] = pyInt(pseCount!);
        } on FormatException {
          // Python ignores an invalid count here.
        }
      }
      if (pyTruthy(pseCount) && href != null && href.contains('{pageNumber}')) {
        try {
          final count = pyInt(pseCount!);
          for (var i = 0; i < count; i++) {
            final pageHref = href
                .replaceAll('{pageNumber}', '$i')
                .replaceAll('{maxWidth}', kPseDefaultWidth)
                .replaceAll('{width}', kPseDefaultWidth);
            readingOrder.add(_link(href: pageHref, type: type));
          }
        } on FormatException {
          // Invalid PSE count: no reading order.
        }
      }
    } else if (rel.contains('image') || rel.contains('thumbnail')) {
      images.add(_link(rel: rel, href: href, type: type, size: size));
    } else if (_entryNavRels.contains(rel) || rel.contains('/sort/')) {
      isNavigation = true;
      entryLinks.add(full());
    } else if (rel == _relShelf || rel == 'collection') {
      // Series backlink (Kavita).
      var seriesName = title;
      if (seriesName != null && seriesName.startsWith('Series: ')) seriesName = seriesName.replaceAll('Series: ', '');
      if (pyTruthy(seriesName)) {
        series.add({
          'name': seriesName,
          'links': [_link(rel: 'subsection', href: href, type: type)],
        });
      }
    } else {
      entryLinks.add(full());
    }
  }

  // Ensure a self link for a stable ID and navigation.
  if (!hasSelf) {
    String? selfCandidate;
    for (final l in entryLinks) {
      if (l['rel'] == 'alternate') {
        selfCandidate = l['href'] as String?;
        break;
      }
    }
    if (selfCandidate == null && pyTruthy(entryId) && (entryId!.startsWith('http') || entryId.contains('/'))) {
      selfCandidate = entryId;
    }
    if (selfCandidate != null) entryLinks.add(_link(rel: 'self', href: selfCandidate, type: kAtomEntryType));
  }

  if (isAcquisition || readingOrder.isNotEmpty) {
    publications.add({
      'metadata': meta,
      'links': entryLinks,
      'images': images,
      if (readingOrder.isNotEmpty) 'readingOrder': readingOrder,
      if (series.isNotEmpty) 'belongsTo': {'series': series},
    });
    return;
  }
  if (!isNavigation && entryLinks.isEmpty) return;

  String? navHref;
  String? navType;
  for (final l in entryLinks) {
    final rel = l['rel'] as String? ?? '';
    if (_navHrefRels.contains(rel) || rel.contains('/sort/')) {
      navHref = l['href'] as String?;
      navType = l['type'] as String?;
      break;
    }
  }
  if (!pyTruthy(navHref)) {
    for (final l in entryLinks) {
      final rel = (l['rel'] as String? ?? '').toLowerCase();
      if (rel.isNotEmpty && !rel.contains('image') && !rel.contains('thumbnail')) {
        navHref = l['href'] as String?;
        navType = l['type'] as String?;
        break;
      }
    }
  }
  if (!pyTruthy(navHref)) return;

  // Navigation entries that are really sort/filter toggles (Codex and others).
  var isFakeFacet = false;
  var facetGroup = kDefaultFacetGroup;
  if (entryTitle.startsWith('➠') || entryTitle.contains('Order By')) {
    isFakeFacet = true;
    facetGroup = 'Order By';
    entryTitle = pyStrip(entryTitle.replaceAll('➠', ''));
  } else if (entryTitle.startsWith('⇕') || entryTitle.contains('Order ')) {
    isFakeFacet = true;
    facetGroup = 'Direction';
    entryTitle = pyStrip(entryTitle.replaceAll('⇕', ''));
  } else if (entryTitle.startsWith('⌗')) {
    isFakeFacet = true;
    facetGroup = 'Filter';
    entryTitle = pyStrip(entryTitle.replaceAll('⌗', ''));
  }

  final navParams = parseQs(urlparseQuery(navHref!));
  // A same-path link that only changes sort/filter parameters.
  if (!isFakeFacet && urlparsePath(sourceUrl) == urlparsePath(navHref)) {
    if (_facetQueryKeys.any(navParams.containsKey)) {
      isFakeFacet = true;
      if (navParams.containsKey('orderBy')) {
        facetGroup = 'Order By';
      } else if (navParams.containsKey('orderReverse')) {
        facetGroup = 'Direction';
      }
    }
  }

  if (isFakeFacet) {
    // Active when every parameter of the link matches the current URL.
    final sourceParams = parseQs(urlparseQuery(sourceUrl));
    var matches = 0;
    navParams.forEach((k, v) {
      final s = sourceParams[k];
      if (s != null && _listEquals(s, v)) matches++;
    });
    final active = navParams.isNotEmpty && matches == navParams.length;
    facetsRaw
        .putIfAbsent(facetGroup, () => [])
        .add(
          _link(
            rel: 'facet',
            href: navHref,
            type: navType,
            title: entryTitle,
            properties: active ? {'active': true} : null,
          ),
        );
  } else if (entryTitle.startsWith('⌂') || entryTitle.toLowerCase() == 'start of catalog') {
    // Redundant "Home" entry.
  } else {
    navigation.add(
      _link(
        rel: 'subsection',
        href: navHref,
        type: navType,
        title: entryTitle,
        properties: {'identifier': entryId, if (images.isNotEmpty) 'thumbnail': images.first['href']},
      ),
    );
  }
}

bool _listEquals(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
