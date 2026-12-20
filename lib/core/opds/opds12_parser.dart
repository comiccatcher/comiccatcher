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
// XML is read with ElementTree semantics: `.text` is the text before the
// first child element, comments are ignored, and line endings are
// normalised. Known differences: Python rejects undefined entities and
// unbound prefixes, which are accepted here; attribute-value whitespace is
// not normalised.

import 'package:xml/xml.dart';

import '../util/py_compat.dart';
import '../util/url.dart';
import 'models.dart';

const String kOpds12Conformance = 'opds1_2';
const String kOpenSearchDescriptionType = 'application/opensearchdescription+xml';
const String kAtomEntryType = 'application/atom+xml;type=entry';
const String kDefaultSearchType = 'application/atom+xml';
const String kDefaultFacetGroup = 'Options';

const String _nsThread = 'http://purl.org/syndication/thread/1.0';
const String _nsOpdsCatalog = 'http://opds-spec.org/2010/catalog';
const String _nsOpdsLegacy = 'http://opds-spec.org/';
const String _nsPse = 'http://vaemendis.net/opds-pse/ns';
const String _nsPseLegacy = 'http://vaemendis.net/opds-pse';
const String _nsXml = 'http://www.w3.org/XML/1998/namespace';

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

/// Python `xml.etree.ElementTree.HTML_EMPTY`.
const Set<String> _htmlEmpty = {
  'area', 'base', 'basefont', 'br', 'col', 'embed', 'frame', 'hr', 'img', 'input', 'isindex', 'link', 'meta',
  'param', 'source', 'track', 'wbr',
};

/// Python `xml.etree.ElementTree._namespace_map` (well-known prefixes).
const Map<String, String> _wellKnownPrefixes = {
  _nsXml: 'xml',
  'http://www.w3.org/1999/xhtml': 'html',
  'http://www.w3.org/1999/02/22-rdf-syntax-ns#': 'rdf',
  'http://schemas.xmlsoap.org/wsdl/': 'wsdl',
  'http://www.w3.org/2001/XMLSchema': 'xs',
  'http://www.w3.org/2001/XMLSchema-instance': 'xsi',
  'http://purl.org/dc/elements/1.1/': 'dc',
};

final RegExp _gutenbergMutilated = RegExp(r'https?:<a\s+href="(?://|https?://)');

// ---------------------------------------------------------------------------
// ElementTree-style XML access
// ---------------------------------------------------------------------------

XmlElement _parseRoot(String text) {
  // XML end-of-line handling, as expat does before ElementTree sees text.
  final normalised = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  try {
    return XmlDocument.parse(normalised, entityMapping: const XmlDefaultEntityMapping.xml()).rootElement;
  } on XmlException catch (e) {
    throw FormatException('Failed to parse OPDS 1.2 XML: $e');
  } on StateError catch (e) {
    throw FormatException('Failed to parse OPDS 1.2 XML: $e');
  }
}

/// Namespace URI bound to [prefix] (null = default namespace) at [node].
String? _lookupNamespace(XmlNode? node, String? prefix) {
  final declName = prefix == null ? 'xmlns' : 'xmlns:$prefix';
  for (var n = node; n != null; n = n.parent) {
    if (n is XmlElement) {
      for (final a in n.attributes) {
        if (a.name.qualified == declName) return a.value.isEmpty ? null : a.value;
      }
    }
  }
  if (prefix == 'xml') return _nsXml;
  return null;
}

String? _elementNs(XmlElement e) => _lookupNamespace(e, e.name.prefix);

/// ElementTree's tag: `{uri}local` or `local`.
String _etTag(XmlElement e) {
  final ns = _elementNs(e);
  return ns == null ? e.name.local : '{$ns}${e.name.local}';
}

bool _isNsDecl(XmlAttribute a) => a.name.qualified == 'xmlns' || a.name.prefix == 'xmlns';

String? _attrNs(XmlAttribute a) => a.name.prefix == null ? null : _lookupNamespace(a.parent, a.name.prefix);

/// Python `elem.get(name)`: an attribute without a namespace.
String? _get(XmlElement e, String name) {
  for (final a in e.attributes) {
    if (a.name.prefix == null && a.name.local == name) return a.value;
  }
  return null;
}

