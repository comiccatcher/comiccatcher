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
  static const String kCbtExtension = '.cbt';
  static const String kCbrExtension = '.cbr';
  static const String kCb7Extension = '.cb7';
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
    } else if (ext == kCbtExtension) {
      try {
        final inputStream = InputFileStream(filePath);
        final archive = TarDecoder().decodeBuffer(inputStream);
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
    } else if (ext == kCbrExtension) {
      try {
        final result = await Process.run('unrar', ['lb', filePath]);
        if (result.exitCode == 0) {
          final lines = (result.stdout as String).split('\n');
          final pages = lines.where((l) => l.trim().isNotEmpty && isImageFile(l)).toList();
          pages.sort();
          return pages;
        }
        return [];
      } catch (_) {
        return [];
      }
    } else if (ext == kCb7Extension) {
      try {
        final result = await Process.run('7z', ['l', '-slt', filePath]);
        if (result.exitCode == 0) {
          final lines = (result.stdout as String).split('\n');
          final pages = <String>[];
          for (final line in lines) {
            if (line.startsWith('Path = ')) {
              final path = line.substring(7).trim();
              if (isImageFile(path)) {
                pages.add(path);
              }
            }
          }
          pages.sort();
          return pages;
        }
        return [];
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
    } else if (ext == kCbtExtension) {
      try {
        final inputStream = InputFileStream(filePath);
        final archive = TarDecoder().decodeBuffer(inputStream);
        Uint8List? bytes;
        for (final file in archive.files) {
          if (file.name == pageName) {
            final content = file.content;
            if (content is Uint8List) {
              bytes = content;
            } else if (content is List<int>) {
              bytes = Uint8List.fromList(content);
            }
            break;
          }
        }
        await inputStream.close();
        return bytes;
      } catch (_) {
        return null;
      }
    } else if (ext == kCbrExtension) {
      try {
        final result = await Process.run('unrar', ['p', '-inul', filePath, pageName], stdoutEncoding: null);
        if (result.exitCode == 0) {
          return result.stdout as Uint8List;
        }
        return null;
      } catch (_) {
        return null;
      }
    } else if (ext == kCb7Extension) {
      try {
        final result = await Process.run('7z', ['e', '-so', filePath, pageName], stdoutEncoding: null);
        if (result.exitCode == 0) {
          return result.stdout as Uint8List;
        }
        return null;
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

    if (ext == kCbtExtension) {
      try {
        final inputStream = InputFileStream(filePath);
        final archive = TarDecoder().decodeBuffer(inputStream);
        String? xmlText;
        for (final file in archive.files) {
          if (file.name.toLowerCase() == kComicInfoXml.toLowerCase()) {
            final content = file.content;
            Uint8List bytes;
            if (content is Uint8List) {
              bytes = content;
            } else {
              bytes = Uint8List.fromList(content as List<int>);
            }
            xmlText = utf8.decode(bytes, allowMalformed: true);
            break;
          }
        }
        await inputStream.close();
        return xmlText;
      } catch (_) {
        return null;
      }
    } else if (ext == kCbrExtension) {
      try {
        final listResult = await Process.run('unrar', ['lb', filePath]);
        if (listResult.exitCode == 0) {
          final lines = (listResult.stdout as String).split('\n');
          final xmlPath = lines.firstWhere((l) => p.basename(l).toLowerCase() == kComicInfoXml.toLowerCase(), orElse: () => '');
          if (xmlPath.isNotEmpty) {
            final result = await Process.run('unrar', ['p', '-inul', filePath, xmlPath], stdoutEncoding: null);
            if (result.exitCode == 0) {
              return utf8.decode(result.stdout as Uint8List, allowMalformed: true);
            }
          }
        }
        return null;
      } catch (_) {
        return null;
      }
    } else if (ext == kCb7Extension) {
      try {
        final listResult = await Process.run('7z', ['l', '-slt', filePath]);
        if (listResult.exitCode == 0) {
          final lines = (listResult.stdout as String).split('\n');
          String xmlPath = '';
          for (final line in lines) {
            if (line.startsWith('Path = ')) {
              final path = line.substring(7).trim();
              if (p.basename(path).toLowerCase() == kComicInfoXml.toLowerCase()) {
                xmlPath = path;
                break;
              }
            }
          }
          if (xmlPath.isNotEmpty) {
            final result = await Process.run('7z', ['e', '-so', filePath, xmlPath], stdoutEncoding: null);
            if (result.exitCode == 0) {
              return utf8.decode(result.stdout as Uint8List, allowMalformed: true);
            }
          }
        }
        return null;
      } catch (_) {
        return null;
      }
    } else {
      // CBZ (ZIP)
      try {
        final inputStream = InputFileStream(filePath);
        final archive = ZipDecoder().decodeBuffer(inputStream);
        
        ArchiveFile? xmlFile;
        for (final file in archive.files) {
          if (p.basename(file.name).toLowerCase() == kComicInfoXml.toLowerCase()) {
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
}
