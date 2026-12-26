// Reading pages out of PDF comics: each page rendered to an image.
//
// port: comicbox's PDF support (PyMuPDF), used by ui/local_archive.py
// Backend: pdfrx (PDFium on every platform). PDFium runs on pdfrx's own
// background isolate; the file is read through the same positional source
// as archives (a path, or an Android granted folder's handle).

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:koni_archive/io.dart' as koni;
import 'package:pdfrx/pdfrx.dart';

import '../library/library_store.dart';
import 'comic_archive.dart';
import 'pdf_metadata.dart';

/// PDF comics' file extension.
const String kPdfExtension = '.pdf';

/// Pages are rendered this many pixels wide (a typical digital comic
/// page's width, so zooming stays as sharp as a CBZ's).
const int kPdfPageWidth = 2000;

/// The library's covers are rendered this many pixels wide and kept as PNG:
/// enough for the largest cover on a dense screen, ~1 MB on disk (a
/// [kPdfPageWidth] BMP would be ~15 MB).
const int kPdfCoverWidth = 800;

/// Whether [name] is a PDF, by its extension.
bool isPdfName(String name) => name.toLowerCase().endsWith(kPdfExtension);

/// The name of page [index] (from 0), as [ComicArchive.pages] lists it.
String pdfPageName(int index) => 'page_${index + 1}';

/// Opens the PDF [ref] reaches; [release] runs once it is closed (or fails
/// to open).
Future<ComicArchive> openPdfArchive(ComicSourceRef ref, {Future<void> Function()? release}) async {
  koni.ByteSource? source;
  try {
    await pdfrxFlutterInitialize();
    final PdfDocument doc;
    switch (ref) {
      // PDFium reads a file itself: through a Dart callback, each of the
      // thousands of small reads a complex PDF needs is a trip to the main
      // isolate (a magazine took 1.3 s to open instead of 0.2 s).
      case PathSourceRef(:final path):
        doc = await PdfDocument.openFile(path);
      // A handle only (an Android granted folder): read through the source.
      case FdSourceRef():
        final opened = source = await ref.open();
        doc = await PdfDocument.openCustom(
          read: (buffer, position, size) async {
            final count = math.min(size, opened.length - position);
            if (count <= 0) return 0;
            buffer.setAll(0, await opened.read(position, count));
            return count;
          },
          fileSize: opened.length,
          sourceName: ref.name,
        );
    }
    // Metadata is a bonus: a PDF whose info can't be read still opens.
    final metadata = await readPdfMetadata(doc).catchError((_) => PdfMetadata.none);
    return PdfComicArchive._(ref.name, doc, metadata, () async {
      await source?.close();
      await release?.call();
    });
  } catch (e) {
    await source?.close();
    await release?.call();
    if (e is ComicArchiveException) rethrow;
    throw ComicArchiveException('Can\'t open ${ref.name}: $e');
  }
}

/// A PDF's pages as a [ComicArchive]; [cover] gives the library's cover,
/// [info] its document info. Its embedded files (a ComicInfo.xml) are
/// entries after the pages.
class PdfComicArchive implements ComicArchive {
  @override
  final String name;
  final PdfDocument _doc;
  final PdfMetadata _metadata;
  final Future<void> Function() _release;
  @override
  final List<String> pages;
  bool _closed = false;

  PdfComicArchive._(this.name, this._doc, this._metadata, this._release)
      : pages = List.generate(_doc.pages.length, pdfPageName, growable: false);

  /// The document info entries that are set ([kPdfInfoKeys]).
  Map<String, String> get info => _metadata.info;

  @override
  List<String> get entryNames => [...pages, ..._metadata.attachments.where((n) => n.isNotEmpty)];

  @override
  Future<Uint8List> page(int index, {bool prefetch = false}) =>
      _render(index, kPdfPageWidth, (image) async => bgraToBmp(image.width, image.height, image.pixels));

  /// The first page, [kPdfCoverWidth] wide, as PNG (the library's cover).
  // port: api/library_scanner.py (the first page as the cover)
  Future<Uint8List> cover() => _render(0, kPdfCoverWidth, (image) async {
        final ui.Image picture = await image.createImage();
        try {
          final png = await picture.toByteData(format: ui.ImageByteFormat.png);
          if (png == null) throw ComicArchiveException('Can\'t make a cover for $name.');
          return png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes);
        } finally {
          picture.dispose();
        }
      });

  /// Page [index] drawn [width] pixels wide, handed to [encode].
  Future<Uint8List> _render(int index, int width, Future<Uint8List> Function(PdfImage) encode) async {
    if (_closed) throw ComicArchiveException('$name is closed.');
    final page = _doc.pages[index];
    final height = (width * page.height / page.width).round();
    final image = await page.render(
      width: width,
      height: height,
      fullWidth: width.toDouble(),
      fullHeight: height.toDouble(),
    );
    if (image == null) throw ComicArchiveException('Can\'t draw page ${index + 1} of $name.');
    try {
      return await encode(image);
    } finally {
      image.dispose();
    }
  }

  @override
  Future<Uint8List?> entry(String name, {bool prefetch = false}) async {
    if (_closed) throw ComicArchiveException('$name is closed.');
    final attachment = name.isEmpty ? -1 : _metadata.attachments.indexOf(name);
    if (attachment >= 0) return readPdfAttachment(_doc, attachment);
    final i = pages.indexOf(name);
    return i < 0 ? null : page(i, prefetch: prefetch);
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _doc.dispose();
    await _release();
  }
}

/// BMP's file header and BITMAPINFOHEADER sizes.
const int _bmpFileHeader = 14, _bmpInfoHeader = 40;

/// [bgra] pixels (top row first) as an uncompressed 32-bit BMP, which
/// Flutter decodes without the cost of compressing a page first.
Uint8List bgraToBmp(int width, int height, Uint8List bgra) {
  const offset = _bmpFileHeader + _bmpInfoHeader;
  final out = Uint8List(offset + bgra.length);
  ByteData.sublistView(out)
    ..setUint8(0, 0x42) // 'B'
    ..setUint8(1, 0x4D) // 'M'
    ..setUint32(2, out.length, Endian.little)
    ..setUint32(10, offset, Endian.little)
    ..setUint32(14, _bmpInfoHeader, Endian.little)
    ..setInt32(18, width, Endian.little)
    ..setInt32(22, -height, Endian.little) // negative: top row first
    ..setUint16(26, 1, Endian.little) // planes
    ..setUint16(28, 32, Endian.little) // bits per pixel
    ..setUint32(34, bgra.length, Endian.little);
  out.setAll(offset, bgra);
  return out;
}
