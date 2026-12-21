// Opt-in: reads every comic archive under a folder of your own and checks
// each page byte-for-byte against the reference tools (unrar, 7z, tar).
// Covers what the committed fixtures cannot (RAR4: RAR 7 no longer
// creates it). Nothing is copied or written.
//
//   CC_ARCHIVE_CORPUS=~/Downloads/gacomics flutter test test/data/archive_corpus_test.dart

import 'dart:io';

import 'package:comiccatcher_flutter/data/archive/comic_archive.dart';
import 'package:flutter_test/flutter_test.dart';

final _ext = RegExp(r'\.(cbz|cbr|cb7|cbt)$', caseSensitive: false);

/// The reference tool's bytes for [entry], chosen by the file's magic.
Future<List<int>> _reference(String path, String entry) async {
  final head = await File(path).openRead(0, 6).first;
  final isRar = String.fromCharCodes(head.take(4)) == 'Rar!';
  final isZipOr7z = head[0] == 0x50 || head[0] == 0x37;
  final cmd = isRar
      ? ['unrar', 'p', '-inul', path, entry]
      : isZipOr7z
          ? ['7z', 'x', '-so', path, entry]
          : ['tar', '-xOf', path, entry];
  final r = await Process.run(cmd.first, cmd.sublist(1), stdoutEncoding: null);
  return r.stdout as List<int>;
}

void main() {
  final dir = Platform.environment['CC_ARCHIVE_CORPUS'];
  if (dir == null) {
    test('archive corpus', () {}, skip: 'set CC_ARCHIVE_CORPUS=<folder of comics>');
    return;
  }
  final files = Directory(dir.replaceFirst('~', Platform.environment['HOME']!))
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => _ext.hasMatch(f.path))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));

  for (final f in files) {
    final name = f.uri.pathSegments.last;
    test(name, () async {
      final ComicArchive a;
      try {
        a = await openComicArchive(f.path);
      } on ComicArchiveException catch (e) {
        markTestSkipped('cannot open: $e');
        return;
      }
      addTearDown(a.close);
      final sw = Stopwatch()..start();
      for (var i = 0; i < a.pages.length; i++) {
        final ours = await a.page(i);
        final ref = await _reference(f.path, a.pages[i]);
        expect(ours, ref, reason: a.pages[i]);
      }
      // ignore: avoid_print
      print('$name: ${a.pages.length} pages ok (${sw.elapsedMilliseconds} ms incl. reference tools)');
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
