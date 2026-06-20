import 'dart:typed_data';
import 'package:path/path.dart' as p;
import 'package:xml/xml.dart';
import 'archive_reader.dart';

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
final RegExp kVolumeYearRegex = RegExp(r'^\d{4}$');
final RegExp kYearPrefixRegex = RegExp(r'^\d{4}');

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

  /// Static helper to flatten the nested comicbox map into flat database fields.
  static Map<String, dynamic> flatten(Map<String, dynamic> d) {
    final status = d['_comicbox_status'];
    if (status != null && status != kComicboxStatusOk) {
      return {
        '_comicbox_status': status,
        '_comicbox_error': d['_comicbox_error'],
      };
    }

    // extracts "comicbox" if present
    final inner = d.containsKey('comicbox') && d['comicbox'] is Map
        ? d['comicbox'] as Map<String, dynamic>
        : d;

    final flat = <String, dynamic>{};

    dynamic getNested(Map<String, dynamic> m, List<String> keys) {
      dynamic current = m;
      for (final key in keys) {
        if (current is Map && current.containsKey(key)) {
          current = current[key];
        } else {
          return null;
        }
      }
      return current;
    }

    flat['title'] = inner['title']?.toString();
    flat['series'] = getNested(inner, ['series', 'name'])?.toString();

    final issueName = getNested(inner, ['issue', 'name']);
    final issueNum = getNested(inner, ['issue', 'number']);
    flat['issue'] = (issueName ?? issueNum)?.toString();

    final volumeNum = getNested(inner, ['volume', 'number']);
    final volumeDirect = inner['volume'];
    flat['volume'] = (volumeNum ?? volumeDirect)?.toString();

    final yearDirect = getNested(inner, ['date', 'year']);
    final coverDate = getNested(inner, ['date', 'cover_date']);
    flat['year'] = (yearDirect ?? coverDate)?.toString();

    flat['month'] = getNested(inner, ['date', 'month'])?.toString();
    flat['publisher'] = getNested(inner, ['publisher', 'name'])?.toString();

    var summary = inner['summary'];
    if (summary is List) {
      flat['summary'] = summary.join(', ');
    } else if (summary is Map) {
      flat['summary'] = summary.keys.join(', ');
    } else {
      flat['summary'] = summary?.toString();
    }

    flat['page_count'] = inner['page_count'];
    flat['manga'] = inner['manga']?.toString();
    flat['notes'] = inner['notes']?.toString();

    final imprintName = getNested(inner, ['imprint', 'name']);
    final imprintDirect = inner['imprint'];
    flat['imprint'] = (imprintName ?? imprintDirect)?.toString();

    final genres = inner['genres'];
    if (genres is List) {
      flat['genre'] = genres.join(', ');
    } else if (genres is Map) {
      flat['genre'] = genres.keys.join(', ');
    } else {
      flat['genre'] = genres?.toString() ?? '';
    }

    final webUrls = <String>[];
    final web = inner['web'];
    if (web is List) {
      webUrls.addAll(web.map((w) => w.toString()));
    } else if (web != null && web.toString().isNotEmpty) {
      webUrls.add(web.toString());
    }

    final identifiers = inner['identifiers'];
    if (identifiers is Map) {
      for (final key in identifiers.keys) {
        final val = identifiers[key];
        if (val is Map && val.containsKey('url')) {
          final url = val['url']?.toString();
          if (url != null && url.isNotEmpty) {
            webUrls.add(url);
          }
        }
      }
    }

    // Deduplicate maintaining insertion order
    flat['web'] = webUrls.toSet().join(', ');

    final credits = inner['credits'];
    List<String> namesForRole(dynamic creds, String role) {
      final names = <String>[];
      if (creds is Map) {
        for (final name in creds.keys) {
          final info = creds[name];
          if (info is Map && info.containsKey('roles')) {
            final roles = info['roles'];
            if (roles is Map && roles.containsKey(role)) {
              names.add(name.toString());
            }
          }
        }
      }
      return names;
    }

    flat['writer'] = namesForRole(credits, kRoleWriter).join(', ');
    flat['penciller'] = namesForRole(credits, kRolePenciller).join(', ');
    flat['inker'] = namesForRole(credits, kRoleInker).join(', ');
    flat['colorist'] = namesForRole(credits, kRoleColorist).join(', ');
    flat['letterer'] = namesForRole(credits, kRoleLetterer).join(', ');
    flat['editor'] = namesForRole(credits, kRoleEditor).join(', ');
    flat['cover_artist'] = namesForRole(credits, kRoleCoverArtist).join(', ');

    final hasAny = flat.keys.any((k) => !k.startsWith('_') && flat[k] != null && flat[k].toString().trim().isNotEmpty);
    if (!hasAny) {
      flat['_comicbox_status'] = kComicboxStatusEmpty;
    } else {
      flat['_comicbox_status'] = kComicboxStatusOk;
    }

    return flat;
  }

  /// Static helper to generate subtitles: "Series (Year) #Issue"
  static String subtitleFromFlat(Map<String, dynamic> flat) {
    final series = (flat['series']?.toString() ?? '').trim();
    final issue = (flat['issue']?.toString() ?? '').trim();
    final year = flat['year']?.toString() ?? '';

    var yearS = '';
    if (year.isNotEmpty) {
      final match = kYearPrefixRegex.firstMatch(year);
      if (match != null) {
        yearS = match.group(0)!;
      } else {
        yearS = year;
      }
    }

    final parts = <String>[];
    if (series.isNotEmpty) {
      if (issue.isNotEmpty) {
        parts.add('$series #$issue');
      } else {
        parts.add(series);
      }
    }

    if (yearS.isNotEmpty) {
      parts.add('($yearS)');
    }

    return parts.join(' ').trim();
  }

  /// Static helper to generate primary/secondary UI labels based on focus preference
  static Map<String, String> generateComicLabels(Map<String, dynamic> meta, String focus) {
    final series = (meta['series']?.toString() ?? '').trim();
    final issue = (meta['issue']?.toString() ?? '').trim();
    final volume = (meta['volume']?.toString() ?? '').trim();
    final year = meta['year']?.toString() ?? '';
    final title = (meta['title']?.toString() ?? '').trim();

    final seriesParts = <String>[];
    if (series.isNotEmpty) {
      seriesParts.add(series);

      var isYear = false;
      if (volume.isNotEmpty && kVolumeYearRegex.hasMatch(volume)) {
        final vVal = int.tryParse(volume);
        if (vVal != null && vVal >= 1900 && vVal <= 2100) {
          isYear = true;
        }
      }

      if (isYear) {
        seriesParts.add('($volume)');
      } else if (volume.isNotEmpty) {
        seriesParts.add('v$volume');
      } else if (year.isNotEmpty) {
        final match = kYearPrefixRegex.firstMatch(year);
        if (match != null) {
          seriesParts.add('(${match.group(0)!})');
        }
      }

      if (issue.isNotEmpty) {
        seriesParts.add('#$issue');
      }
    }

    final seriesInfo = seriesParts.join(' ').trim();

    String primary;
    String secondary;
    if (focus == 'title' && title.isNotEmpty) {
      primary = title;
      secondary = seriesInfo;
    } else {
      primary = seriesInfo.isNotEmpty ? seriesInfo : (title.isNotEmpty ? title : 'Unknown Comic');
      secondary = primary != title ? title : '';
    }

    return {
      'primary': primary,
      'secondary': secondary,
    };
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

  /// Intelligently group artist roles (Penciller, Inker, Colorist) if they share contributors
  static List<String> formatArtistCredits(Map<String, String> roles) {
    final finalCreds = <String>[];
    if (roles.containsKey('Writer') && roles['Writer']!.isNotEmpty) {
      finalCreds.add('Writer: ${roles['Writer']}');
    } else if (roles.containsKey('Author') && roles['Author']!.isNotEmpty) {
      finalCreds.add('Author: ${roles['Author']}');
    }

    final p = (roles['Penciller']?.isNotEmpty == true) ? roles['Penciller'] : roles['Artist'];
    final i = roles['Inker'];
    final c = roles['Colorist'];

    if (p != null && p.isNotEmpty && p == i) {
      if (c == p) {
        finalCreds.add('Artist: $p');
      } else {
        finalCreds.add('Artist: $p');
        if (c != null && c.isNotEmpty) {
          finalCreds.add('Colorist: $c');
        }
      }
    } else {
      if (p != null && p.isNotEmpty) {
        final label = roles.containsKey('Artist') && (roles['Penciller'] == null || roles['Penciller']!.isEmpty)
            ? 'Artist'
            : 'Penciller';
        finalCreds.add('$label: $p');
      }
      if (i != null && i.isNotEmpty) {
        finalCreds.add('Inker: $i');
      }
      if (c != null && c.isNotEmpty) {
        finalCreds.add('Colorist: $c');
      }
    }

    for (final role in ['Letterer', 'Cover Artist', 'Editor', 'Contributor']) {
      if (roles.containsKey(role) && roles[role]!.isNotEmpty) {
        finalCreds.add('$role: ${roles[role]}');
      }
    }

    return finalCreds;
  }

  /// Consistently format Month Year or just Year
  static String formatPublicationDate(String? month, String? year) {
    final dateParts = <String>[];
    if (month != null && month.isNotEmpty) {
      final mVal = int.tryParse(month);
      if (mVal != null && mVal >= 1 && mVal <= 12) {
        const monthNames = [
          'January', 'February', 'March', 'April', 'May', 'June',
          'July', 'August', 'September', 'October', 'November', 'December'
        ];
        dateParts.add(monthNames[mVal - 1]);
      }
    }
    if (year != null && year.isNotEmpty) {
      dateParts.add(year);
    }
    return dateParts.join(' ').trim();
  }
}
