import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:archive/archive.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/library/library_store.dart';
import 'package:comiccatcher_flutter/data/local/comicbox.dart';
import 'package:comiccatcher_flutter/data/local/library_scanner.dart';

void createMockCbz(String path, {String? xmlContent, String? metronXml}) {
  final archive = Archive();
  
  if (xmlContent != null) {
    final xmlBytes = utf8.encode(xmlContent);
    archive.addFile(ArchiveFile('ComicInfo.xml', xmlBytes.length, xmlBytes));
  }
  if (metronXml != null) {
    final xmlBytes = utf8.encode(metronXml);
    archive.addFile(ArchiveFile('MetronInfo.xml', xmlBytes.length, xmlBytes));
  }
  
  // Two dummy image pages
  archive.addFile(ArchiveFile('page_01.jpg', kMockPage1.length, kMockPage1));
  archive.addFile(ArchiveFile('page_02.jpg', kMockPage2.length, kMockPage2));
  
  File(path).writeAsBytesSync(ZipEncoder().encode(archive));
}

const List<int> kMockPage1 = [0, 1, 2, 3];
const List<int> kMockPage2 = [4, 5, 6, 7];

const String kMockComicInfo = '''<?xml version="1.0" encoding="utf-8"?>
<ComicInfo>
  <Title>Swamp Thing #57</Title>
  <Series>Swamp Thing</Series>
  <Number>57</Number>
  <Volume>2</Volume>
  <Year>1987</Year>
  <Month>2</Month>
  <Publisher>DC Comics</Publisher>
  <Summary>Swamp Thing goes to outer space.</Summary>
  <Writer>Alan Moore</Writer>
  <Penciller>Rick Veitch</Penciller>
  <Inker>Alfredo Alcala</Inker>
  <Colorist>Tatjana Wood</Colorist>
  <Letterer>John Costanza</Letterer>
  <CoverArtist>Rick Veitch</CoverArtist>
</ComicInfo>''';

