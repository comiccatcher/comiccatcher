// Turns a raw OPDS feed into the unified FeedPage model.
//
// port: api/feed_reconciler.py (FeedReconciler)
//
// Ported rule for rule, including heuristics that look odd in isolation
// (e.g. group publications ignore allow_non_comics), so output matches the
// Python app exactly. Behaviour changes belong in a deliberate follow-up,
// with the golden fixtures regenerated.

import '../metadata/publication_summary.dart' show conformsToOpds12;
import '../opds/models.dart';
import '../util/py_compat.dart';
import '../util/url.dart';
import 'feed_page.dart';

const String kSearchRel = 'search';
const String kOpenSearchMimeMarker = 'opensearchdescription';
const String kAtomXmlMime = 'application/atom+xml';
const String kXmlMimeMarker = 'xml';
const String kJsonMimeMarker = 'json';
const String kFacetRelMarker = 'facet';
const String kStartRel = 'start';
const String kOpdsJsonMimeMarker = 'opds+json';

/// The words filled in where a feed leaves a title out: English unless
/// the app gives them in its language.
class FeedFallbackTitles {
  /// A page.
  final String feed;

  /// The top-level navigation and publications sections.
  final String browse;
  final String publications;

  /// A group.
  final String group;

  /// An "up" or "via" breadcrumb.
  final String up;

  /// A navigation link.
  final String untitled;

  /// A publication.
  final String unknown;

  const FeedFallbackTitles({
    this.feed = 'Feed',
    this.browse = 'Browse',
    this.publications = 'Publications',
    this.group = 'Group',
    this.up = 'Up',
    this.untitled = 'Untitled',
    this.unknown = 'Unknown',
  });
}

const Set<String> kPaginationRels = {'next', 'previous', 'first', 'last'};
const Set<String> kBreadcrumbRels = {'up', 'via'};
const Set<String> kFolderLinkRels = {'subsection', 'collection', 'alternate'};

/// Link rels for a direct (free) acquisition.
const Set<String> kDirectAcquisitionRels = {
  'acquisition',
  'http://opds-spec.org/acquisition',
  'http://opds-spec.org/acquisition/open-access',
};

/// Download formats the reader supports, by preference.
const Map<String, int> kComicMimePriorities = {
  // CBZ
  'application/vnd.comicbook+zip': 100,
  'application/x-cbz': 100,
  'application/zip': 95,
  // CBR
  'application/vnd.comicbook-rar': 90,
  'application/x-cbr': 90,
  'application/x-rar': 85,
  'application/x-rar-compressed': 85,
  // CB7
  'application/x-cb7': 80,
  'application/x-7z-compressed': 80,
  // CBT
  'application/x-cbt': 75,
  'application/x-tar': 75,
  // PDF
  'application/pdf': 50,
  // Generic
  'application/octet-stream': 10,
};

/// Extra formats accepted when non-comic downloads are allowed.
const Map<String, int> kNonComicMimePriorities = {
  'application/epub+zip': 40,
  'application/x-mobipocket-ebook': 35,
  'application/vnd.amazon.mobi8-ebook': 35,
  'application/x-mobi8-ebook': 35,
};

/// The chosen download link for a publication.
class Acquisition {
  final String url;

  /// The link's type, lowercased, including any parameters.
  final String type;
  final int? size;

  const Acquisition(this.url, this.type, this.size);
}

/// Python: `[l.rel] if isinstance(l.rel, str) else (l.rel or [])`.
List<String> _rels(Link l) => l.rels;

/// Python: `"".join(rel) if list else (rel or "")` — rels concatenated.
String _relString(Link l) => l.rels.join();

/// Python `str.split(';')[0].strip()` of a lowercased, stripped MIME type.
String _mimeBase(String type) => type.split(';').first.trim();

