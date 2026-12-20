// OpenSearch description documents: search templates (and icons) linked
// from OPDS feeds.
//
// port: api/opds12_parser.py (OSDD branch of parse_opds12)
// port: api/opds_v2.py (OPDS2Client._fetch_feed OSDD resolution)
//
// Fetching is the data layer's job; these functions say which documents to
// fetch and turn fetched documents into links.

import 'package:xml/xml.dart';

import '../util/etree.dart';
import '../util/py_compat.dart';
import '../util/url.dart';
import 'models.dart';

const String kOpenSearchDescriptionType = 'application/opensearchdescription+xml';
const String kOsddAccept = 'application/xml, text/xml, */*';
const String kDefaultSearchType = 'application/atom+xml';
const String kSearchRel = 'search';
const String kIconRel = 'icon';

/// Search template links (and, with [includeIcons], icon links) from an
/// OpenSearch description document, resolved against [baseUrl]. Returns
/// none if the document does not parse.
List<Link> openSearchLinks(String text, String baseUrl, {bool includeIcons = false}) {
  // Workaround for unescaped ampersands in search templates.
  final fixed = text.replaceAll('&', '&amp;').replaceAll('&amp;amp;', '&amp;');
  final XmlElement root;
  try {
    root = etParse(fixed);
  } on FormatException {
    return const [];
  }
  final links = <Link>[];
  for (final c in etChildren(root)) {
    final tag = etLocal(c);
    if (tag == 'Url') {
      final template = etGet(c, 'template');
      if (pyTruthy(template)) {
        final type = etGet(c, 'type');
        links.add(Link(
          rel: kSearchRel,
          href: urljoin(baseUrl, template),
          type: pyTruthy(type) ? type : kDefaultSearchType,
          templated: true,
        ));
      }
    } else if (includeIcons && tag == 'Image') {
      final href = etText(c);
      if (pyTruthy(href)) links.add(Link(rel: kIconRel, href: urljoin(baseUrl, href), type: etGet(c, 'type')));
    }
  }
  return links;
}

/// OpenSearch description URLs an OPDS 2 feed links to, resolved against
/// the feed's [url].
List<String> opds2OsddUrls(OPDSFeed feed, String url) => [
      for (final l in feed.links)
        if (l.hasRel(kSearchRel) && l.type == kOpenSearchDescriptionType && pyTruthy(l.href)) urljoin(url, l.href),
    ];

/// [feed] with the search templates from its fetched OpenSearch documents
/// appended. [osdd] maps each URL from [opds2OsddUrls] to its text (null =
/// fetch failed). Templates resolve against the document's own URL.
OPDSFeed withOpds2SearchTemplates(OPDSFeed feed, Map<String, String?> osdd) {
  final extra = <Link>[];
  osdd.forEach((url, text) {
    if (text != null) extra.addAll(openSearchLinks(text, url));
  });
  return extra.isEmpty ? feed : feed.copyWithLinks([...feed.links, ...extra]);
}
