// PDF comics through the same opener as archives: pages rendered by pdfrx.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:comiccatcher_flutter/data/archive/comic_archive.dart';
import 'package:comiccatcher_flutter/data/archive/pdf_archive.dart';
import 'package:comiccatcher_flutter/data/library/library_store.dart';
import 'package:comiccatcher_flutter/data/local/comicbox.dart';
import 'package:comiccatcher_flutter/data/reader/page_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdfrx/pdfrx.dart' show Pdfrx;

/// PDFium as pdfrx's build hook leaves it for this platform (Linux).
const String kTestPdfium = 'build/native_assets/linux/libpdfium.so';

/// A minimal PDF of [sizes] pages (in points), each a filled rectangle.
Uint8List minimalPdf(List<(int, int)> sizes) {
  final objects = <String>['<< /Type /Catalog /Pages 2 0 R >>'];
  final kids = [for (var i = 0; i < sizes.length; i++) '${3 + 2 * i} 0 R'].join(' ');
  objects.add('<< /Type /Pages /Kids [$kids] /Count ${sizes.length} >>');
  for (var i = 0; i < sizes.length; i++) {
    final (w, h) = sizes[i];
    const content = '0 0 1 rg 10 10 50 50 re f';
    objects.add('<< /Type /Page /Parent 2 0 R /MediaBox [0 0 $w $h] /Contents ${4 + 2 * i} 0 R >>');
    objects.add('<< /Length ${content.length} >>\nstream\n$content\nendstream');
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
  out.write('trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\nstartxref\n$xref\n%%EOF\n');
  return Uint8List.fromList(ascii.encode(out.toString()));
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

  test('a broken PDF is an archive error', () async {
    final dir = await Directory.systemTemp.createTemp('pdf_archive_test');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/broken.pdf')..writeAsStringSync('not a pdf');
    expect(() => openComicArchive(file.path), throwsA(isA<ComicArchiveException>()));
  });
}
