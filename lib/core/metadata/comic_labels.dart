// Card and subtitle labels for comics, built from flat metadata.
//
// port: ui/local_comicbox.py (generate_comic_labels, subtitle_from_flat)
//
// Comic convention: a volume that looks like a year (1900–2100) identifies a
// run by its start year, shown as "Superman (2022) #13"; other volumes are
// shown as "v2".

import '../util/py_compat.dart';

/// Which label is primary on a card.
enum LabelFocus {
  series('series'),
  title('title');

  final String value;
  const LabelFocus(this.value);

  /// Parses a stored setting; anything other than "title" means series.
  static LabelFocus parse(String? v) => v == title.value ? title : series;
}

const int kVolumeYearMin = 1900;
const int kVolumeYearMax = 2100;
/// A comic with neither series nor title, unless given in the app's
/// language.
const String kUnknownComicLabel = 'Unknown Comic';
const int _yearDigits = 4;

final RegExp _fourDigits = RegExp(r'^\d{4}$');

/// Python `(v or "").strip()`.
String _strippedOrEmpty(Object? v) => pyTruthy(v) ? pyStr(v).trim() : '';

/// First four characters of [year] if they are digits, else null.
String? _yearPrefix(Object? year) {
  final s = pyStr(year);
  if (s.length >= _yearDigits && pyIsDigit(s.substring(0, _yearDigits))) {
    return s.substring(0, _yearDigits);
  }
  return null;
}

/// Primary and secondary labels for a comic card.
///
/// Series info is "Series (Volume-year) #Issue", "Series vVolume #Issue" or
/// "Series (Year) #Issue". With [LabelFocus.title] and a title present, the
/// title is primary; otherwise series info is.
({String primary, String secondary}) generateComicLabels(Object? meta, LabelFocus focus,
    {String unknown = kUnknownComicLabel}) {
  if (meta is! Map) return (primary: '', secondary: '');

  final series = _strippedOrEmpty(meta['series']);
  final issue = _strippedOrEmpty(meta['issue']);
  final volume = _strippedOrEmpty(meta['volume']);
  final year = meta['year'];
  final title = _strippedOrEmpty(meta['title']);

  final seriesParts = <String>[];
  if (series.isNotEmpty) {
    seriesParts.add(series);

    var isYear = false;
    if (volume.isNotEmpty && _fourDigits.hasMatch(volume)) {
      final v = int.parse(volume);
      isYear = v >= kVolumeYearMin && v <= kVolumeYearMax;
    }

    if (isYear) {
      seriesParts.add('($volume)');
    } else if (volume.isNotEmpty) {
      seriesParts.add('v$volume');
    } else if (pyTruthy(year)) {
      final y = _yearPrefix(year);
      if (y != null) seriesParts.add('($y)');
    }

    if (issue.isNotEmpty) seriesParts.add('#$issue');
  }
  final seriesInfo = seriesParts.join(' ').trim();

  if (focus == LabelFocus.title && title.isNotEmpty) {
    return (primary: title, secondary: seriesInfo);
  }
  final primary = seriesInfo.isNotEmpty ? seriesInfo : (title.isNotEmpty ? title : unknown);
  return (primary: primary, secondary: primary != title ? title : '');
}

/// Single-line subtitle like "Swamp Thing #57 (1987)".
String subtitleFromFlat(Object? flat) {
  if (flat is! Map) return '';
  final series = _strippedOrEmpty(flat['series']);
  final issue = _strippedOrEmpty(flat['issue']);
  final year = flat['year'];

  var yearS = '';
  if (year != null) {
    // A full date string or datetime keeps only its leading year.
    yearS = _yearPrefix(year) ?? pyStr(year);
  }

  final parts = <String>[];
  if (series.isNotEmpty) parts.add(issue.isNotEmpty ? '$series #$issue' : series);
  if (yearS.isNotEmpty) parts.add('($yearS)');
  return parts.join(' ').trim();
}