/// Python `_get_attrib(elem, name, ns_uri)`: namespaced first, then plain.
String? _getAttrib(XmlElement e, String name, String nsUri) {
  for (final a in e.attributes) {
    if (_isNsDecl(a) || a.name.prefix == null) continue;
    if (a.name.local == name && _attrNs(a) == nsUri) return a.value;
  }
  return _get(e, name);
}

Iterable<XmlElement> _children(XmlElement e) => e.children.whereType<XmlElement>();

String _local(XmlElement e) => e.name.local;

/// Text content of consecutive text/CDATA nodes, skipping comments and
/// processing instructions; null when empty (ElementTree `.text`/`.tail`).
String? _collectText(Iterable<XmlNode> nodes) {
  final buf = StringBuffer();
  for (final n in nodes) {
    if (n is XmlElement) break;
    if (n is XmlText || n is XmlCDATA) buf.write(n.value);
  }
  return buf.isEmpty ? null : buf.toString();
}

/// ElementTree `elem.text`.
String? _text(XmlElement e) => _collectText(e.children);

/// ElementTree `elem.tail`.
String? _tail(XmlElement e) {
  final siblings = e.parent?.children;
  if (siblings == null) return null;
  return _collectText(siblings.skip(siblings.indexOf(e) + 1));
}

/// Python `_get_text(elem, tag)`: text of the first child with that local name.
String? _getText(XmlElement e, String tag) {
  for (final c in _children(e)) {
    if (_local(c) == tag) return _text(c);
  }
  return null;
}

// ---------------------------------------------------------------------------
// ElementTree HTML serialisation (tostring(..., method="html")) of an XHTML
// node whose tags have had their namespaces stripped.
// ---------------------------------------------------------------------------

String _escapeCdata(String s) => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');

String _escapeAttribHtml(String s) => s.replaceAll('&', '&amp;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');

String _serializeHtml(XmlElement root) {
  // Prefixes for namespaced attributes, numbered as ElementTree does.
  final prefixes = <String, String>{};
  String qname(XmlAttribute a) {
    final ns = _attrNs(a);
    if (ns == null) return a.name.local;
    final known = _wellKnownPrefixes[ns];
    final prefix = prefixes[ns] ?? known ?? 'ns${prefixes.length}';
    if (prefix != 'xml') prefixes[ns] = prefix;
    return '$prefix:${a.name.local}';
  }

  final elements = [root, ...root.descendants.whereType<XmlElement>()];
  final attrNames = <XmlAttribute, String>{};
  for (final e in elements) {
    for (final a in e.attributes) {
      if (!_isNsDecl(a)) attrNames[a] = qname(a);
    }
  }

  final out = StringBuffer();
  void write(XmlElement e, bool top) {
    final tag = _local(e);
    out.write('<$tag');
    if (top) {
      final decls = prefixes.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
      for (final d in decls) {
        out.write(' xmlns:${d.value}="${_escapeAttribHtml(d.key)}"');
      }
    }
    for (final a in e.attributes) {
      if (_isNsDecl(a)) continue;
      out.write(' ${attrNames[a]}="${_escapeAttribHtml(a.value)}"');
    }
    out.write('>');
    final ltag = tag.toLowerCase();
    final text = _text(e);
    if (text != null) out.write(ltag == 'script' || ltag == 'style' ? text : _escapeCdata(text));
    for (final c in _children(e)) {
      write(c, false);
    }
    if (!_htmlEmpty.contains(ltag)) out.write('</$tag>');
    final tail = _tail(e);
    if (tail != null) out.write(_escapeCdata(tail));
  }

  write(root, true);
  return out.toString();
}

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
}) =>
    {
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
  final count = _getAttrib(e, 'count', _nsThread);
  return pyTruthy(count) ? {'count': pyInt(count!)} : null;
}

List<Map<String, dynamic>> _authors(XmlElement parent) => [
      for (final c in _children(parent))
        if (_local(c) == 'author')
          for (final n in _children(c))
            if (_local(n) == 'name' && pyTruthy(_text(n))) {'name': _text(n)},
    ];

