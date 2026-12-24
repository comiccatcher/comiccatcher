// A catalog's books for the reader: one streamed, and the section it was
// chosen in as the reader's shelf. Used by the detail page and, when a
// catalog skips the detail page, by the catalog page itself.
//
// port: ui/app_layout.py (on_read_book with context_pubs;
//       on_reader_transition_online: a shelf book's self_url)

import '../../core/feed/feed_page.dart';
import '../../core/feed/publication_detail.dart';
import '../../core/metadata/publication_summary.dart';
import '../../core/opds/models.dart' as core;
import '../../core/util/url.dart';
import '../opds/opds_http.dart';
import 'reader_book.dart';

/// [item]'s book to stream, its hrefs resolved against [base]: its
/// manifest, else its own URL; its info and cover the feed's.
StreamReaderBook catalogStreamBook(FeedItem item, String base, {required FeedAuth auth, required String deviceId}) {
  final pub = item.rawPub!;
  final cover = item.coverUrl;
  return StreamReaderBook(
    publication: pub,
    manifestUrl: manifestUrl(pub, base) ?? _selfUrl(pub, base),
    feedUrl: base,
    auth: auth,
    deviceId: deviceId,
    info: BookInfo(formatOpdsPublication(pub), cover == null ? null : RemoteBookCover(cover, auth)),
    feedCopy: pub,
  );
}

/// The books of a catalog section ([items], all publications; see
/// bookShelf) as the reader's shelf.
ReaderShelf catalogReaderShelf(List<FeedItem> items, String base, {required FeedAuth auth, required String deviceId}) =>
    ReaderShelf(
      length: items.length,
      bookAt: (i) {
        final item = items[i];
        final cover = item.coverUrl;
        return ShelfBook(
          title: item.title,
          cover: cover == null ? null : RemoteBookCover(cover, auth),
          book: () => catalogStreamBook(item, base, auth: auth, deviceId: deviceId),
        );
      },
    );

String? _selfUrl(core.Publication pub, String base) {
  for (final l in pub.links ?? const <core.Link>[]) {
    if (l.hasRel('self') && (l.href?.isNotEmpty ?? false)) return urljoin(base, l.href);
  }
  return null;
}
