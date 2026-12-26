// PDF comics through the same opener as archives: pages rendered by pdfrx.

import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:comiccatcher_flutter/data/archive/comic_archive.dart';
import 'package:comiccatcher_flutter/data/archive/pdf_archive.dart';
import 'package:comiccatcher_flutter/data/library/library_store.dart';
import 'package:comiccatcher_flutter/data/local/comicbox.dart';
import 'package:comiccatcher_flutter/data/reader/page_source.dart';
import 'package:ffi/ffi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdfrx/pdfrx.dart' show Pdfrx;

/// PDFium as pdfrx's build hook leaves it for this platform (Linux).
const String kTestPdfium = 'build/native_assets/linux/libpdfium.so';

/// Enough padding that PDFium's first read of a file doesn't reach past it.
const int kTestPdfPadding = 8 * 1024 * 1024;

/// A minimal PDF of [sizes] pages (in points), each a filled rectangle;
/// with document [info] and [attachments] (embedded files) if given, after
/// [padding] bytes of unused stream (so PDFium must read on to reach them).
Uint8List minimalPdf(List<(int, int)> sizes,
    {Map<String, String> info = const {}, Map<String, String> attachments = const {}, int padding = 0}) {
  final objects = <String>[''];
  final kids = [for (var i = 0; i < sizes.length; i++) '${3 + 2 * i} 0 R'].join(' ');
  objects.add('<< /Type /Pages /Kids [$kids] /Count ${sizes.length} >>');
  for (var i = 0; i < sizes.length; i++) {
    final (w, h) = sizes[i];
    const content = '0 0 1 rg 10 10 50 50 re f';
    objects.add('<< /Type /Page /Parent 2 0 R /MediaBox [0 0 $w $h] /Contents ${4 + 2 * i} 0 R >>');
    objects.add('<< /Length ${content.length} >>\nstream\n$content\nendstream');
  }
  if (padding > 0) objects.add('<< /Length $padding >>\nstream\n${'x' * padding}\nendstream');
  final names = <String>[];
  attachments.forEach((name, text) {
    objects.add('<< /Type /EmbeddedFile /Length ${text.length} >>\nstream\n$text\nendstream');
    objects.add('<< /Type /Filespec /F ($name) /UF ($name) /EF << /F ${objects.length} 0 R >> >>');
    names.add('($name) ${objects.length} 0 R');
  });
  objects[0] = names.isEmpty
      ? '<< /Type /Catalog /Pages 2 0 R >>'
      : '<< /Type /Catalog /Pages 2 0 R /Names << /EmbeddedFiles << /Names [${names.join(' ')}] >> >> >>';
  var infoRef = '';
  if (info.isNotEmpty) {
    objects.add('<< ${info.entries.map((e) => '/${e.key} (${e.value})').join(' ')} >>');
    infoRef = ' /Info ${objects.length} 0 R';
  }
  final out = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[];
  for (var i = 0; i < objects.length; i++) {
    offsets.add(out.length);
    out.write('${i + 1} 0 obj\n${objects[i]}\nendobj\n');
  }
  final xref = out.length;
  out.write('xref\n0 ${objects.length + 1}\n0000000000 65535 f \n');
  for (final o in offsets) {
    out.write('${o.toString().padLeft(10, '0')} 00000 n \n');
  }
  out.write('trailer\n<< /Size ${objects.length + 1} /Root 1 0 R$infoRef >>\nstartxref\n$xref\n%%EOF\n');
  return Uint8List.fromList(ascii.encode(out.toString()));
}

final _libc = DynamicLibrary.process();
final _open = _libc.lookupFunction<Int32 Function(Pointer<Utf8>, Int32), int Function(Pointer<Utf8>, int)>('open');
final _close = _libc.lookupFunction<Int32 Function(Int32), int Function(int)>('close');

/// [path] opened read-only by libc, as Android hands out a document.
int _openFd(String path) {
  final c = path.toNativeUtf8();
  try {
    return _open(c, 0);
  } finally {
    malloc.free(c);
  }
}