final RegExp _codexPaging = RegExp(r'/([a-z])/(\d+)/(\d+)');
final RegExp _queryPaging = RegExp(r'(page|pageNumber|page-number|offset|start|startIndex|index)=(\d+)', caseSensitive: false);
const Set<String> _offsetKeys = {'offset', 'start', 'startindex', 'index'};
final RegExp _nonAlnumLower = RegExp(r'[^a-z0-9]');
final RegExp _codexPathSuffix = RegExp(r'/[a-z]/\d+/\d+$');
final RegExp _genericPathSuffix = RegExp(r'/(page|offset|start)/\d+$');

class FeedReconciler {
  /// Reconciles [feed], fetched from [baseUrl], into a [FeedPage].
  static FeedPage reconcile(OPDSFeed feed, String baseUrl,
      {bool allowNonComics = false, FeedFallbackTitles titles = const FeedFallbackTitles()}) {
    final m = feed.metadata;

    var pageTitle = titles.feed;
    String? pageSubtitle;
    if (m != null) {
      if (pyTruthy(m.title)) pageTitle = m.title!;
      if (pyTruthy(m.subtitle)) pageSubtitle = m.subtitle;
    } else if (pyTruthy(feed.extras['title'])) {
      pageTitle = pyStr(feed.extras['title']);
    }

    final sections = <FeedSection>[];
    final facets = <Object>[];

    var selfUrl = baseUrl;
    String? firstPageUrl;
    for (final l in feed.links) {
      final rels = _rels(l);
      final target = urljoin(baseUrl, l.href);
      if (rels.contains('self')) selfUrl = target;
      if (rels.contains('first')) firstPageUrl = target;
    }

    final logicalId = stableId(feed, selfUrl, firstPageUrl);

    final isPaginated = feed.links.any((l) => _rels(l).any(kPaginationRels.contains));

    final currPage = _intOrElse(m?.currentPage, 1);
    int? rootTotal = m?.numberOfItems;
    final rootNext = findNext(feed.links, baseUrl);
    int? rootIpp = m?.itemsPerPage;

    if (firstPageUrl == null && currPage == 1) firstPageUrl = selfUrl;

    // Only a plain string rel counts here (a list never equals "start").
    final hasTopStart = feed.links.any((l) => l.rel == kStartRel);

    // 0. Facets: declared facets, plus groups whose navigation holds facet links.
    if (pyTruthy(feed.facets)) facets.addAll(feed.facets!);
    for (final group in feed.groups ?? const <Group>[]) {
      final nav = group.navigation;
      if (nav != null && nav.isNotEmpty && nav.any((n) => _relString(n).contains(kFacetRelMarker))) {
        facets.add(group);
      }
    }

    // 1. Top-level navigation.
    final navigation = feed.navigation;
    if (navigation != null && navigation.isNotEmpty) {
      final navItems = <FeedItem>[];
      for (final link in navigation) {
        final relStr = _relString(link);
        if (relStr.contains(kStartRel) || (pyTruthy(link.title) && link.title!.toLowerCase() == kStartRel)) {
          continue;
        }
        navItems.add(_navItem(link, titles));
      }
      if (navItems.isNotEmpty) {
        sections.add(FeedSection(
          title: titles.browse,
          sectionId: _orElse(m?.identifier, 'nav_$logicalId'),
          items: navItems,
          totalItems: navItems.length,
          itemsPerPage: navItems.length,
          currentPage: 1,
          sourceElement: kSourceRootNavigation,
        ));
      }
    }

    // 2. Groups.
    final groups = feed.groups ?? const <Group>[];
    for (var i = 0; i < groups.length; i++) {
      final group = groups[i];
      final groupItems = <FeedItem>[];
      // Note: group publications do not honour allowNonComics (as in Python).
      for (final pub in group.publications ?? const <Publication>[]) {
        groupItems.add(pubToItem(pub, baseUrl, titles: titles));
      }
      for (final link in group.navigation ?? const <Link>[]) {
        final relStr = _relString(link);
        if (relStr.contains(kFacetRelMarker)) continue;
        if (hasTopStart && relStr.contains(kStartRel)) continue;
        groupItems.add(_navItem(link, titles));
      }
      if (groupItems.isEmpty) continue;

      final gm = group.metadata;
      String? gSelf;
      for (final l in group.links ?? const <Link>[]) {
        if (_rels(l).contains('self')) {
          gSelf = urljoin(baseUrl, l.href);
          break;
        }
      }

      final sources = [
        if (pyTruthy(group.publications)) 'publications',
        if (pyTruthy(group.navigation)) 'navigation',
      ];
      final source = sources.isNotEmpty ? 'group[$i]:${sources.join('+')}' : 'group[$i]';

      sections.add(FeedSection(
        title: _orElse(gm.title, titles.group),
        sectionId: _orElse(gm.identifier, 'group_${pyStr(gm.title)}'),
        items: groupItems,
        totalItems: _intOrElse(gm.numberOfItems, groupItems.length),
        itemsPerPage: gm.itemsPerPage,
        currentPage: _intOrElse(gm.currentPage, 1),
        nextUrl: findNext(group.links, baseUrl),
        selfUrl: gSelf,
        sourceElement: source,
      ));
    }

    // 3. Top-level publications.
    final publications = feed.publications;
    if (publications != null && publications.isNotEmpty) {
      final pubItems = [for (final pub in publications) pubToItem(pub, baseUrl, allowNonComics: allowNonComics, titles: titles)];
      sections.add(FeedSection(
        title: titles.publications,
        sectionId: _orElse(m?.identifier, 'pubs_$logicalId'),
        items: pubItems,
        totalItems: pubItems.length,
        itemsPerPage: pubItems.length,
        currentPage: _intOrElse(m?.currentPage, 1),
        sourceElement: kSourceRootPublications,
      ));
    }

    // 4. Prune a leading folder that just repeats its section's title
    // (e.g. Codex grouping entries).
    for (final section in sections) {
      if (section.items.length <= 1) continue;
      final first = section.items.first;
      if (first.type != ItemType.folder) continue;
      final cleanFirst = first.title.toLowerCase().replaceAll(_nonAlnumLower, '');
      final cleanSection = section.title.toLowerCase().replaceAll(_nonAlnumLower, '');
      if (cleanFirst == cleanSection) {
        section.items.removeAt(0);
        if (pyTruthy(section.totalItems)) section.totalItems = section.totalItems! - 1;
      }
    }

    // 4b. Discard root pagination metadata that matches no section's size.
    var rootNextForSection = rootNext;
    if (rootIpp != null && pyTruthy(rootNext)) {
      if (!sections.any((s) => s.items.length == rootIpp)) {
        rootIpp = null;
        rootTotal = null;
        rootNextForSection = null;
      }
    }

    // 5. Total pages.
    int? totalPages;
    if (rootTotal != null && pyTruthy(rootIpp)) totalPages = (rootTotal / rootIpp!).ceil();

    // 6. Pagination template from the next link.
    String? paginationTemplate;
    var isOffsetBased = false;
    var paginationBaseNumber = 1;
    final nextLink = findNext(feed.links, baseUrl);
    if (pyTruthy(nextLink)) {
      final codex = _codexPaging.firstMatch(nextLink!);
      if (codex != null) {
        final pre = codex.group(1)!, grp = codex.group(2)!, pVal = codex.group(3)!;
        paginationTemplate = nextLink.replaceAll('/$pre/$grp/$pVal', '/$pre/$grp/{page}');
        // On page 1 with a next link to page 1, pages are 0-based.
        if (currPage == 1 && int.parse(pVal) == 1) paginationBaseNumber = 0;
      } else {
        final q = _queryPaging.firstMatch(nextLink);
        if (q != null) {
          final key = q.group(1)!, val = q.group(2)!;
          isOffsetBased = _offsetKeys.contains(key.toLowerCase());
          paginationTemplate = nextLink.replaceAll('$key=$val', '$key={page}');
          if (!isOffsetBased && currPage == 1 && int.parse(val) == 1) paginationBaseNumber = 0;
        }
      }
    }

    // 7. Search template: prefer a template typed as Atom/XML/JSON; skip
    // OpenSearch description documents.
    Link? bestSearch;
    for (final link in feed.links) {
      if (!_rels(link).contains(kSearchRel)) continue;
      final type = link.type ?? '';
      if (type.contains(kOpenSearchMimeMarker)) continue;
      if (type.contains(kAtomXmlMime) || type.contains(kXmlMimeMarker) || type.contains(kJsonMimeMarker)) {
        bestSearch = link;
        break;
      }
      bestSearch ??= link;
    }
    final searchTemplate = bestSearch != null ? urljoin(baseUrl, bestSearch.href) : null;

    // 8. Main section and layouts.
    final page = FeedPage(
      title: pageTitle,
      subtitle: pageSubtitle,
      currentPage: currPage,
      totalPages: totalPages,
      nextUrl: rootNext,
      sections: sections,
      facets: facets,
      isPaginated: isPaginated,
      feedItemsPerPage: rootIpp,
      paginationTemplate: paginationTemplate,
      paginationBaseNumber: paginationBaseNumber,
      firstPageUrl: firstPageUrl,
      searchTemplate: searchTemplate,
      isOffsetBased: isOffsetBased,
      opds12: conformsToOpds12(m?.conformsTo),
    );

    final main = page.mainSection;
    if (main != null) {
      page.mainSectionId = main.sectionId;
      main.isMain = true;
      // The main section takes the root pagination.
      if (rootTotal != null) {
        main.totalItems = rootTotal;
      } else if (rootNextForSection != null) {
        main.totalItems = null; // more pages, length unknown
      }
      if (pyTruthy(rootNextForSection)) main.nextUrl = rootNextForSection;
      if (rootIpp != null) main.itemsPerPage = rootIpp;
    }

    for (final section in sections) {
      section.layout = (section.isMain || section.isRootSource) ? SectionLayout.grid : SectionLayout.ribbon;
    }

    // 9. Server breadcrumbs from "up" / "via" links.
    page.breadcrumbs = [
      for (final l in feed.links)
        if (_rels(l).any(kBreadcrumbRels.contains))
          Breadcrumb(title: _orElse(l.title, titles.up), url: urljoin(baseUrl, l.href)),
    ];

    return page;
  }

