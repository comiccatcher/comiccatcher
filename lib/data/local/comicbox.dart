import 'dart:typed_data';
import 'package:path/path.dart' as p;
import 'package:xml/xml.dart';
import 'archive_reader.dart';
import '../../core/metadata/comic_labels.dart' as core_labels;
import '../../core/metadata/comicbox_flatten.dart' as core_flatten;
import '../../core/metadata/formatting.dart' as core_format;

// Named constants to avoid hardcoded string/integer literals
const String kComicboxStatusOk = 'ok';
const String kComicboxStatusError = 'error';
const String kComicboxStatusEmpty = 'empty';

const String kRoleWriter = 'Writer';
const String kRolePenciller = 'Penciller';
const String kRoleInker = 'Inker';
const String kRoleColorist = 'Colorist';
const String kRoleLetterer = 'Letterer';
const String kRoleEditor = 'Editor';
const String kRoleCoverArtist = 'CoverArtist';

final RegExp kFilenameRegex = RegExp(r'^(.*?)\s*#(\d+)\s*(?:\((\d{4})\))?');
final RegExp kFilenameYearRegex = RegExp(r'^(.*?)\s*\((\d{4})\)');

class Comicbox {
  final String filePath;

  Comicbox(this.filePath);

  /// Mimics Python cb.to_dict() -> nested {"comicbox": {...}} structure.
  Future<Map<String, dynamic>> toDict() async {
    final ext = p.extension(filePath).toLowerCase();
    final pages = await getPageFilenames();
    
    final meta = <String, dynamic>{};
    meta['page_count'] = pages.length;

    if (ext == '.cbz') {
      try {
        final xmlText = await ArchiveReader.readComicInfo(filePath);
        if (xmlText != null) {
          final document = XmlDocument.parse(xmlText);
          final root = document.rootElement;

          String? getVal(String tag) {
            for (final child in root.childElements) {
              if (child.name.local.toLowerCase() == tag.toLowerCase()) {
                return child.innerText.trim();
              }
            }
            return null;
          }

          final inner = <String, dynamic>{};
          inner['title'] = getVal('Title');
          
          final seriesName = getVal('Series');
          if (seriesName != null) {
            inner['series'] = {'name': seriesName};
          }

          final number = getVal('Number');
          if (number != null) {
            inner['issue'] = {'number': number};
          }

          final volume = getVal('Volume');
          if (volume != null) {
            inner['volume'] = volume;
          }

          final year = getVal('Year');
          final month = getVal('Month');
          if (year != null || month != null) {
            inner['date'] = {
              'year': ?year,
              'month': ?month,
            };
          }

          final publisher = getVal('Publisher');
          if (publisher != null) {
            inner['publisher'] = {'name': publisher};
          }

          inner['summary'] = getVal('Summary');
          inner['manga'] = getVal('Manga');
          inner['notes'] = getVal('Notes');

          final imprint = getVal('Imprint');
          if (imprint != null) {
            inner['imprint'] = {'name': imprint};
          }

          final genre = getVal('Genre');
          if (genre != null) {
            inner['genres'] = genre
                .split(',')
                .map((g) => g.trim())
                .where((g) => g.isNotEmpty)
                .toList();
          }

          inner['web'] = getVal('Web');

          final credits = <String, Map<String, dynamic>>{};
          void addCredits(String? namesStr, String role) {
            if (namesStr == null || namesStr.isEmpty) return;
            final names = namesStr.split(',').map((n) => n.trim()).where((n) => n.isNotEmpty);
            for (final name in names) {
              credits.putIfAbsent(name, () => {'roles': <String, dynamic>{}});
              credits[name]!['roles'][role] = <String, dynamic>{};
            }
          }

          addCredits(getVal('Writer'), kRoleWriter);
          addCredits(getVal('Penciller'), kRolePenciller);
          addCredits(getVal('Inker'), kRoleInker);
          addCredits(getVal('Colorist'), kRoleColorist);
          addCredits(getVal('Letterer'), kRoleLetterer);
          addCredits(getVal('Editor'), kRoleEditor);
          addCredits(getVal('CoverArtist'), kRoleCoverArtist);

          if (credits.isNotEmpty) {
            inner['credits'] = credits;
          }

          meta['comicbox'] = inner;
        }
      } catch (e) {
        return {
          '_comicbox_status': kComicboxStatusError,
          '_comicbox_error': e.toString(),
        };
      }
    }

    // Fallback if metadata has no title/series info
    final inner = meta['comicbox'] as Map<String, dynamic>?;
    if (inner == null ||
        inner['title'] == null &&
            (inner['series'] == null ||
                (inner['series'] as Map)['name'] == null)) {
      final fallback = parseMetadataFromFileName(filePath);
      final fallbackInner = <String, dynamic>{};
      fallbackInner['title'] = fallback['title'];
      if (fallback['series'] != null) {
        fallbackInner['series'] = {'name': fallback['series']};
      }
      if (fallback['issue'] != null) {
        fallbackInner['issue'] = {'number': fallback['issue']};
      }
      if (fallback['year'] != null) {
        fallbackInner['date'] = {'year': fallback['year']};
      }
      meta['comicbox'] = fallbackInner;
    }

    meta['_comicbox_status'] = kComicboxStatusOk;
    return meta;
  }

