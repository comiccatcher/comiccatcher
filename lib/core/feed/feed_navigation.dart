// Where activating a card goes.
//
// port: ui/app_layout.py (_on_feed_item_clicked)
//
// New in v2: a publication the reconciler marks as a folder (no download,
// but an OPDS feed link) opens that link. Python only follows navigation
// links, so tapping such a card does nothing there.

import '../opds/models.dart';
import '../util/url.dart';
import 'feed_page.dart';
import 'feed_reconciler.dart';

/// Feed URL a folder card opens, resolved against [baseUrl], or null.
String? folderTarget(FeedItem item, String baseUrl) {
  if (item.type != ItemType.folder) return null;
  final link = item.rawLink;
  if (link != null) return urljoin(baseUrl, link.href);
  for (final l in item.rawPub?.links ?? const <Link>[]) {
    if (l.rels.any(kFolderLinkRels.contains) && (l.type ?? '').contains(kOpdsJsonMimeMarker)) {
      return urljoin(baseUrl, l.href);
    }
  }
  return null;
}

/// The books among [items] (not folders): the shelf a book opened from
/// them reads on through (Python gather_context_pubs).
List<FeedItem> bookShelf(Iterable<FeedItem> items, String baseUrl) => [
      for (final it in items)
        if (it.rawPub != null && folderTarget(it, baseUrl) == null) it,
    ];

/// The publication's own (self) URL, resolved against [baseUrl], or null.
String? publicationSelfUrl(Publication pub, String baseUrl) {
  for (final l in pub.links ?? const <Link>[]) {
    if (l.hasRel('self')) return urljoin(baseUrl, l.href);
  }
  return null;
}

/// The feed's own "start" link (its catalog root), resolved against
/// [baseUrl], or null (Python _on_server_pill_clicked).
String? startLinkUrl(OPDSFeed feed, String baseUrl) {
  for (final l in feed.links) {
    if (l.hasRel(kStartRel)) return urljoin(baseUrl, l.href);
  }
  return null;
}

/// Python normalize(): two feed URLs are the same page ignoring a
/// trailing slash.
bool sameFeedUrl(String? a, String? b) {
  String? n(String? u) => u?.replaceFirst(RegExp(r'/+$'), '');
  return n(a) == n(b);
}