void main() {
  late Directory tempDir;
  late AppDatabase db;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('comiccatcher_test');
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  group('readComic', () {
    test('a CBZ: page count, ComicInfo.xml, and the first page as the cover', () async {
      final cbzPath = p.join(tempDir.path, 'test_comic.cbz');
      createMockCbz(cbzPath, xmlContent: kMockComicInfo);

      final readout = await readComic(PathSourceRef(cbzPath));
      expect(readout.pageCount, equals(2));
      expect(readout.cover, equals(kMockPage1));
      expect(readout.comicInfoXml, contains('Swamp Thing #57'));
    });

    test('a CBZ with MetronInfo.xml: read beside ComicInfo.xml', () async {
      final cbzPath = p.join(tempDir.path, 'metron.cbz');
      const metron = '<MetronInfo><Series><Name>Daredevil</Name></Series></MetronInfo>';
      createMockCbz(cbzPath, xmlContent: kMockComicInfo, metronXml: metron);

      final readout = await readComic(PathSourceRef(cbzPath));
      expect(readout.metronInfoXml, metron);
      expect(readout.comicInfoXml, contains('Swamp Thing #57'));
      expect(readout.pageCount, 2, reason: 'neither XML is a page');
    });

    // Read natively: no unrar or 7z needed (Android has neither).
    for (final f in Directory('test/fixtures/archives').listSync().whereType<File>()) {
      test('${p.basename(f.path)}: pages, cover and ComicInfo.xml', () async {
        final readout = await readComic(PathSourceRef(f.path));
        expect(readout.pageCount, greaterThan(0));
        expect(readout.cover, isNotEmpty);
        expect(readout.comicInfoXml, contains('<Title>Fixture</Title>'));
      });
    }
  });

  group('LibraryScanner Tests', () {
    test('Scans directory, inserts files, parses metadata and cleans up missing', () async {
      final swampThingCbz = p.join(tempDir.path, 'Swamp Thing #57 (1987).cbz');
      createMockCbz(swampThingCbz, xmlContent: kMockComicInfo);

      final fallbackCbz = p.join(tempDir.path, 'Simple Book #5 (2026).cbz');
      createMockCbz(fallbackCbz);

      final scanner = LibraryScanner(db: db, libraryDir: tempDir.path);
      final progress = <(int, int, ScanPhase)>[];
      scanner.onProgress = (current, total, phase) => progress.add((current, total, phase));

      // Run first scan
      final changed = await scanner.scan();
      expect(changed, isTrue);
      expect(progress, [
        (0, 0, ScanPhase.discovering),
        (1, 2, ScanPhase.updating),
        (2, 2, ScanPhase.updating),
        (2, 2, ScanPhase.done),
      ], reason: 'its stages, for the library screen to word');

      final comics = await db.getAllComics();
      expect(comics.length, equals(2));

      // Verify Swamp Thing metadata (XML parsed)
      final swampComic = comics.firstWhere((c) => c.filePath == swampThingCbz);
      expect(swampComic.title, equals('Swamp Thing #57'));
      expect(swampComic.series, equals('Swamp Thing'));
      expect(swampComic.issue, equals('57'));
      expect(swampComic.volume, equals('2'));
      expect(swampComic.year, equals('1987'));
      expect(swampComic.publisher, equals('DC Comics'));
      expect(swampComic.writer, equals('Alan Moore'));
      expect(swampComic.penciller, equals('Rick Veitch'));
      expect(swampComic.pageCount, equals(2));

      // Verify fallback metadata (Filename parsed)
      final fallbackComic = comics.firstWhere((c) => c.filePath == fallbackCbz);
      expect(fallbackComic.title, equals('Simple Book #5 (2026)'));
      expect(fallbackComic.series, equals('Simple Book'));
      expect(fallbackComic.issue, equals('5'));
      expect(fallbackComic.year, equals('2026'));
      expect(fallbackComic.pageCount, equals(2));

      // Remove the fallback comic file
      File(fallbackCbz).deleteSync();

      // Scan again and check that it cleans up missing files from the DB
      final scan2Changed = await scanner.scan();
      expect(scan2Changed, isTrue);

      final comics2 = await db.getAllComics();
      expect(comics2.length, equals(1));
      expect(comics2.first.filePath, equals(swampThingCbz));
    });

    test('the library folder moved (an iOS install, a renamed folder): progress and covers follow', () async {
      final old = Directory(p.join(tempDir.path, 'old', 'ComicCatcher'))..createSync(recursive: true);
      Directory(p.join(old.path, 'Series')).createSync();
      createMockCbz(p.join(old.path, 'Series', 'A #1.cbz'));
      createMockCbz(p.join(old.path, 'B #2.cbz'));
      final scanner = LibraryScanner(db: db, libraryDir: old.path);
      await scanner.scan();
      final a = (await db.getAllComics()).firstWhere((c) => c.filePath.endsWith('A #1.cbz'));
      await db.updateComicProgress(a.id, 7);

      // The folder moves up and to another place; the scan finds it there.
      final moved = Directory(p.join(tempDir.path, 'new'));
      old.renameSync(moved.path);
      final followed = <(String, String)>[];
      scanner
        ..libraryDir = moved.path
        ..onMoved = (from, to) async => followed.add((from, to));
      expect(await scanner.scan(), isTrue);

      final comics = await db.getAllComics();
      expect(comics.map((c) => c.filePath).toSet(),
          {p.join(moved.path, 'Series', 'A #1.cbz'), p.join(moved.path, 'B #2.cbz')});
      expect(comics.firstWhere((c) => c.filePath.endsWith('A #1.cbz')).currentPage, 7, reason: 'progress kept');
      expect(followed, hasLength(2), reason: 'each cover follows its comic');
    });
  });

  group('pairMovedComics', () {
    test('a row pairs with the file whose inside path ends it', () {
      expect(
          pairMovedComics(
            missing: ['/c/OLD/Documents/ComicCatcher/Series/A.cbz', '/c/OLD/Documents/ComicCatcher/B.cbz'],
            found: {'/c/NEW/Documents/Series/A.cbz': 'Series/A.cbz', '/c/NEW/Documents/B.cbz': 'B.cbz'},
          ),
          {
            '/c/OLD/Documents/ComicCatcher/Series/A.cbz': '/c/NEW/Documents/Series/A.cbz',
            '/c/OLD/Documents/ComicCatcher/B.cbz': '/c/NEW/Documents/B.cbz',
          });
    });

    test('only whole path parts match: XA.cbz is not A.cbz', () {
      expect(pairMovedComics(missing: ['/old/XA.cbz'], found: {'/new/A.cbz': 'A.cbz'}), isEmpty);
    });

    test('nothing ambiguous pairs: two rows one file could be, or two files one row could be', () {
      expect(pairMovedComics(missing: ['/one/A.cbz', '/two/A.cbz'], found: {'/new/A.cbz': 'A.cbz'}), isEmpty);
      expect(
          pairMovedComics(missing: ['/old/S/A.cbz'], found: {'/new/S/A.cbz': 'S/A.cbz', '/new/A.cbz': 'A.cbz'}),
          isEmpty,
          reason: 'the row ends in both S/A.cbz and A.cbz');
    });

    test('Windows separators in a row match the inside path', () {
      expect(pairMovedComics(missing: [r'C:\old\S\A.cbz'], found: {r'D:\new\S\A.cbz': 'S/A.cbz'}),
          {r'C:\old\S\A.cbz': r'D:\new\S\A.cbz'});
    });
  });
}