  static FeedItem _navItem(Link link, FeedFallbackTitles titles) {
    final thumb = link.properties?['thumbnail'];
    return FeedItem(
      type: ItemType.folder,
      title: _orElse(link.title, titles.untitled),
      coverUrl: thumb is String ? thumb : null,
      rawLink: link,
      identifier: link.href ?? '',
    );
  }

  /// Converts a publication into a card.
  static FeedItem pubToItem(Publication pub, String baseUrl,
      {bool allowNonComics = false, FeedFallbackTitles titles = const FeedFallbackTitles()}) {
    final images = pub.images;
    final coverUrl = (images != null && images.isNotEmpty) ? urljoin(baseUrl, images.first.href) : null;

    final acq = findAcquisition(pub, baseUrl, allowNonComics: allowNonComics);
    final m = pub.metadata;

    // Size from the chosen link, falling back to metadata.
    final sizeBytes = pyTruthy(acq?.size) ? acq!.size : m?.numberOfBytes;

    String? subtitle;
    String? seriesName;
    String? imprint;
    String? year;

    if (m != null) {
      final imprints = m[ContributorRole.imprint];
      if (imprints != null && imprints.isNotEmpty) imprint = imprints.first.name;

      final parts = <String>[];
      final bt = m.belongsTo;
      if (bt != null) {
        for (final s in bt.series ?? const <Collection>[]) {
          if (!pyTruthy(seriesName)) seriesName = s.name;
          if (s.position != null) {
            var pos = pyStr(s.position);
            if (pos.endsWith('.0')) pos = pos.substring(0, pos.length - 2);
            parts.add('#$pos');
          }
        }
        for (final coll in bt.collection ?? const <Collection>[]) {
          if (!pyTruthy(coll.name)) continue;
          if (!pyTruthy(seriesName)) seriesName = coll.name;
          // Note: no ".0" trimming here (as in Python).
          if (parts.isEmpty && pyTruthy(coll.position)) parts.add('#${pyStr(coll.position)}');
        }
      }
      if (parts.isEmpty && pyTruthy(m.numberOfPages)) parts.add('${m.numberOfPages}p');
      if (parts.isNotEmpty) subtitle = parts.join(' ');

      if (pyTruthy(m.published)) year = pyPrefix(m.published!, 4);
    }

    // Without a download, a publication linking to an OPDS feed is a folder.
    var type = ItemType.book;
    if (!pyTruthy(acq?.url)) {
      final hasNav = (pub.links ?? const <Link>[]).any(
          (l) => _rels(l).any(kFolderLinkRels.contains) && (l.type ?? '').contains(kOpdsJsonMimeMarker));
      if (hasNav) type = ItemType.folder;
    }

    return FeedItem(
      type: type,
      title: m?.title ?? titles.unknown,
      subtitle: subtitle,
      series: seriesName,
      imprint: imprint,
      year: year,
      coverUrl: coverUrl,
      downloadUrl: acq?.url,
      downloadFormat: acq?.type,
      sizeBytes: sizeBytes,
      rawPub: pub,
      identifier: pub.identifier,
    );
  }

