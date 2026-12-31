// Unified feed model: what the browser renders, independent of OPDS version.
//
// port: models/feed_page.py (ItemType, FeedItem, SectionLayout, FeedSection,
//       FeedPage, FeedPage.main_section)

import '../opds/models.dart';

/// Card kinds. Values match the Python IntEnum (they appear in dumps).
enum ItemType {
  book(1),
  folder(2),
  header(3),
  empty(4);

  final int value;
  const ItemType(this.value);
}

/// Section presentation. Values match the Python IntEnum.
enum SectionLayout {
  /// Horizontal carousel.
  ribbon(1),

  /// Vertical grid (the main content).
  grid(2);

  final int value;
  const SectionLayout(this.value);
}

/// `source_element` values for root-level sections.
const String kSourceRootPublications = 'root:publications';
const String kSourceRootNavigation = 'root:navigation';
const String kSourceGroupPrefix = 'group[';

/// A single card in a section.
class FeedItem {
  final ItemType type;
  final String title;
  final String? subtitle;
  final String? series;
  final String? imprint;
  final String? year;
  final String? coverUrl;
  final String? downloadUrl;
  final String? downloadFormat;
  final int? sizeBytes;

  /// The source publication (for actions); not part of dumps.
  final Publication? rawPub;

  /// The source navigation link (for folders); not part of dumps.
  final Link? rawLink;

  /// Identifier used for de-duplication and sparse matching.
  final String identifier;

  /// The feed page this item came from, when known.
  final int? pageIndex;

  const FeedItem({
    required this.type,
    required this.title,
    this.subtitle,
    this.series,
    this.imprint,
    this.year,
    this.coverUrl,
    this.downloadUrl,
    this.downloadFormat,
    this.sizeBytes,
    this.rawPub,
    this.rawLink,
    required this.identifier,
    this.pageIndex,
  });

  Map<String, dynamic> toJson() => {
        'type': type.value,
        'title': title,
        'subtitle': subtitle,
        'series': series,
        'imprint': imprint,
        'year': year,
        'cover_url': coverUrl,
        'download_url': downloadUrl,
        'download_format': downloadFormat,
        'size_bytes': sizeBytes,
        'identifier': identifier,
        'page_index': pageIndex,
      };
}

/// A logical group of items (e.g. "Latest", "All Series").
///
/// Mutable: the reconciler adjusts sections after building them (pruning,
/// main-section pagination, layout), as the Python code does.
class FeedSection {
  String title;
  SectionLayout layout;
  List<FeedItem> items;
  int? totalItems;
  int currentPage;
  int? itemsPerPage;
  String? nextUrl;
  String? selfUrl;

  /// Stable ID used to match this section across paginated responses.
  final String sectionId;
  bool isMain;

  /// Which OPDS element produced this section, e.g. `root:publications`,
  /// `group[2]:publications+navigation`.
  final String? sourceElement;

  FeedSection({
    required this.title,
    this.layout = SectionLayout.ribbon,
    List<FeedItem>? items,
    this.totalItems,
    this.currentPage = 1,
    this.itemsPerPage,
    this.nextUrl,
    this.selfUrl,
    required this.sectionId,
    this.isMain = false,
    this.sourceElement,
  }) : items = items ?? [];

  bool get isRootSource => sourceElement == kSourceRootPublications || sourceElement == kSourceRootNavigation;

  /// Made of navigation links alone: the feed's navigation, or a group's
  /// with no publications.
  bool get isNavigation => sourceElement == kSourceRootNavigation || (sourceElement?.endsWith(':navigation') ?? false);

  Map<String, dynamic> toJson() => {
        'title': title,
        'layout': layout.value,
        'items': items.map((i) => i.toJson()).toList(),
        'total_items': totalItems,
        'current_page': currentPage,
        'items_per_page': itemsPerPage,
        'next_url': nextUrl,
        'self_url': selfUrl,
        'section_id': sectionId,
        'is_main': isMain,
        'source_element': sourceElement,
      };
}

/// A breadcrumb from the server's `up` / `via` links.
class Breadcrumb {
  final String title;
  final String url;

  const Breadcrumb({required this.title, required this.url});

  Map<String, dynamic> toJson() => {'title': title, 'url': url};
}

/// The full state of one feed page.
class FeedPage {
  String title;
  String? subtitle;
  int currentPage;
  int? totalPages;
  String? nextUrl;
  List<FeedSection> sections;

  /// Facet groups ([Group]) or raw facet maps.
  List<Object> facets;

