import 'package:comiccatcher_flutter/data/archive/comic_archive.dart';
import 'package:comiccatcher_flutter/data/reader/page_source.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<ArchivePageSource> open({int cacheBytes = kPageCacheBytes}) async {
    final a = await openComicArchive('test/fixtures/reader_book.cbz');
    final s = ArchivePageSource(a, title: 'Book', cacheBytes: cacheBytes);
    addTearDown(s.close);
    return s;
  }

  test('pages come with their natural size', () async {
    final s = await open();
    expect(s.pageCount, 6);
    final p0 = await s.page(0);
    expect((p0.width, p0.height), (200, 300));
    final spread = await s.page(3);
    expect((spread.width, spread.height), (400, 300));
  });

  test('read-ahead loads the neighbours', () async {
    final s = await open();
    await s.page(2);
    s.prefetchAround(2);
    await Future.wait([s.page(3), s.page(4), s.page(1)]);
    expect([for (var i = 0; i < 6; i++) s.peek(i) != null], [false, true, true, true, true, false]);
  });

  test('the cache keeps to its byte budget, dropping the least recently used', () async {
    final s = await open(cacheBytes: 1);
    await s.page(0);
    await s.page(1);
    expect(s.peek(0), isNull);
    expect(s.peek(1), isNotNull); // always keeps the latest
  });
}