  /// Best direct acquisition for [pub] by MIME preference: direct
  /// acquisition / open-access links, and acquisition actions with indirect
  /// acquisition types. Borrow, buy and sample links never qualify.
  static Acquisition? findAcquisition(Publication pub, String baseUrl, {bool allowNonComics = false}) {
    final priorities = {...kComicMimePriorities, if (allowNonComics) ...kNonComicMimePriorities};

    // (priority, acquisition) in discovery order.
    final candidates = <(int, Acquisition)>[];

    for (final l in pub.links ?? const <Link>[]) {
      final relList = _rels(l).map((r) => r.toLowerCase());
      final isDirect = relList.any(kDirectAcquisitionRels.contains);
      final type = (l.type ?? '').toLowerCase().trim();
      final priority = priorities[_mimeBase(type)] ?? 0;
      if (isDirect && priority > 0) {
        candidates.add((priority, Acquisition(urljoin(baseUrl, l.href), type, l.size)));
      }
    }

    for (final action in pub.actions ?? const <Link>[]) {
      final rel = action.rel is String ? (action.rel as String).toLowerCase() : '';
      if (!kDirectAcquisitionRels.contains(rel)) continue;
      final iaList = action.properties?['indirectAcquisition'];
      if (!pyTruthy(iaList) || iaList is! List) continue;
      for (final ia in iaList) {
        if (ia is! Map) continue;
        final iaType = _getStr(ia, 'type').toLowerCase().trim();
        var priority = priorities[iaType] ?? 0;
        final children = ia['child'];
        if (pyTruthy(children) && children is List) {
          for (final child in children) {
            if (child is! Map) continue;
            final cType = _getStr(child, 'type').toLowerCase().trim();
            final cp = priorities[cType] ?? 0;
            if (cp > priority) priority = cp;
          }
        }
        if (priority > 0) {
          candidates.add((priority, Acquisition(urljoin(baseUrl, action.href), iaType, action.size)));
        }
      }
    }

    // Highest priority wins; ties keep discovery order (Python's stable sort).
    (int, Acquisition)? best;
    for (final c in candidates) {
      if (best == null || c.$1 > best.$1) best = c;
    }
    return best?.$2;
  }

