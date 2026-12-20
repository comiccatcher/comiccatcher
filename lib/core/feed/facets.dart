// Facet choices for a feed page: groups of links that re-load the feed
// filtered or sorted.
//
// port: ui/views/feed_browser.py (_update_facets)
// v2 additions: the active option is marked (OPDS 2: rel "self"; OPDS 1.2:
// activeFacet, parsed into properties.active) and per-option counts are
// kept (numberOfItems, or 1.2 thr:count). Python shows neither.

import '../opds/models.dart';
import '../util/py_compat.dart';
import '../util/url.dart';
import 'feed_page.dart';

/// Python's fallback titles.
const String kFacetGroupTitleFallback = 'Filters';
const String kFacetDictTitleFallback = 'Filter';
const String kFacetOptionTitleFallback = 'Untitled';

class FacetOption {
  final String title;
  final String url;
  final bool active;
  final int? count;
  const FacetOption({required this.title, required this.url, this.active = false, this.count});

  @override
  String toString() => 'FacetOption($title, $url${active ? ', active' : ''}${count != null ? ', $count' : ''})';
}

class FacetGroup {
  final String title;
  final List<FacetOption> options;
  const FacetGroup(this.title, this.options);

  /// The breadcrumb title Python gives a facet navigation: "Group:Option".
  String navigationTitle(FacetOption o) => '$title:${o.title}';
}

bool _isActive(Object? rel, Map<String, dynamic>? props) {
  if (props?['active'] == true) return true;
  return switch (rel) {
    String r => r == 'self',
    List l => l.contains('self'),
    _ => false,
  };
}

/// OPDS 2 `numberOfItems`; OPDS 1.2 `thr:count` (parsed as `count`).
int? _count(Map<String, dynamic>? props) {
  final n = props?['numberOfItems'] ?? props?['count'];
  return n is int ? n : null;
}

/// Facet groups of [page], with hrefs resolved against [baseUrl] (the URL
/// the page was loaded from). Groups without usable links are dropped.
List<FacetGroup> facetGroupsOf(FeedPage page, String baseUrl) {
  final out = <FacetGroup>[];
  for (final facet in page.facets) {
    if (facet is Group) {
      final title = pyTruthy(facet.metadata.title) ? facet.metadata.title! : kFacetGroupTitleFallback;
      final links = pyTruthy(facet.navigation) ? facet.navigation! : (facet.links ?? const <Link>[]);
      final options = [
        for (final l in links)
          if (l.href != null)
            FacetOption(
              title: pyTruthy(l.title) ? l.title! : kFacetOptionTitleFallback,
              url: urljoin(baseUrl, l.href),
              active: _isActive(l.rel, l.properties),
              count: _count(l.properties),
            ),
      ];
      if (options.isNotEmpty) out.add(FacetGroup(title, options));
    } else if (facet is Map) {
      final meta = facet['metadata'];
      final rawTitle = meta is Map ? meta['title'] : facet['title'];
      final title = rawTitle is String && rawTitle.isNotEmpty ? rawTitle : kFacetDictTitleFallback;
      final links = facet['links'];
      final options = <FacetOption>[
        if (links is List)
          for (final l in links.whereType<Map>())
            if (l['href'] is String && pyTruthy(l['href']))
              FacetOption(
                title: l['title'] is String && pyTruthy(l['title']) ? l['title'] as String : kFacetOptionTitleFallback,
                url: urljoin(baseUrl, l['href'] as String),
                active: _isActive(l['rel'], l['properties'] is Map ? Map<String, dynamic>.from(l['properties'] as Map) : null),
                count: _count(l['properties'] is Map ? Map<String, dynamic>.from(l['properties'] as Map) : null),
              ),
      ];
      if (options.isNotEmpty) out.add(FacetGroup(title, options));
    }
  }
  return out;
}
