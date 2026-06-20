import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;
import 'package:pdfx/pdfx.dart';

class ArchiveReader {
  // Named constants for extensions and pdf page formatting
  static const Set<String> kImageExtensions = {
    '.jpg',
    '.jpeg',
    '.png',
    '.gif',
    '.webp',
    '.bmp',
    '.tiff',
  };
  
  static const String kPdfExtension = '.pdf';
  static const String kComicInfoXml = 'ComicInfo.xml';

  /// Check if the filename has an image extension
  static bool isImageFile(String filename) {
    final ext = p.extension(filename).toLowerCase();
    return kImageExtensions.contains(ext);
  }

  /// Lists all pages (images) in a comic archive (CBZ or PDF), sorted alphabetically.
  static Future<List<String>> listPages(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      return [];
    }

    final ext = p.extension(filePath).toLowerCase();
    if (ext == kPdfExtension) {
      try {
        final document = await PdfDocument.openFile(filePath);
        final count = document.pagesCount;
        await document.close();
        return List.generate(count, (i) => 'page_${i + 1}.png');
      } catch (_) {
        return [];
      }
    } else {
      // Treat as CBZ (ZIP)
      try {
        final inputStream = InputFileStream(filePath);
        final archive = ZipDecoder().decodeBuffer(inputStream);
        final pages = <String>[];
        for (final file in archive.files) {
          if (file.isFile && isImageFile(file.name)) {
            pages.add(file.name);
          }
        }
        await inputStream.close();
        pages.sort();
        return pages;
      } catch (_) {
        return [];
      }
    }
  }

  /// Reads bytes of a specific page from the archive.
  static Future<Uint8List?> readPageBytes(String filePath, String pageName) async {
    final file = File(filePath);
    if (!await file.exists()) {
      return null;
    }

    final ext = p.extension(filePath).toLowerCase();
    if (ext == kPdfExtension) {
      try {
        final pageNumStr = pageName.replaceAll('page_', '').replaceAll('.png', '');
        final pageNum = int.tryParse(pageNumStr);
        if (pageNum == null) return null;

        final document = await PdfDocument.openFile(filePath);
        final page = await document.getPage(pageNum);
        final pageImage = await page.render(
          width: page.width * 2,
          height: page.height * 2,
          format: PdfPageImageFormat.jpeg,
        );
        final bytes = pageImage?.bytes;
        await page.close();
        await document.close();
        return bytes;
      } catch (_) {
        return null;
      }
    } else {
      // CBZ (ZIP)
      try {
        final inputStream = InputFileStream(filePath);
        final archive = ZipDecoder().decodeBuffer(inputStream);
        final zipFile = archive.findFile(pageName);
        Uint8List? bytes;
        if (zipFile != null) {
          final content = zipFile.content;
          if (content is Uint8List) {
            bytes = content;
          } else if (content is List<int>) {
            bytes = Uint8List.fromList(content);
          }
        }
        await inputStream.close();
        return bytes;
      } catch (_) {
        return null;
      }
    }
  }

  /// Reads the XML content of ComicInfo.xml from a CBZ archive.
  static Future<String?> readComicInfo(String filePath) async {
    final ext = p.extension(filePath).toLowerCase();
    if (ext == kPdfExtension) return null;

    try {
      final inputStream = InputFileStream(filePath);
      final archive = ZipDecoder().decodeBuffer(inputStream);
      
      ArchiveFile? xmlFile;
      for (final file in archive.files) {
        if (file.name.toLowerCase() == kComicInfoXml.toLowerCase()) {
          xmlFile = file;
          break;
        }
      }

      String? xmlText;
      if (xmlFile != null) {
        final content = xmlFile.content;
        Uint8List bytes;
        if (content is Uint8List) {
          bytes = content;
        } else {
          bytes = Uint8List.fromList(content as List<int>);
        }
        xmlText = utf8.decode(bytes, allowMalformed: true);
      }
      await inputStream.close();
      return xmlText;
    } catch (_) {
      return null;
    }
  }
}
