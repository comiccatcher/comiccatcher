// Reading pages out of PDF comics: each page rendered to an image.
//
// port: comicbox's PDF support (PyMuPDF), used by ui/local_archive.py
// Backend: pdfrx (PDFium on every platform). PDFium runs on pdfrx's own
// background isolate; the file is read through the same positional source
// as archives (a path, or an Android granted folder's handle).

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pdfrx/pdfrx.dart';

import '../library/library_store.dart';
import 'comic_archive.dart';

/// PDF comics' file extension.
const String kPdfExtension = '.pdf';

/// Pages are rendered this many pixels wide (a typical digital comic
/// page's width, so zooming stays as sharp as a CBZ's).
const int kPdfPageWidth = 2000;

/// Whether [name] is a PDF, by its extension.
bool isPdfName(String name) => name.toLowerCase().endsWith(kPdfExtension);

/// The name of page [index] (from 0), as [ComicArchive.pages] lists it.
String pdfPageName(int index) => 'page_${index + 1}';

/// Opens the PDF [ref] reaches; [release] runs once it is closed (or fails
/// to open).
Future<ComicArchive> openPdfArchive(ComicSourceRef ref, {Future<void> Function()? release}) async {
  final source = await ref.open();
  try {
    await pdfrxFlutterInitialize();
    final doc = await PdfDocument.openCustom(
      read: (buffer, position, size) async {
        final count = math.min(size, source.length - position);
        if (count <= 0) return 0;
        buffer.setAll(0, await source.read(position, count));
        return count;
      },
      fileSize: source.length,
      sourceName: ref.name,
    );
    return _PdfArchive(ref.name, doc, () async {
      await source.close();
      await release?.call();
    });
  } catch (e) {
    await source.close();
    await release?.call();
    if (e is ComicArchiveException) rethrow;
    throw ComicArchiveException('Can\'t open ${ref.name}: $e');
  }
}

class _PdfArchive implements ComicArchive {
  @override
  final String name;
  final PdfDocument _doc;
  final Future<void> Function() _release;
  @override
  final List<String> pages;
  bool _closed = false;

  _PdfArchive(this.name, this._doc, this._release)
      : pages = List.generate(_doc.pages.length, pdfPageName, growable: false);

  @override
  List<String> get entryNames => pages;

  @override
  Future<Uint8List> page(int index, {bool prefetch = false}) async {
    if (_closed) throw ComicArchiveException('$name is closed.');
    final page = _doc.pages[index];
    final width = kPdfPageWidth;
    final height = (width * page.height / page.width).round();
    final image = await page.render(
      width: width,
      height: height,
      fullWidth: width.toDouble(),
      fullHeight: height.toDouble(),
    );
    if (image == null) throw ComicArchiveException('Can\'t draw page ${index + 1} of $name.');
    try {
      return bgraToBmp(image.width, image.height, image.pixels);
    } finally {
      image.dispose();
    }
  }

  @override
  Future<Uint8List?> entry(String name, {bool prefetch = false}) async {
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
