import 'dart:convert';
import 'dart:typed_data';
import 'package:path/path.dart' as p;
import 'package:xml/xml.dart';
import '../archive/comic_archive.dart';
import '../archive/pdf_archive.dart';
import '../archive/pdf_metadata.dart';
import '../library/library_store.dart';
import '../../core/metadata/comic_labels.dart' as core_labels;
import '../../core/metadata/comicbox_flatten.dart' as core_flatten;
import '../../core/metadata/formatting.dart' as core_format;

// Named constants to avoid hardcoded string/integer literals
const String kComicboxStatusOk = 'ok';
const String kComicboxStatusError = 'error';
const String kComicboxStatusEmpty = 'empty';

/// The metadata entries read from archives.
const String kComicInfoXml = 'ComicInfo.xml';
const String kMetronInfoXml = 'MetronInfo.xml';

const String kRoleWriter = 'Writer';
const String kRolePenciller = 'Penciller';
const String kRoleInker = 'Inker';
const String kRoleColorist = 'Colorist';
const String kRoleLetterer = 'Letterer';
const String kRoleEditor = 'Editor';
const String kRoleCoverArtist = 'CoverArtist';

/// MetronInfo's cover role, comicbox's [kRoleCoverArtist].
const String kMetronRoleCover = 'Cover';

/// comicbox joins a MetronInfo's stories into its title with this.
const String kMetronStorySeparator = '; ';

final RegExp kFilenameRegex = RegExp(r'^(.*?)\s*#(\d+)\s*(?:\((\d{4})\))?');
final RegExp kFilenameYearRegex = RegExp(r'^(.*?)\s*\((\d{4})\)');

/// What the scanner reads from a comic: its page count, its ComicInfo.xml
/// and MetronInfo.xml, its cover (the first page) and, for a PDF, its
/// document info.
class ComicReadout {
  final int pageCount;
  final String? comicInfoXml;
  final String? metronInfoXml;
  final Uint8List? cover;

  /// A PDF's document info ([kPdfInfoKeys] that are set).
  final Map<String, String> pdfInfo;
  const ComicReadout(
      {required this.pageCount, this.comicInfoXml, this.metronInfoXml, this.cover, this.pdfInfo = const {}});
}

/// comicbox's separators for list fields in a PDF's info (StringListField).
final RegExp kPdfListSeparators = RegExp('[,;]');

/// comicbox's PDF transform (MuPDFTransform): title, author as writers,
/// subject as genres, keywords as tags, into [inner] and [credits].
// port: comicbox formats/pdf/transform
void _addPdfInfo(Map<String, dynamic> inner, Map<String, Map<String, dynamic>> credits, Map<String, String> info) {
  List<String> list(String key) =>
      (info[key] ?? '').split(kPdfListSeparators).map((v) => v.trim()).where((v) => v.isNotEmpty).toList();
  final title = info[kPdfInfoTitle];
  if (title != null) inner['title'] = title;
  for (final name in list(kPdfInfoAuthor)) {
    _addCredit(credits, name, kRoleWriter);
  }
  final genres = list(kPdfInfoSubject);
  if (genres.isNotEmpty) inner['genres'] = genres;
  final tags = list(kPdfInfoKeywords);
  if (tags.isNotEmpty) inner['tags'] = tags;
}

/// [items] added to the list at [inner]'s [key], each once (comicbox merges
/// list fields from its sources); a single value there is replaced.
void _addToList(Map<String, dynamic> inner, String key, Iterable<String> items) {
  final existing = inner[key];
  final list = <String>{if (existing is List) ...existing.cast<String>(), ...items}.toList();
  if (list.isNotEmpty) inner[key] = list;
}

/// [role] added to [name]'s credit in [credits].
void _addCredit(Map<String, Map<String, dynamic>> credits, String name, String role) {
  credits.putIfAbsent(name, () => {'roles': <String, dynamic>{}});
  credits[name]!['roles'][role] = <String, dynamic>{};
}