  /// Mimics Python cb.get_page_filenames() -> list of sorted image file names.
  Future<List<String>> getPageFilenames() async {
    return ArchiveReader.listPages(filePath);
  }

  /// Mimics Python cb.get_page_by_filename(name) -> image bytes.
  Future<Uint8List?> getPageByFilename(String name) async {
    return ArchiveReader.readPageBytes(filePath, name);
  }

  /// Flattens a [toDict] result into flat database fields.
  ///
  /// Delegates to core/metadata (the parity-tested port of Python's
  /// flatten_comicbox). [toDict] marks success with an "ok" status, which
  /// Python's comicbox never sets and which flatten_comicbox would treat as
  /// an error passthrough, so it is removed first.
  static Map<String, dynamic> flatten(Map<String, dynamic> d) {
    if (d['_comicbox_status'] == kComicboxStatusOk) {
      d = Map<String, dynamic>.of(d)..remove('_comicbox_status');
    }
    return core_flatten.flattenComicbox(d);
  }

  /// Subtitle like "Swamp Thing #57 (1987)". Delegates to core/metadata.
  static String subtitleFromFlat(Map<String, dynamic> flat) => core_labels.subtitleFromFlat(flat);

  /// Primary/secondary card labels for a label-focus setting ("series" or
  /// "title"). Delegates to core/metadata.
  static Map<String, String> generateComicLabels(Map<String, dynamic> meta, String focus) {
    final labels = core_labels.generateComicLabels(meta, core_labels.LabelFocus.parse(focus));
    return {'primary': labels.primary, 'secondary': labels.secondary};
  }

  /// Parses fallback metadata from file name.
  static Map<String, dynamic> parseMetadataFromFileName(String filePath) {
    final name = p.basenameWithoutExtension(filePath);
    final meta = <String, dynamic>{};
    meta['title'] = name;

    final match = kFilenameRegex.firstMatch(name);
    if (match != null) {
      meta['series'] = match.group(1)?.trim();
      meta['issue'] = match.group(2)?.trim();
      if (match.group(3) != null) {
        meta['year'] = match.group(3)?.trim();
      }
    } else {
      final yearMatch = kFilenameYearRegex.firstMatch(name);
      if (yearMatch != null) {
        meta['series'] = yearMatch.group(1)?.trim();
        meta['year'] = yearMatch.group(2)?.trim();
      } else {
        meta['series'] = name;
      }
    }
    return meta;
  }

  /// Credit lines with matching artist roles merged. Delegates to core/metadata.
  static List<String> formatArtistCredits(Map<String, String> roles) => core_format.formatArtistCredits(roles);

  /// "Month Year" or just the year. Delegates to core/metadata.
  static String formatPublicationDate(String? month, String? year) =>
      core_format.formatPublicationDate(month, year);
}
