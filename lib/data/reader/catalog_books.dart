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

/// [item]'s title on a card or a shelf: led by its series and number when
/// [seriesFirst] (the catalog's Label Focus is Series) and its title
/// doesn't name them ([seriesFirstHeading]).
String catalogBookTitle(FeedItem item, {required bool seriesFirst}) =>
    (seriesFirst ? seriesFirstHeading(item.title, null, seriesOfBook(item.rawPub?.metadata))?.title : null) ??
    item.title;

/// [item]'s lines on a list row: its title as on its card
/// ([catalogBookTitle]), and a line under it: the server's title (and
/// subtitle) when the series leads; else its subtitle and its series and
/// number unless the title names them ([sentSubtitleLine]); null for
/// none. The parts of the line are joined as the reader's subtitle.
({String title, String? line}) catalogBookLines(FeedItem item, {required bool seriesFirst}) {
  final meta = item.rawPub?.metadata;
  final series = seriesOfBook(meta);
  // The server's subtitle (the item's own is its card's line: "#7").
  final subtitle = meta?.subtitle;
  final lead = seriesFirst ? seriesFirstHeading(item.title, subtitle, series, joiner: kReaderSubtitleJoiner) : null;
  if (lead != null) return (title: lead.title, line: lead.subtitle);
  return (title: item.title, line: sentSubtitleLine(item.title, subtitle, series, joiner: kReaderSubtitleJoiner));
}

/// [item]'s book to stream, its hrefs resolved against [base]: its
/// manifest, else its own URL; its info and cover the feed's.
/// [seriesFirst]: see [catalogBookTitle].
StreamReaderBook catalogStreamBook(FeedItem item, String base,
    {required FeedAuth auth, required String deviceId, bool seriesFirst = false}) {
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
    seriesFirst: seriesFirst,
  );
}

/// The books of a catalog section ([items], all publications; see
/// bookShelf) as the reader's shelf.
ReaderShelf catalogReaderShelf(List<FeedItem> items, String base,
        {required FeedAuth auth, required String deviceId, bool seriesFirst = false}) =>
    ReaderShelf(
      length: items.length,
      bookAt: (i) {
        final item = items[i];
        final cover = item.coverUrl;
        return ShelfBook(
          title: catalogBookTitle(item, seriesFirst: seriesFirst),
          cover: cover == null ? null : RemoteBookCover(cover, auth),
          book: () => catalogStreamBook(item, base, auth: auth, deviceId: deviceId, seriesFirst: seriesFirst),
        );
      },
    );

String? _selfUrl(core.Publication pub, String base) {
  for (final l in pub.links ?? const <core.Link>[]) {
    if (l.hasRel('self') && (l.href?.isNotEmpty ?? false)) return urljoin(base, l.href);
  }
  return null;
}