/// comicbox's MetronInfo transform, for the fields we show: over [inner]'s
/// values (MetronInfo is comicbox's last source), its lists and [credits]
/// merged with theirs.
// port: comicbox formats/metron_info/transform
void _addMetronInfo(Map<String, dynamic> inner, Map<String, Map<String, dynamic>> credits, String xmlText) {
  final root = XmlDocument.parse(xmlText).rootElement;
  XmlElement? child(XmlElement parent, String tag) =>
      parent.childElements.where((e) => e.name.local.toLowerCase() == tag.toLowerCase()).firstOrNull;
  String? text(XmlElement? element) {
    final value = element?.innerText.trim();
    return value == null || value.isEmpty ? null : value;
  }
  // The texts of [parent]'s [list] element's children.
  List<String> texts(XmlElement parent, String list) =>
      [...?child(parent, list)?.childElements.map(text).nonNulls];

  final publisher = child(root, 'Publisher');
  if (publisher != null) {
    if (text(child(publisher, 'Name')) case final name?) inner['publisher'] = {'name': name};
    if (text(child(publisher, 'Imprint')) case final imprint?) inner['imprint'] = {'name': imprint};
  }
  final series = child(root, 'Series');
  if (series != null) {
    if (text(child(series, 'Name')) case final name?) inner['series'] = {'name': name};
    if (text(child(series, 'Volume')) case final volume?) inner['volume'] = volume;
  }
  if (text(child(root, 'Number')) case final number?) inner['issue'] = {'number': number};
  final stories = texts(root, 'Stories');
  if (stories.isNotEmpty) inner['title'] = stories.join(kMetronStorySeparator);
  if (text(child(root, 'Summary')) case final summary?) inner['summary'] = summary;
  if (text(child(root, 'Notes')) case final notes?) inner['notes'] = notes;
  final coverDate = DateTime.tryParse(text(child(root, 'CoverDate')) ?? '');
  if (coverDate != null) inner['date'] = {'year': '${coverDate.year}', 'month': '${coverDate.month}'};
  _addToList(inner, 'genres', texts(root, 'Genres'));
  _addToList(inner, 'tags', texts(root, 'Tags'));
  // ComicInfo's Web is a single link: kept, first.
  final web = inner['web'];
  _addToList(inner, 'web', [if (web is String && web.isNotEmpty) web, ...texts(root, 'URLs')]);

  for (final credit in child(root, 'Credits')?.childElements ?? const <XmlElement>[]) {
    final name = text(child(credit, 'Creator'));
    if (name == null) continue;
    for (final role in texts(credit, 'Roles')) {
      _addCredit(credits, name, role == kMetronRoleCover ? kRoleCoverArtist : role);
    }
  }
}

/// Reads [ref]'s page count, ComicInfo.xml, MetronInfo.xml and cover, through the reader's
/// opener: archives natively (koni_archive) in a worker isolate, PDFs
/// through pdfrx (a smaller cover: [PdfComicArchive.cover]).
///
/// port: api/library_scanner.py (comicbox to_dict, get_page_filenames,
///       get_page_by_filename)
Future<ComicReadout> readComic(ComicSourceRef ref, {Future<void> Function()? release}) async {
  final archive = await openComicArchiveFrom(ref, release: release);
  try {
    // The text of the entry named [fileName] (in any folder, any case).
    Future<String?> entryText(String fileName) async {
      final name = archive.entryNames
          .where((n) => p.posix.basename(n).toLowerCase() == fileName.toLowerCase())
          .firstOrNull;
      final bytes = name == null ? null : await archive.entry(name);
      return bytes == null ? null : utf8.decode(bytes, allowMalformed: true);
    }

    return ComicReadout(
      pageCount: archive.pages.length,
      pdfInfo: archive is PdfComicArchive ? archive.info : const {},
      comicInfoXml: await entryText(kComicInfoXml),
      metronInfoXml: await entryText(kMetronInfoXml),
      cover: archive.pages.isEmpty
          ? null
          : archive is PdfComicArchive
              ? await archive.cover()
              : await archive.page(0),
    );
  } finally {
    await archive.close();
  }
}