  /// A note explaining why download or reading may be limited, or null.
  /// Format warnings appear only when no supported format is offered.
  static String? acquisitionNote(Publication pub) {
    var hasBorrow = false;
    var hasBuy = false;
    final allFormats = <String>{};
    final supportedFormats = <String>{};

    for (final l in pub.links ?? const <Link>[]) {
      final relList = _rels(l).map((r) => r.toLowerCase()).toList();
      final relStr = relList.join(' ');
      final type = (l.type ?? '').toLowerCase().trim();
      if (relStr.contains('borrow')) hasBorrow = true;
      if (relStr.contains('buy') || relStr.contains('purchase')) hasBuy = true;

      if (relList.any(kDirectAcquisitionRels.contains)) {
        final base = _mimeBase(type);
        if (base.contains('epub')) {
          allFormats.add('EPUB');
        } else if (base.contains('pdf')) {
          supportedFormats.add('PDF');
        } else if (base.contains('cbz') || base.contains('zip')) {
          supportedFormats.add('CBZ');
        } else if (base.contains('cbr') || base.contains('rar')) {
          supportedFormats.add('CBR');
        } else if (base.contains('cb7') || base.contains('7z')) {
          supportedFormats.add('CB7');
        } else if (base.contains('cbt') || base.contains('tar')) {
          supportedFormats.add('CBT');
        }
      }
    }

    for (final action in pub.actions ?? const <Link>[]) {
      final rel = action.rel is String ? (action.rel as String).toLowerCase() : '';
      if (rel.contains('borrow')) hasBorrow = true;
      if (rel.contains('buy')) hasBuy = true;
      if (!kDirectAcquisitionRels.contains(rel)) continue;
      final iaList = action.properties?['indirectAcquisition'];
      if (!pyTruthy(iaList) || iaList is! List) continue;
      for (final ia in iaList) {
        if (ia is! Map) continue;
        final iaType = _getStr(ia, 'type').toLowerCase().trim();
        if (iaType.contains('epub')) {
          allFormats.add('EPUB');
        } else if (iaType.contains('pdf')) {
          supportedFormats.add('PDF');
        }
      }
    }

    final reasons = <String>[
      if (hasBorrow) 'Borrowing not supported by app',
      if (hasBuy) 'Purchasing not supported by app',
      if (supportedFormats.isEmpty && allFormats.isNotEmpty)
        'Format not supported by app: ${(allFormats.toList()..sort()).join(', ')}',
    ];
    return reasons.isEmpty ? null : reasons.join(' • ');
  }

