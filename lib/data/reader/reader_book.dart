// What the one reader screen reads: a local comic or a streamed OPDS book.
// The screen, viewport and every reader feature are shared; a book only says
// how its pages are found, where reading starts, and where progress goes.
//
// port: ui/base_reader.py (BaseReaderView: _load_page_pixmap /
//       _on_page_changed hooks), ui/views/local_reader.py,
//       ui/views/feed_reader.py

import 'dart:convert';

import 'package:dio/dio.dart';

import '../../core/feed/publication_detail.dart' show mergeManifest;
import '../../core/metadata/comic_labels.dart';
import '../../core/metadata/formatting.dart';
import '../../core/metadata/publication_summary.dart';
import '../../core/opds/coerce.dart' show asList;
import '../../core/opds/models.dart' as core;
import '../../core/util/url.dart';
import '../api/progression_sync.dart';
import '../archive/comic_archive.dart';
import '../local/comic_metadata.dart';
import '../local/database.dart';
import '../opds/opds_http.dart';
import 'page_source.dart';
import 'stream_page_source.dart';
import '../library/library_store.dart';

/// Where a book's cover comes from, for the reader's book info and the
/// next-book card.
sealed class BookCover {
  const BookCover();
}

/// A catalog cover, fetched (and cached) with the catalog's credentials.
class RemoteBookCover extends BookCover {
  final String url;
  final FeedAuth auth;
  const RemoteBookCover(this.url, this.auth);
}

/// A library comic's cover thumbnail (see localCoverPath).
class LocalBookCover extends BookCover {
  final String filePath;
  const LocalBookCover(this.filePath);
}

/// What the reader's book info shows: the mini-detail data (Python
/// format_opds_publication / the local reader's own dict) and the cover.
class BookInfo {
  final Map<String, dynamic> data;
  final BookCover? cover;
  const BookInfo(this.data, [this.cover]);
}

/// A book next to the open one, as the next-book card shows it.
class ShelfBook {
  final String title;
  final BookCover? cover;

  /// Makes the book to read (nothing is fetched until it is opened).
  final ReaderBook Function() book;
  const ShelfBook({required this.title, required this.cover, required this.book});
}

/// The books the open one was chosen among, in order (Python context_pubs /
/// context_paths): the section of a catalog page, or the library group,
/// grid or folder. At either end of a book the reader offers the next or
/// previous one.
class ReaderShelf {
  final int length;
  final ShelfBook Function(int index) bookAt;
  const ReaderShelf({required this.length, required this.bookAt});

  /// Python _on_reader_boundary_reached: the book [direction] (+1 / -1)
  /// places from [index], or null past either end.
  int? neighbour(int index, int direction) {
    final i = index + direction;
    return i >= 0 && i < length ? i : null;
  }
}

/// A book ready to read: its pages and the page to start on.
class OpenedBook {
  final PageSource source;
  final int startIndex;
  const OpenedBook(this.source, this.startIndex);
}

/// A book that cannot be read, with a message for the reader.
class ReaderBookException implements Exception {
  final String message;
  const ReaderBookException(this.message);
  @override
  String toString() => message;
}

abstract interface class ReaderBook {
  String get title;

  /// Shown after the title in the reader's header, if any.
  String? get subtitle;

  /// The reader's book info (I, or a tap on the title).
  BookInfo get info;

  /// Finds the pages and the starting page. Throws [ReaderBookException]
  /// (or a network/archive error) if the book cannot be read.
  Future<OpenedBook> open();

  /// Records the current page. The screen calls this once the page has
  /// settled and again on leaving.
  void savePosition(int index, int pageCount);

  /// Releases what the book holds (the screen closes the page source).
  Future<void> close();
}

/// Links in a manifest's JSON list; entries that are not objects are skipped.
List<core.Link> _links(Object? list) => asList(list, core.Link.fromJson) ?? const [];

String _fileName(String path) => path.split(RegExp(r'[/\\]')).last;

/// Python `Path.stem`: the file name without its last extension.
String _stem(String path) {
  final name = _fileName(path);
  final dot = name.lastIndexOf('.');
  return dot > 0 ? name.substring(0, dot) : name;
}

