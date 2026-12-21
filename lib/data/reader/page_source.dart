// Where the reader gets its pages: a local archive or a streamed OPDS
// book, behind one interface. Adds a byte-bounded page cache, page
// dimensions (read from the image header, without decoding) and read-ahead.
//
// port: ui/base_reader.py (page cache, prefetch of nearby pages)

import 'dart:collection';
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../archive/comic_archive.dart';

/// Pages read ahead of, and behind, the current one.
const int kPrefetchAhead = 2;
const int kPrefetchBehind = 1;

/// Encoded page bytes kept in memory per open book.
const int kPageCacheBytes = 96 * 1024 * 1024;

class PageImage {
  final Uint8List bytes;

  /// Natural size in pixels (from the image header).
  final int width;
  final int height;
  const PageImage(this.bytes, this.width, this.height);

  double get aspect => height == 0 ? 0 : width / height;
}

abstract interface class PageSource {
  String get title;
  int get pageCount;

  /// The page if it is already loaded.
  PageImage? peek(int index);

  Future<PageImage> page(int index, {bool prefetch = false});

  /// Starts loading the pages around [index] that are not loaded yet.
  void prefetchAround(int index);

  Future<void> close();
}

/// Reads the size of an encoded image without decoding its pixels.
Future<(int, int)> imageSize(Uint8List bytes) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  try {
    final d = await ui.ImageDescriptor.encoded(buffer);
    final size = (d.width, d.height);
    d.dispose();
    return size;
  } finally {
    buffer.dispose();
  }
}

/// The shared part of every page source: a byte-bounded LRU of loaded
/// pages, one load per page at a time, and read-ahead around the reader.
/// Subclasses only say how to fetch a page's bytes.
abstract class CachedPageSource implements PageSource {
  @override
  final String title;
  final int cacheBytes;

  CachedPageSource({required this.title, this.cacheBytes = kPageCacheBytes});

  final LinkedHashMap<int, PageImage> _cache = LinkedHashMap();
  final Map<int, Future<PageImage>> _loading = {};
  int _bytes = 0;

  /// Fetches the encoded bytes of page [index]. [prefetch] loads may be
  /// queued behind pages the reader is waiting for.
  Future<Uint8List> fetchBytes(int index, {required bool prefetch});

  /// Called when the reader now waits for a page that is still loading as a
  /// prefetch, so the source can move it ahead of other work.
  void promote(int index) {}

  @override
  PageImage? peek(int index) {
    final hit = _cache.remove(index);
    if (hit != null) _cache[index] = hit; // most recently used
    return hit;
  }

  @override
  Future<PageImage> page(int index, {bool prefetch = false}) {
    final hit = peek(index);
    if (hit != null) return Future.value(hit);
    final pending = _loading[index];
    if (pending != null) {
      if (!prefetch) promote(index);
      return pending;
    }
    final f = _load(index, prefetch);
    _loading[index] = f;
    return f;
  }

  Future<PageImage> _load(int index, bool prefetch) async {
    try {
      final bytes = await fetchBytes(index, prefetch: prefetch);
      final (w, h) = await imageSize(bytes);
      final img = PageImage(bytes, w, h);
      _put(index, img);
      return img;
    } finally {
      _loading.remove(index);
    }
  }

  void _put(int index, PageImage img) {
    _cache[index] = img;
    _bytes += img.bytes.length;
    while (_bytes > cacheBytes && _cache.length > 1) {
      final oldest = _cache.keys.first;
      _bytes -= _cache.remove(oldest)!.bytes.length;
    }
  }

  @override
  void prefetchAround(int index) {
    for (var d = 1; d <= kPrefetchAhead; d++) {
      _prefetch(index + d);
    }
    for (var d = 1; d <= kPrefetchBehind; d++) {
      _prefetch(index - d);
    }
  }

  void _prefetch(int i) {
    if (i < 0 || i >= pageCount || _cache.containsKey(i) || _loading.containsKey(i)) return;
    page(i, prefetch: true).ignore();
  }
}

/// Pages from a local comic archive.
class ArchivePageSource extends CachedPageSource {
  final ComicArchive archive;

  ArchivePageSource(this.archive, {required super.title, super.cacheBytes});

  @override
  int get pageCount => archive.pages.length;

  @override
  Future<Uint8List> fetchBytes(int index, {required bool prefetch}) => archive.page(index, prefetch: prefetch);

  // Asking the archive again without prefetch moves it to the front.
  @override
  void promote(int index) => archive.page(index).ignore();

  @override
  Future<void> close() => archive.close();
}