  /// URL of the first `next` link, resolved against [baseUrl].
  static String? findNext(List<Link>? links, String baseUrl) {
    for (final l in links ?? const <Link>[]) {
      if (l.rels.contains('next')) return urljoin(baseUrl, l.href);
    }
    return null;
  }

  /// A logical ID for a feed that is stable across its pages: the metadata
  /// identifier, else the normalised first-page URL, else the normalised
  /// self URL.
  static String stableId(OPDSFeed feed, String selfUrl, String? firstUrl) {
    final id = feed.metadata?.identifier;
    if (pyTruthy(id)) return id!;
    if (pyTruthy(firstUrl)) return normalizeUrl(firstUrl!);
    return normalizeUrl(selfUrl);
  }

  /// Strips the query and trailing pagination path segments from [url].
  static String normalizeUrl(String url) {
    if (url.isEmpty) return url;
    var clean = url.split('?').first;
    while (clean.endsWith('/')) {
      clean = clean.substring(0, clean.length - 1);
    }
    clean = clean.replaceFirst(_codexPathSuffix, '');
    clean = clean.replaceFirst(_genericPathSuffix, '');
    return clean;
  }
}

/// Python `str(d.get(key, ""))`: a present-but-null value becomes "None".
String _getStr(Map d, String key) => d.containsKey(key) ? pyStr(d[key]) : '';

/// Python `a or b` for optional strings.
String _orElse(String? a, String b) => pyTruthy(a) ? a! : b;

/// Python `a or b` for optional ints.
int _intOrElse(int? a, int b) => pyTruthy(a) ? a! : b;