/// Library [comics] (a group, grid or folder) as the reader's shelf.
ReaderShelf localReaderShelf(List<Comic> comics, AppDatabase db, LibraryStore store, {LabelFocus labelFocus = LabelFocus.series}) =>
    ReaderShelf(
      length: comics.length,
      bookAt: (i) {
        final book = LocalReaderBook(comics[i], db, store, labelFocus: labelFocus);
        return ShelfBook(title: book.title, cover: LocalBookCover(comics[i].filePath), book: () => book);
      },
    );

/// A comic in the local library.
class LocalReaderBook implements ReaderBook {
  final Comic comic;
  final AppDatabase db;

  /// Where the comic is.
  final LibraryStore store;

  /// The library's label focus (which of series or title leads).
  final LabelFocus labelFocus;

  LocalReaderBook(this.comic, this.db, this.store, {this.labelFocus = LabelFocus.series});

  // port: local_reader.py _fetch_and_load: the detail view's labels when
  // the comic has a series or title, else the file name without extension.
  bool get _hasMeta => (comic.series?.trim().isNotEmpty ?? false) || (comic.title?.trim().isNotEmpty ?? false);

  ({String primary, String secondary}) get _labels => generateComicLabels({
        'series': comic.series,
        'issue': comic.issue,
        'volume': comic.volume,
        'year': comic.year,
        'title': comic.title,
      }, labelFocus);

  @override
  String get title => _hasMeta ? _labels.primary : _stem(comic.filePath);

  @override
  String? get subtitle => _hasMeta && _labels.secondary.isNotEmpty ? _labels.secondary : null;

  // port: local_reader.py _on_header_title_clicked: the library fields,
  // without the title, series and page lines the header already gives.
  @override
  BookInfo get info {
    final data = formatLibraryMetadata(libraryMetaOf(comic))
      ..remove('title')
      ..remove('series')
      ..remove('pages');
    return BookInfo(data, LocalBookCover(comic.filePath));
  }

  @override
  Future<OpenedBook> open() async {
    final opened = await store.open(comic.filePath);
    final archive = await openComicArchiveFrom(opened.ref, release: opened.release);
    if (archive.pages.isEmpty) {
      await archive.close();
      throw const ReaderBookException('This archive has no pages.');
    }
    final source = ArchivePageSource(archive, title: title);
    // The saved page as it is now: the comic may have been read since this
    // book was made (the reader going back to a book it just left).
    final row = await (db.select(db.comics)..where((c) => c.id.equals(comic.id))).getSingleOrNull();
    return OpenedBook(source, (row ?? comic).currentPage.clamp(0, source.pageCount - 1));
  }

  // port: local_reader.py _on_page_changed (local_db.update_progress)
  @override
  void savePosition(int index, int pageCount) =>
      db.updateComicProgress(comic.id, index);

  @override
  Future<void> close() async {}
}

/// Link relations a server may use for reading progression.
// port: feed_reader.py _discover_progression_url (_PROG_RELS)
const Set<String> kProgressionRels = {
  'http://opds-spec.org/rel/progression',
  'http://opds-spec.org/progression',
  'http://readium.org/rel/progression',
  'http://readium.org/progression',
  'http://librarysimplified.org/terms/rel/state',
  'http://www.cantook.com/api/progression',
};

/// Joins the parts of a streamed book's subtitle: the reader shows it on
/// one line.
const String kReaderSubtitleJoiner = ' · ';

/// A book streamed page by page from an OPDS server.
class StreamReaderBook implements ReaderBook {
  final core.Publication publication;
  final String? manifestUrl;

  /// The feed's URL; hrefs resolve against it as in the Python app
  /// (FeedProfile.get_base_url).
  final String feedUrl;
  final FeedAuth auth;
  final String deviceId;

  /// The feed's copy of the publication. When opening fetches the full
  /// manifest (for the pages), the info is upgraded from it as the detail
  /// page does (mergeManifest), at no extra cost. New in v2: Python's
  /// reader keeps the feed copy's info.
  final core.Publication? feedCopy;

  /// The catalog's Label Focus is Series: the title led by the book's
  /// series and number ([seriesFirstHeading]).
  final bool seriesFirst;

  BookInfo _info;
  @override
  BookInfo get info => _info;

  StreamReaderBook({
    required this.publication,
    required this.manifestUrl,
    required this.feedUrl,
    required this.auth,
    required this.deviceId,
    BookInfo info = const BookInfo({}),
    this.feedCopy,
    this.seriesFirst = false,
  }) : _info = info;

  late final Dio _dio = createOpdsDio(auth);
  late final ProgressionSync _sync = ProgressionSync(_dio, deviceId);
  List<core.Link> _order = const [];
  String? _progressionUrl;
  String? _progressionRel;

