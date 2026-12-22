// What the one reader screen reads: a local comic or a streamed OPDS book.
// The screen, viewport and every reader feature are shared; a book only says
// how its pages are found, where reading starts, and where progress goes.
//
// port: ui/base_reader.py (BaseReaderView: _load_page_pixmap /
//       _on_page_changed hooks), ui/views/local_reader.py,
//       ui/views/feed_reader.py

import 'dart:convert';

import 'package:dio/dio.dart';

import '../../core/metadata/comic_labels.dart';
import '../../core/util/url.dart';
import '../api/progression_sync.dart';
import '../archive/comic_archive.dart';
import '../local/database.dart';
import '../models/opds.dart';
import '../opds/opds_http.dart';
import 'page_source.dart';
import 'stream_page_source.dart';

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
List<Link> _links(Object? list) =>
    list is List ? [for (final l in list) if (l is Map<String, dynamic>) Link.fromJson(l)] : const [];

String _fileName(String path) => path.split(RegExp(r'[/\\]')).last;

/// Python `Path.stem`: the file name without its last extension.
String _stem(String path) {
  final name = _fileName(path);
  final dot = name.lastIndexOf('.');
  return dot > 0 ? name.substring(0, dot) : name;
}

/// A comic in the local library.
class LocalReaderBook implements ReaderBook {
  final Comic comic;
  final AppDatabase db;

  /// The library's label focus (which of series or title leads).
  final LabelFocus labelFocus;

  LocalReaderBook(this.comic, this.db, {this.labelFocus = LabelFocus.series});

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

  @override
  Future<OpenedBook> open() async {
    final archive = await openComicArchive(comic.filePath);
    if (archive.pages.isEmpty) {
      await archive.close();
      throw const ReaderBookException('This archive has no pages.');
    }
    final source = ArchivePageSource(archive, title: title);
    return OpenedBook(source, comic.currentPage.clamp(0, source.pageCount - 1));
  }

  // port: local_reader.py _on_page_changed (local_db.update_progress)
  @override
  void savePosition(int index, int pageCount) =>
      db.updateComicProgress(comic.id, index, DateTime.now().millisecondsSinceEpoch.toDouble());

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

/// A book streamed page by page from an OPDS server.
class StreamReaderBook implements ReaderBook {
  final Publication publication;
  final String? manifestUrl;

  /// The feed's URL; hrefs resolve against it as in the Python app
  /// (FeedProfile.get_base_url).
  final String feedUrl;
  final FeedAuth auth;
  final String deviceId;

  StreamReaderBook({
    required this.publication,
    required this.manifestUrl,
    required this.feedUrl,
    required this.auth,
    required this.deviceId,
  });

  late final Dio _dio = createOpdsDio(auth);
  late final ProgressionSync _sync = ProgressionSync(_dio, deviceId);
  List<Link> _order = const [];
  String? _progressionUrl;
  String? _progressionRel;

  String get _base => feedUrl.replaceFirst(RegExp(r'/+$'), '');

  @override
  String get title => publication.metadata?.title ?? 'Unknown Book';

  @override
  String? get subtitle => publication.metadata?.subtitle;

  // port: feed_reader.py _discover_progression_url
  (String, String)? _findProgression(List<Link>? links) {
    for (final link in links ?? const <Link>[]) {
      final rel = link.rel;
      final rels = rel is String ? [rel] : (rel is List ? rel.map((r) => r.toString()) : const <String>[]);
      for (final r in rels) {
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