class Comicbox {
  /// The comic's file name or path (its name is the fallback metadata).
  final String filePath;

  Comicbox(this.filePath);

  /// Mimics Python cb.to_dict() for the comic file at [filePath].
  Future<Map<String, dynamic>> toDict() async => dictFrom(await readComic(PathSourceRef(filePath)));

  /// Mimics Python cb.to_dict() -> nested {"comicbox": {...}} structure,
  /// from what [readComic] read.
  Map<String, dynamic> dictFrom(ComicReadout readout) {
    final meta = <String, dynamic>{};
    meta['page_count'] = readout.pageCount;

    try {
      // comicbox's precedence: a PDF's info first, ComicInfo.xml over it,
      // MetronInfo.xml over both.
      final inner = <String, dynamic>{};
      final credits = <String, Map<String, dynamic>>{};
      _addPdfInfo(inner, credits, readout.pdfInfo);

      final xmlText = readout.comicInfoXml;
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

        final title = getVal('Title');
        if (title != null) inner['title'] = title;
        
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

        void addCredits(String? namesStr, String role) {
          if (namesStr == null || namesStr.isEmpty) return;
          final names = namesStr.split(',').map((n) => n.trim()).where((n) => n.isNotEmpty);
          for (final name in names) {
            _addCredit(credits, name, role);
          }
        }

        addCredits(getVal('Writer'), kRoleWriter);
        addCredits(getVal('Penciller'), kRolePenciller);
        addCredits(getVal('Inker'), kRoleInker);
        addCredits(getVal('Colorist'), kRoleColorist);
        addCredits(getVal('Letterer'), kRoleLetterer);
        addCredits(getVal('Editor'), kRoleEditor);
        addCredits(getVal('CoverArtist'), kRoleCoverArtist);
      }

      final metronText = readout.metronInfoXml;
      if (metronText != null) _addMetronInfo(inner, credits, metronText);

      if (credits.isNotEmpty) inner['credits'] = credits;
      if (xmlText != null || metronText != null || inner.isNotEmpty) meta['comicbox'] = inner;
    } catch (e) {
      return {
        '_comicbox_status': kComicboxStatusError,
        '_comicbox_error': e.toString(),
      };
    }

    // The file name fills what the metadata lacks (comicbox merges its
    // filename source under the others). With no title or series at all,
    // the whole name stands in.
    final inner = (meta['comicbox'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final fallback = parseMetadataFromFileName(filePath);
    final hasName = inner['title'] != null || (inner['series'] as Map?)?['name'] != null;
    // The name matched a "Series #N (Year)" or "Series (Year)" pattern.
    final parsed = fallback['issue'] != null || fallback['year'] != null;
    if (!hasName) inner['title'] = fallback['title'];
    if ((!hasName || parsed) && (inner['series'] as Map?)?['name'] == null && fallback['series'] != null) {
      inner['series'] = {'name': fallback['series']};
    }
    if ((inner['issue'] as Map?)?['number'] == null && fallback['issue'] != null) {
      inner['issue'] = {'number': fallback['issue']};
    }
    if ((inner['date'] as Map?)?['year'] == null && fallback['year'] != null) {
      inner['date'] = {...?(inner['date'] as Map?), 'year': fallback['year']};
    }
    meta['comicbox'] = inner;

    meta['_comicbox_status'] = kComicboxStatusOk;
    return meta;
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
  /// "title"), [unknown] for a comic with neither series nor title.
  /// Delegates to core/metadata.
  static Map<String, String> generateComicLabels(Map<String, dynamic> meta, String focus,
      {String unknown = core_labels.kUnknownComicLabel}) {
    final labels = core_labels.generateComicLabels(meta, core_labels.LabelFocus.parse(focus), unknown: unknown);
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