  /// URL template for page N, with `{page}` in place of the page value.
  String? paginationTemplate;

  /// Whether page 1 is numbered 0 or 1 in [paginationTemplate].
  int paginationBaseNumber;

  /// Explicit URL for page 1, when known.
  String? firstPageUrl;

  /// Search URL template (`{query}` / `{searchTerms}`).
  String? searchTemplate;

  /// Whether [paginationTemplate] takes an item offset rather than a page number.
  bool isOffsetBased;
  bool isPaginated;
  int? feedItemsPerPage;
  String? mainSectionId;
  List<Breadcrumb> breadcrumbs;

  /// An OPDS 1.2 (Atom) feed, converted: its sections may mix books and
  /// navigation.
  bool opds12;

  FeedPage({
    required this.title,
    this.subtitle,
    this.currentPage = 1,
    this.totalPages,
    this.nextUrl,
    List<FeedSection>? sections,
    List<Object>? facets,
    this.paginationTemplate,
    this.paginationBaseNumber = 1,
    this.firstPageUrl,
    this.searchTemplate,
    this.isOffsetBased = false,
    this.opds12 = false,
    this.isPaginated = false,
    this.feedItemsPerPage,
    this.mainSectionId,
    List<Breadcrumb>? breadcrumbs,
  })  : sections = sections ?? [],
        facets = facets ?? [],
        breadcrumbs = breadcrumbs ?? [];

  /// The primary content section, which receives continuous scrolling and
  /// the root pagination.
  ///
  /// 1. An explicit [mainSectionId] wins.
  /// 2. Otherwise only paginated feeds have one.
  /// 3. Tier A: a section holding exactly [feedItemsPerPage] items (a full
  ///    page); tier B: a partial page. Within a tier, sources rank
  ///    root publications > root navigation > group publications > group
  ///    navigation.
  /// 4. Without an exact match, pick only when unambiguous: the single
  ///    non-empty section, or the single root section if it is the largest.
  FeedSection? get mainSection {
    if (sections.isEmpty) return null;

    if (mainSectionId != null) {
      for (final s in sections) {
        if (s.sectionId == mainSectionId) return s;
      }
    }

    if (!isPaginated) return null;

    final ipp = feedItemsPerPage;

    bool qualifies(FeedSection s, bool exactOnly) {
      if (ipp != null) {
        if (s.items.length == ipp) return true;
        return !exactOnly && s.items.isNotEmpty && s.items.length < ipp;
      }
      return !exactOnly && s.items.isNotEmpty;
    }

    final priorities = <bool Function(String? src)>[
      (src) => src == kSourceRootPublications,
      (src) => src == kSourceRootNavigation,
      (src) => src != null && src.startsWith(kSourceGroupPrefix) && src.contains('publications'),
      (src) => src != null && src.startsWith(kSourceGroupPrefix) && src.contains('navigation'),
    ];

    FeedSection? findInTier(bool exactOnly) {
      for (final matchesSource in priorities) {
        for (final s in sections) {
          if (matchesSource(s.sourceElement) && qualifies(s, exactOnly)) return s;
        }
      }
      return null;
    }

    if (ipp != null) {
      final exact = findInTier(true);
      if (exact != null) return exact;
    }

    final content = sections.where((s) => s.items.isNotEmpty).toList();
    if (content.length == 1) return content.first;

    // Last-page heuristic: a lone root section at least as large as any other.
    final roots = content.where((s) => s.isRootSource).toList();
    if (roots.length == 1) {
      final root = roots.first;
      var maxOther = 0;
      for (final s in content) {
        if (s.sectionId != root.sectionId && s.items.length > maxOther) maxOther = s.items.length;
      }
      if (root.items.length >= maxOther) return root;
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'subtitle': subtitle,
        'current_page': currentPage,
        'total_pages': totalPages,
        'next_url': nextUrl,
        'sections': sections.map((s) => s.toJson()).toList(),
        'facets': facets.map((f) => f is Group ? f.toJson() : f).toList(),
        'pagination_template': paginationTemplate,
        'pagination_base_number': paginationBaseNumber,
        'first_page_url': firstPageUrl,
        'search_template': searchTemplate,
        'is_offset_based': isOffsetBased,
        'is_paginated': isPaginated,
        'feed_items_per_page': feedItemsPerPage,
        'main_section_id': mainSectionId,
        'breadcrumbs': breadcrumbs.map((b) => b.toJson()).toList(),
      };
}