/// OpenSearch description URLs [parseOpds12] will want for [xml].
List<String> opds12OsddUrls(String xml, String sourceUrl) {
  final root = _parseRoot(xml);
  return [
    for (final c in _children(root))
      if (_local(c) == 'link' &&
          _get(c, 'rel') == 'search' &&
          _get(c, 'type') == kOpenSearchDescriptionType &&
          pyTruthy(_get(c, 'href')))
        _resolveRootHref(_get(c, 'href')!, sourceUrl),
  ];
}

String _resolveRootHref(String href, String sourceUrl) {
  if (href.startsWith('data:') || _isInlineImage(href)) return _asDataUri(href);
  return urljoin(sourceUrl, href);
}

/// Links from an OpenSearch description document, or none if it fails to parse.
List<Map<String, dynamic>> _osddLinks(String text, String sourceUrl) {
  // Workaround for unescaped ampersands in search templates.
  final fixed = text.replaceAll('&', '&amp;').replaceAll('&amp;amp;', '&amp;');
  final XmlElement root;
  try {
    root = _parseRoot(fixed);
  } on FormatException {
    return const [];
  }
  final links = <Map<String, dynamic>>[];
  for (final c in _children(root)) {
    final tag = _local(c);
    if (tag == 'Url') {
      final template = _get(c, 'template');
      if (pyTruthy(template)) {
        links.add(_link(
          rel: 'search',
          href: urljoin(sourceUrl, template),
          type: pyTruthy(_get(c, 'type')) ? _get(c, 'type') : kDefaultSearchType,
          templated: true,
        ));
      }
    } else if (tag == 'Image') {
      final href = _text(c);
      if (pyTruthy(href)) links.add(_link(rel: 'icon', href: urljoin(sourceUrl, href), type: _get(c, 'type')));
    }
  }
  return links;
}