  String get _base => feedUrl.replaceFirst(RegExp(r'/+$'), '');

  /// The title and subtitle led by the series (Label Focus: Series), or
  /// null for the server's.
  ({String title, String subtitle})? get _seriesFirst {
    final m = publication.metadata;
    final title = m?.title;
    return seriesFirst && title != null
        ? seriesFirstHeading(title, m?.subtitle, seriesOfBook(m), joiner: kReaderSubtitleJoiner)
        : null;
  }

  @override
  String get title => _seriesFirst?.title ?? publication.metadata?.title ?? 'Unknown Book';

  /// Series first: the server's title (and subtitle). Else the server's
  /// subtitle, then the series and number where the title doesn't name
  /// them.
  @override
  String? get subtitle {
    if (_seriesFirst case final lead?) return lead.subtitle;
    final m = publication.metadata;
    return sentSubtitleLine(m?.title, m?.subtitle, seriesOfBook(m), joiner: kReaderSubtitleJoiner);
  }

  // port: feed_reader.py _discover_progression_url
  (String, String)? _findProgression(List<core.Link>? links) {
    for (final link in links ?? const <core.Link>[]) {
      for (final r in link.rels) {
        final href = link.href;
        if (kProgressionRels.contains(r) && href != null && href.isNotEmpty) return (urljoin(_base, href), r);
      }
    }
    return null;
  }

  void _setProgression((String, String)? found) {
    if (found == null) return;
    _progressionUrl = found.$1;
    _progressionRel = found.$2;
  }

  // port: feed_reader.py load_manifest, _fetch_and_load
  @override
  Future<OpenedBook> open() async {
    _setProgression(_findProgression(publication.links));

    // A reading order already in the publication (OPDS 1.2 / PSE) comes
    // first; otherwise fetch the manifest (OPDS 2).
    if (publication.readingOrder?.isNotEmpty ?? false) {
      _order = publication.readingOrder!;
    } else if (manifestUrl != null && manifestUrl!.isNotEmpty) {
      final r = await _dio.get<String>(manifestUrl!, options: Options(responseType: ResponseType.plain));
      final data = jsonDecode(r.data ?? '');
      if (data is Map<String, dynamic>) {
        _order = _links(data['readingOrder']);
        _setProgression(_findProgression(_links(data['links'])));
        _upgradeInfo(data);
      }
    }
    if (_order.isEmpty) throw const ReaderBookException('No pages found in manifest.');

    var start = 0;
    if (_progressionUrl != null) {
      final prog = await _sync.getProgression(_progressionUrl!, const {});
      if (prog != null) {
        final loc = ProgressionSync.extractLocations(prog);
        final (pct, pos) = (loc.key, loc.value);
        if (pos != null && pos > 0) {
          start = pos - 1;
        } else if (pct != null) {
          start = (pct * _order.length).toInt();
        }
        start = start.clamp(0, _order.length - 1);
      }
    }

    final urls = [for (final l in _order) urljoin(_base, l.href ?? '')];
    return OpenedBook(StreamPageSource(_dio, urls, title: title), start);
  }

  void _upgradeInfo(Map<String, dynamic> manifest) {
    final copy = feedCopy;
    final full = copy == null ? null : core.Publication.fromJson(manifest);
    if (copy == null || full == null) return;
    _info = BookInfo(formatOpdsPublication(mergeManifest(copy, full)), _info.cover);
  }

  // port: feed_reader.py _on_page_changed
  @override
  void savePosition(int index, int pageCount) {
    final url = _progressionUrl;
    if (url == null || _order.isEmpty || index >= _order.length) return;
    final item = _order[index];
    _sync.updateProgression(
      endpoint: url,
      headers: const {},
      fraction: pageCount > 1 ? index / (pageCount - 1) : 0.0,
      title: item.title ?? 'Page ${index + 1}',
      href: item.href,
      position: index + 1,
      contentType: item.type ?? 'image/jpeg',
      rel: _progressionRel,
    );
  }

  /// Sends the last position now rather than after the debounce, and
  /// completes when the server has it.
  Future<void> flushProgress() => _sync.flush();

  // The last position is sent now (not after the debounce) so a detail page
  // can read it back. The client is not closed: its idle connections time
  // out on their own.
  @override
  Future<void> close() => flushProgress();
}
