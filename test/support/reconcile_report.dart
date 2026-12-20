// The reconciler regression report, used to compare against the golden
// fixtures' "report" entries.
//
// port: tests/repro/debug_opds_content.py (get_reconciliation_report,
//       without obfuscation)
//
// The report's scroll-mode labels differ slightly from the feed view's real
// logic (core/feed/scroll_mode.dart) in one edge case, so it is kept here as
// test tooling rather than in core.

import 'package:comiccatcher_flutter/core/feed/feed_page.dart';

Map<String, dynamic> reconciliationReport(FeedPage page) {
  final main = page.mainSection;

  var scrollMode = 'Static Mode (no pagination)';
  final hasGroups = page.sections.any((s) => s.sourceElement?.startsWith(kSourceGroupPrefix) ?? false);
  final hasRoot = page.sections.any((s) => s.isRootSource);
  final hasNext = page.nextUrl != null && page.nextUrl!.isNotEmpty;
  final hasTemplate = page.paginationTemplate != null && page.paginationTemplate!.isNotEmpty;

  if (main != null && main.totalItems != null && hasTemplate) {
    scrollMode = 'Virtualized Grid (pre-allocates rows for total count)';
  } else if (main != null && hasNext) {
    scrollMode = 'Infinite Grid (appends items to main grid)';
  } else if (main == null && hasNext && hasGroups && !hasRoot) {
    scrollMode = 'Infinite Sections (appends new sections/headers)';
  } else if (hasNext) {
    scrollMode = 'Static (Next URL ignored due to Dashboard heuristic)';
  }

  return {
    'title': page.title,
    'paginated': page.isPaginated,
    'page_info': {
      'current': page.currentPage,
      'total_pages': page.totalPages,
      'items_per_page': page.feedItemsPerPage,
      'total_items': main?.totalItems,
    },
    'next_url': page.nextUrl,
    'offset_based': page.isOffsetBased,
    'paging_base': page.paginationBaseNumber,
    'paging_template': page.paginationTemplate,
    'search_template': page.searchTemplate,
    'main_section': main?.title,
    'scroll_mode': scrollMode,
    'sections': [
      for (final s in page.sections)
        {
          'title': s.title,
          'count': s.items.length,
          'layout': s.layout == SectionLayout.grid ? 'GRID' : 'RIBBON',
          'is_main': s.isMain,
          'source': s.sourceElement,
        },
    ],
  };
}
