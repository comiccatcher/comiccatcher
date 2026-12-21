// The archive layer against comicbox (Python app) goldens, for every
// format: same pages, same order, same bytes.

import 'dart:convert';
import 'dart:io';

import 'package:comiccatcher_flutter/core/archive/page_order.dart';
import 'package:comiccatcher_flutter/data/archive/comic_archive.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

const _fixtures = 'test/fixtures/archives';
const _goldens = 'test/fixtures/golden/archives';

void main() {
  final goldens = Directory(_goldens).listSync().whereType<File>().where((f) => f.path.endsWith('.json')).toList()
    ..sort((a, b) => a.path.compareTo(b.path));

  test('every fixture has a golden', () {
    final archives = Directory(_fixtures).listSync().whereType<File>().map((f) => f.uri.pathSegments.last).toSet();
    expect(goldens.map((g) => g.uri.pathSegments.last.replaceFirst(RegExp(r'\.json$'), '')).toSet(), archives);
  });

  for (final g in goldens) {
    final golden = jsonDecode(g.readAsStringSync()) as Map<String, dynamic>;
    final file = golden['file'] as String;
    test('$file: pages, order and bytes match the Python app', () async {
      final a = await openComicArchive('$_fixtures/$file');
      addTearDown(a.close);
      expect(a.pages, List<String>.from(golden['pages']));
      final hashes = Map<String, String>.from(golden['sha256']);
      for (var i = 0; i < a.pages.length; i++) {
        final bytes = await a.page(i);
        expect(sha256.convert(bytes).toString(), hashes[a.pages[i]], reason: a.pages[i]);
      }
      final info = await a.entry('ComicInfo.xml');
      expect(utf8.decode(info!), contains('<Title>Fixture</Title>'));
    });
  }

  test('pages the reader needs now jump ahead of read-ahead', () async {
    final a = await openComicArchive('$_fixtures/solid.cb7');
    addTearDown(a.close);
    final order = <int>[];
    final reads = [
      for (var i = 1; i < a.pages.length; i++) a.page(i, prefetch: true).then((_) => order.add(i)),
    ];
    reads.add(a.page(0).then((_) => order.add(0)));
    await Future.wait(reads);
    // Page 1 may already be with the worker; page 0 is served next.
    expect(order.indexOf(0), lessThanOrEqualTo(1), reason: '$order');
  });

  test('the same page asked for twice is read once and shared', () async {
    final a = await openComicArchive('$_fixtures/rar5.cbr');
    addTearDown(a.close);
    final x = a.page(3, prefetch: true);
    final y = a.page(3);
    expect(await x, same(await y));
  });

  test('missing entries, bad files and closed archives', () async {
    final a = await openComicArchive('$_fixtures/deflate.cbz');
    expect(await a.entry('nope.jpg'), isNull);
    expect(() => a.page(99), throwsRangeError);
    await a.close();
    expect(a.page(0), throwsA(isA<ComicArchiveException>()));

    final notArchive = File('${Directory.systemTemp.createTempSync().path}/x.cbz')..writeAsStringSync('hello');
    expect(openComicArchive(notArchive.path), throwsA(isA<ComicArchiveException>()));
  });

  group('page order (comicbox rules)', () {
    test('case-insensitive, no natural sort, filtered', () {
      expect(
        comicPageNames(['b.PNG', 'A.jpg', 'page10.jpg', 'page2.jpg', 'x/.hidden.jpg', '__MACOSX/a.jpg', 'c.bmp', 'd.txt']),
        ['A.jpg', 'b.PNG', 'page10.jpg', 'page2.jpg'],
      );
    });
    test('names equal apart from case keep archive order', () {
      expect(comicPageNames(['a.jpg', 'A.jpg']), ['a.jpg', 'A.jpg']);
      expect(comicPageNames(['A.jpg', 'a.jpg']), ['A.jpg', 'a.jpg']);
      // Past 32 items Dart's sort is no longer insertion sort (unstable).
      final many = [for (var i = 0; i < 200; i++) ['p.jpg', 'P.jpg', 'q.jpg', 'Q.jpg'][(i * 7) % 4]];
      final want = [...many.where((n) => n.toLowerCase() == 'p.jpg'), ...many.where((n) => n.toLowerCase() == 'q.jpg')];
      expect(comicPageNames(many), want);
    });
    test('code point order like Python, also beyond the BMP', () {
      // U+1F600 (surrogates D83D DE00) sorts after U+FFFD in Python.
      expect(comicPageNames(['\u{1F600}.jpg', '\uFFFD.jpg']), ['\uFFFD.jpg', '\u{1F600}.jpg']);
    });
  });
}
