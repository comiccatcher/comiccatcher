import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:archive/archive.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/local/archive_reader.dart';
import 'package:comiccatcher_flutter/data/local/library_scanner.dart';

void createMockCbz(String path, {String? xmlContent}) {
  final archive = Archive();
  
  if (xmlContent != null) {
    final xmlBytes = utf8.encode(xmlContent);
    archive.addFile(ArchiveFile('ComicInfo.xml', xmlBytes.length, xmlBytes));
  }
  
  // Add a dummy image page
  final dummyImgBytes = [0, 1, 2, 3];
  archive.addFile(ArchiveFile('page_01.jpg', dummyImgBytes.length, dummyImgBytes));
  archive.addFile(ArchiveFile('page_02.jpg', dummyImgBytes.length, dummyImgBytes));
  
  final zipData = ZipEncoder().encode(archive);
  if (zipData != null) {
    File(path).writeAsBytesSync(zipData);
  }
}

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

  group('ArchiveReader Tests', () {
    test('Lists files and extracts bytes and xml metadata from CBZ', () async {
      final cbzPath = p.join(tempDir.path, 'test_comic.cbz');
      createMockCbz(cbzPath, xmlContent: kMockComicInfo);

      // List pages
      final pages = await ArchiveReader.listPages(cbzPath);
      expect(pages.length, equals(2));
      expect(pages[0], equals('page_01.jpg'));
      expect(pages[1], equals('page_02.jpg'));

      // Read page bytes
      final bytes = await ArchiveReader.readPageBytes(cbzPath, 'page_02.jpg');
      expect(bytes, isNotNull);
      expect(bytes!.length, equals(4));

      // Read ComicInfo
      final xmlText = await ArchiveReader.readComicInfo(cbzPath);
      expect(xmlText, isNotNull);
      expect(xmlText, contains('Swamp Thing #57'));
    });
  });

  group('LibraryScanner Tests', () {
    test('Scans directory, inserts files, parses metadata and cleans up missing', () async {
      final swampThingCbz = p.join(tempDir.path, 'Swamp Thing #57 (1987).cbz');
      createMockCbz(swampThingCbz, xmlContent: kMockComicInfo);

      final fallbackCbz = p.join(tempDir.path, 'Simple Book #5 (2026).cbz');
      createMockCbz(fallbackCbz);

      final scanner = LibraryScanner(db: db, libraryDir: tempDir.path);
      
      // Run first scan
      final changed = await scanner.scan();
      expect(changed, isTrue);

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
  });
}