void main() {
  setUpAll(() async {
    // pdfrx asks the platform for a cache folder unless one is set; tests
    // have no platform.
    Pdfrx.cacheDirectoryPath = (await Directory.systemTemp.createTemp('pdfrx_cache')).path;
    // Tests don't get the app's bundled PDFium; the build hook leaves it here.
    expect(File(kTestPdfium).existsSync(), isTrue, reason: '$kTestPdfium: run flutter pub get / a build first');
    Pdfrx.pdfiumModulePath = kTestPdfium;
  });

  test('BMP: a 32-bit top-down header over the pixels', () async {
    final pixels = Uint8List.fromList(List.filled(3 * 2 * 4, 0x80));
    final bmp = bgraToBmp(3, 2, pixels);
    expect(ascii.decode(bmp.sublist(0, 2)), 'BM');
    expect(bmp.length, 54 + pixels.length);
    expect(await imageSize(bmp), (3, 2));
  });

  test('a PDF opens like an archive: its pages, rendered kPdfPageWidth wide', () async {
    final dir = await Directory.systemTemp.createTemp('pdf_archive_test');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/Two Pages.PDF')..writeAsBytesSync(minimalPdf([(400, 600), (300, 300)]));
    final archive = await openComicArchive(file.path);
    expect(archive.pages, [pdfPageName(0), pdfPageName(1)]);
    expect(await imageSize(await archive.page(0)), (kPdfPageWidth, kPdfPageWidth * 600 ~/ 400));
    expect(await imageSize(await archive.page(1, prefetch: true)), (kPdfPageWidth, kPdfPageWidth));
    expect(await archive.entry('ComicInfo.xml'), isNull);
    await archive.close();
  });

  test("the library's readout: page count and a small PNG cover, no ComicInfo", () async {
    final dir = await Directory.systemTemp.createTemp('pdf_archive_test');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/Two Pages.pdf')..writeAsBytesSync(minimalPdf([(400, 600), (300, 300)]));
    final readout = await readComic(PathSourceRef(file.path));
    expect(readout.pageCount, 2);
    expect(readout.comicInfoXml, isNull);
    expect(ascii.decode(readout.cover!.sublist(1, 4)), 'PNG');
    expect(await imageSize(readout.cover!), (kPdfCoverWidth, kPdfCoverWidth * 600 ~/ 400));
  });

  test("a PDF's own metadata: its document info and an embedded ComicInfo.xml", () async {
    final dir = await Directory.systemTemp.createTemp('pdf_archive_test');
    addTearDown(() => dir.delete(recursive: true));
    const xml = '<ComicInfo><Series>Embedded</Series><Number>6</Number></ComicInfo>';
    final file = File('${dir.path}/Tagged.pdf')
      ..writeAsBytesSync(minimalPdf([(400, 600)],
          info: {'Title': 'Info Title', 'Author': 'An Author', 'Producer': 'ignored'}, attachments: {'ComicInfo.xml': xml}));
    final archive = await openComicArchive(file.path) as PdfComicArchive;
    expect(archive.info, {'Title': 'Info Title', 'Author': 'An Author'});
    expect(archive.entryNames, [pdfPageName(0), 'ComicInfo.xml']);
    expect(archive.pages, [pdfPageName(0)]);
    expect(utf8.decode((await archive.entry('ComicInfo.xml'))!), xml);
    await archive.close();

    final readout = await readComic(PathSourceRef(file.path));
    expect(readout.comicInfoXml, xml);
    expect(readout.pdfInfo['Title'], 'Info Title');
  });

  test("metadata past PDFium's first read, by path and by handle: no crash", () async {
    // Read through the handle route's Dart callback from the main isolate,
    // PDFium aborted the app ("Cannot invoke native callback from a
    // different isolate"); a path is read by PDFium itself.
    final dir = await Directory.systemTemp.createTemp('pdf_archive_test');
    addTearDown(() => dir.delete(recursive: true));
    const xml = '<ComicInfo><Series>Far</Series></ComicInfo>';
    final file = File('${dir.path}/Big.pdf')
      ..writeAsBytesSync(minimalPdf([(400, 600)],
          info: {'Title': 'Far Title'}, attachments: {'ComicInfo.xml': xml}, padding: kTestPdfPadding));
    final fd = _openFd(file.path);
    addTearDown(() => _close(fd));
    for (final ref in [PathSourceRef(file.path), FdSourceRef(fd, 'Big.pdf')]) {
      final archive = await openComicArchiveFrom(ref) as PdfComicArchive;
      expect(archive.info, {'Title': 'Far Title'}, reason: '$ref');
      expect(archive.entryNames, ['page_1', 'ComicInfo.xml'], reason: '$ref');
      expect(utf8.decode((await archive.entry('ComicInfo.xml'))!), xml, reason: '$ref');
      expect(await archive.page(0), isNotEmpty, reason: '$ref');
      await archive.close();
    }
  });

  test('a broken PDF is an archive error', () async {
    final dir = await Directory.systemTemp.createTemp('pdf_archive_test');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/broken.pdf')..writeAsStringSync('not a pdf');
    expect(() => openComicArchive(file.path), throwsA(isA<ComicArchiveException>()));
  });
}