/// Parses an OPDS 1.2 Atom feed fetched from [sourceUrl].
///
/// [osdd] holds the OpenSearch description documents listed by
/// [opds12OsddUrls] (null or absent = fetch failed). Throws
/// [FormatException] for malformed XML, as Python raises ValueError.
OPDSFeed parseOpds12(String xml, String sourceUrl, {Map<String, String?> osdd = const {}}) {
  final root = _parseRoot(xml);

  final rootAuthors = _authors(root);
  final metadata = <String, dynamic>{
    'title': _cleanKavitaTitle(_getText(root, 'title')),
    'subtitle': _getText(root, 'subtitle'),
    'identifier': _getText(root, 'id'),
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

  for (final child in _children(root)) {
    final tag = _local(child);
    if (tag == 'totalResults') {
      final v = tryInt(_text(child));
      if (v != null) metadata['numberOfItems'] = v;
    } else if (tag == 'itemsPerPage') {
      final v = tryInt(_text(child));
      if (v != null) metadata['itemsPerPage'] = v;
    } else if (tag == 'startIndex') {
      final v = tryInt(_text(child));
      final ipp = metadata['itemsPerPage'] as int?;
      final divisor = (ipp == null || ipp == 0) ? 1 : ipp;
      if (v != null) metadata['currentPage'] = pyFloorDiv(v, divisor) + 1;
    } else if (tag == 'icon' || tag == 'logo') {
      final href = _text(child);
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
  final rel = _get(child, 'rel');
  final rawHref = _get(child, 'href');
  final type = _get(child, 'type');
  final title = _get(child, 'title');
  if (!pyTruthy(rel) || !pyTruthy(rawHref)) return;
  final href = _resolveRootHref(rawHref!, sourceUrl);
  final props = _threadProps(child);

  if (_paginationRels.contains(rel)) {
    links.add(_link(rel: rel, href: href, type: type, properties: props));
  } else if (rel == 'search' && type == kOpenSearchDescriptionType) {
    final doc = osdd[href];
    if (doc != null) links.addAll(_osddLinks(doc, sourceUrl));
  } else if (rel!.contains('facet')) {
    var group = _getAttrib(child, 'facetGroup', _nsOpdsCatalog);
    if (!pyTruthy(group)) group = _getAttrib(child, 'facetGroup', _nsOpdsLegacy);
    final groupName = pyTruthy(group) ? group! : kDefaultFacetGroup;
    var active = _getAttrib(child, 'activeFacet', _nsOpdsCatalog) == 'true';
    if (!active) active = _getAttrib(child, 'activeFacet', _nsOpdsLegacy) == 'true';
    final facetProps = <String, dynamic>{...?props};
    if (active) facetProps['active'] = true;
    facetsRaw.putIfAbsent(groupName, () => []).add(
        _link(rel: rel, href: href, type: type, title: title, properties: facetProps.isEmpty ? null : facetProps));
  } else {
    links.add(_link(rel: rel, href: href, type: type, title: title, properties: props));
  }
}

String? _entrySummary(XmlElement entry) {
  for (final e in _children(entry)) {
    final tag = _local(e);
    if (tag != 'summary' && tag != 'content') continue;
    String? summary;
    if ((_get(e, 'type') ?? 'text') == 'xhtml') {
      summary = pyStrip(_children(e).map(_serializeHtml).join());
      if (summary.isEmpty) summary = _text(e);
    } else {
      summary = _text(e);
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
  var entryTitle = _cleanKavitaTitle(_getText(child, 'title'));
  final entrySubtitle = _getText(child, 'subtitle');
  var entryId = _getText(child, 'id');
  if (pyTruthy(entryId)) entryId = urljoin(sourceUrl, entryId);

  final entrySummary = _entrySummary(child);

  final authors = <Map<String, dynamic>>[];
  final subjects = <String>[];
  String? language;
  final rights = _getText(child, 'rights');
  String? publisher;
  String? issued;
  var pages = _getText(child, 'numberOfPages') ?? _getText(child, 'pages');
  var bytes = _getText(child, 'numberOfBytes') ?? _getText(child, 'size');

  // PSE page count element (Ubooquity).
  var entryPseCount = _getText(child, 'count');
  if (!pyTruthy(entryPseCount)) {
    for (final e in _children(child)) {
      if (_local(e) == 'count' && _etTag(e).contains('vaemendis')) {
        entryPseCount = _text(e);
        break;
      }
    }
  }

  for (final e in _children(child)) {
    switch (_local(e)) {
      case 'author':
        for (final n in _children(e)) {
          if (_local(n) == 'name' && pyTruthy(_text(n))) authors.add({'name': _text(n)});
        }
      case 'category':
        final term = _get(e, 'term');
        final label = _get(e, 'label');
        if (pyTruthy(label) || pyTruthy(term)) subjects.add(pyTruthy(label) ? label! : term!);
      case 'language':
        language = _text(e);
      case 'publisher' || 'Publisher':
        publisher = _text(e);
      case 'issued' || 'date' || 'issuedDate':
        issued = _text(e);
      case 'pages' || 'numberOfPages':
        pages = _text(e);
      case 'size' || 'numberOfBytes':
        bytes = _text(e);
    }
  }

  final published = _getText(child, 'published');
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

  for (final e in _children(child)) {
    if (_local(e) != 'link') continue;
    final rel = _get(e, 'rel') ?? '';
    var href = _get(e, 'href');
    final type = _get(e, 'type') ?? '';
    final title = _get(e, 'title');
    final length = _get(e, 'length');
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

      var linkCount = _getAttrib(e, 'count', _nsPse);
      if (!pyTruthy(linkCount)) linkCount = _getAttrib(e, 'count', _nsPseLegacy);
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
    facetsRaw.putIfAbsent(facetGroup, () => []).add(_link(
          rel: 'facet',
          href: navHref,
          type: navType,
          title: entryTitle,
          properties: active ? {'active': true} : null,
        ));
  } else if (entryTitle.startsWith('⌂') || entryTitle.toLowerCase() == 'start of catalog') {
    // Redundant "Home" entry.
  } else {
    navigation.add(_link(
      rel: 'subsection',
      href: navHref,
      type: navType,
      title: entryTitle,
      properties: {
        'identifier': entryId,
        if (images.isNotEmpty) 'thumbnail': images.first['href'],
      },
    ));
  }
}

bool _listEquals(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
