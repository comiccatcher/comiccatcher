import 'dart:io';
import 'dart:typed_data';
import 'package:path/path.dart' as p;
import 'package:pdfx/pdfx.dart';

import '../archive/pdf_archive.dart' as pdf;

/// PDF pages for the scanner (page count, cover). Archives are read with
/// koni_archive (data/archive/comic_archive.dart).
class ArchiveReader {
  static const String kPdfExtension = pdf.kPdfExtension;

  /// PDF pages are rendered at this multiple of their size.
  static const double kPdfRenderScale = 2;
  static const String kComicInfoXml = 'ComicInfo.xml';

  /// A PDF's pages, named page_1.png ... (empty for anything else).
  static Future<List<String>> listPages(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      return [];
    }

    final ext = p.extension(filePath).toLowerCase();
    if (ext == kPdfExtension) {
      if (Platform.isLinux) {
        try {
          final result = await Process.run('pdfinfo', [filePath]);
          if (result.exitCode == 0) {
            final output = result.stdout as String;
            final match = RegExp(r'Pages:\s+(\d+)').firstMatch(output);
            if (match != null) {
              final count = int.parse(match.group(1)!);
              return List.generate(count, (i) => 'page_${i + 1}.png');
            }
          }
        } catch (_) {}
        return [];
      }

      try {
        final document = await PdfDocument.openFile(filePath);
        final count = document.pagesCount;
        await document.close();
        return List.generate(count, (i) => 'page_${i + 1}.png');
      } catch (_) {
        return [];
      }
    }
    return [];
  }

  /// A PDF page's image, by its [listPages] name.
  static Future<Uint8List?> readPageBytes(String filePath, String pageName) async {
    final file = File(filePath);
    if (!await file.exists()) {
      return null;
    }

    final ext = p.extension(filePath).toLowerCase();
    if (ext == kPdfExtension) {
      final pageNumStr = pageName.replaceAll('page_', '').replaceAll('.png', '');
      final pageNum = int.tryParse(pageNumStr);
      if (pageNum == null) return null;

      if (Platform.isLinux) {
        try {
          final result = await Process.run('pdftoppm', ['-jpeg', '-f', pageNum.toString(), '-l', pageNum.toString(), '-singlefile', filePath], stdoutEncoding: null);
          if (result.exitCode == 0) {
            return result.stdout as Uint8List;
          }
        } catch (_) {}
        return null;
      }

      try {
        final document = await PdfDocument.openFile(filePath);
        try {
          return await _render(document, pageNum);
        } finally {
          await document.close();
        }
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  /// A PDF held in memory ([data]): its page count and first page's image
  /// (a document in an Android granted folder, read whole).
  static Future<(int, Uint8List?)> readPdfData(Uint8List data) async {
    try {
      final document = await PdfDocument.openData(data);
      try {
        final count = document.pagesCount;
        return (count, count == 0 ? null : await _render(document, 1));
      } finally {
        await document.close();
      }
    } catch (_) {
      return (0, null);
    }
  }

  /// Page [pageNum] (from 1) of [document] as a JPEG, at twice its size.
  static Future<Uint8List?> _render(PdfDocument document, int pageNum) async {
    final page = await document.getPage(pageNum);
    try {
      final image = await page.render(
        width: page.width * kPdfRenderScale,
        height: page.height * kPdfRenderScale,
        format: PdfPageImageFormat.jpeg,
      );
      return image?.bytes;
    } finally {
      await page.close();
    }
  }
}
