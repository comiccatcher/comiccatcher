// Display formatting for metadata: credits, dates, sizes, progression, and
// the "selective" series line.
//
// port: ui/utils.py (format_artist_credits, format_publication_date,
//       format_file_size, parse_opds_date, format_progression_status)
// port: ui/components/mini_detail_popover.py (get_selective_series_text,
//       format_library_metadata)

import 'package:intl/intl.dart';

import '../util/py_compat.dart';

const List<String> _fileSizeUnits = ['B', 'KB', 'MB', 'GB', 'TB'];
const double _fileSizeStep = 1024.0;
const int _percent = 100;

/// Credit lines, merging artist roles that share the same people:
/// Penciller == Inker becomes "Artist", and absorbs Colorist when equal too.
List<String> formatArtistCredits(Map<String, String> roles) {
  final out = <String>[];
  if (roles.containsKey('Writer')) {
    out.add('Writer: ${roles['Writer']}');
  } else if (roles.containsKey('Author')) {
    // OPDS 1.2 feeds use Author as the catch-all when no Writer is given.
    out.add('Author: ${roles['Author']}');
  }

  final p = pyOr(roles['Penciller'], roles['Artist']) as String?;
  final i = roles['Inker'];
  final c = roles['Colorist'];

  if (pyTruthy(p) && p == i) {
    out.add('Artist: $p');
    if (c != p && pyTruthy(c)) out.add('Colorist: $c');
  } else {
    if (pyTruthy(p)) {
      final label = roles.containsKey('Artist') && !pyTruthy(roles['Penciller']) ? 'Artist' : 'Penciller';
      out.add('$label: $p');
    }
    if (pyTruthy(i)) out.add('Inker: $i');
    if (pyTruthy(c)) out.add('Colorist: $c');
  }

  for (final role in const ['Letterer', 'Cover Artist', 'Editor', 'Contributor']) {
    if (roles.containsKey(role)) out.add('$role: ${roles[role]}');
  }
  return out;
}

/// Python `int(v)` for the month values found in metadata; null if invalid.
int? _pyInt(Object? v) {
  if (v is bool) return v ? 1 : 0;
  if (v is int) return v;
  if (v is double) return v.isFinite ? v.truncate() : null;
  if (v is String) return int.tryParse(v.trim());
  return null;
}

/// "Month Year", or whichever part is present; [short]: "Jan 2024". In the
/// current language (intl's Intl.defaultLocale, which the app sets from its
/// own): its month names and their order with the year ("janvier 2024").
String formatPublicationDate(Object? month, Object? year, {bool short = false}) {
  final m = pyTruthy(month) ? _pyInt(month) : null;
  final monthNumber = m != null && m >= DateTime.january && m <= DateTime.december ? m : null;
  final yearText = pyTruthy(year) ? pyStr(year) : null;
  final yearNumber = yearText == null ? null : int.tryParse(yearText.trim());
  if (monthNumber != null && yearNumber != null) {
    return (short ? DateFormat.yMMM() : DateFormat.yMMMM()).format(DateTime(yearNumber, monthNumber));
  }
  final monthName = monthNumber == null
      ? null
      : (short ? DateFormat.LLL() : DateFormat.LLLL()).format(DateTime(2000, monthNumber));
  return [?monthName, ?yearText].join(' ');
}

/// Human-readable size, e.g. "1.5 KB". Empty for non-positive sizes.
String formatFileSize(int sizeBytes) {
  if (sizeBytes <= 0) return '';
  var n = sizeBytes.toDouble();
  for (final unit in _fileSizeUnits) {
    if (n.abs() < _fileSizeStep) return '${n.toStringAsFixed(1)} $unit';
    n /= _fileSizeStep;
  }
  return '${n.toStringAsFixed(1)} PB';
}

final RegExp _yearMonth = RegExp(r'(\d{4})-(\d{2})');
final RegExp _yearOnly = RegExp(r'(\d{4})');

/// Month and year from an OPDS date ("1984-02-14", "1984-02", "1984").
({String? month, String? year}) parseOpdsDate(String? dateStr) {
  if (dateStr == null || dateStr.isEmpty) return (month: null, year: null);
  final ym = _yearMonth.firstMatch(dateStr);
  if (ym != null) return (month: ym.group(2), year: ym.group(1));
  final y = _yearOnly.firstMatch(dateStr);
  if (y != null) return (month: null, year: y.group(1));
  return (month: null, year: null);
}

/// Progress text for detail views. [currentPage] is 1-based.
String formatProgressionStatus(int currentPage, int totalPages, [double? pct]) {
  if (totalPages <= 0) {
    if (pct != null && pct > 0) return 'Progress: ${(pct * _percent).truncate()}%';
    return '';
  }
  if (currentPage >= totalPages && totalPages > 1) return 'Finished: $totalPages pages read';
  if (currentPage > 1) {
    if (pct != null) return 'Page $currentPage of $totalPages (${(pct * _percent).truncate()}%)';
    return 'Page $currentPage of $totalPages';
  }
  return '$totalPages Pages';
}

/// A word, a number (with its decimals) or a bracket.
/// A four-digit year, 1900-2099.
final RegExp _year = RegExp(r'^(19|20)\d\d$');

final RegExp _titleToken = RegExp(r'[()\[\]]|\d+(?:\.\d+)?|[\p{L}\p{N}]+', unicode: true);

/// A title's words, lower case, numbers as numbers ("007" and "7.0" as
/// "7"), without years in brackets ("(2031)", a run's start year, which
/// servers put in the title or in the series' name or in both; not
/// "(Tome 1)").
List<String> _titleWords(String text) {
  final words = <String>[];
  var depth = 0;
  for (final m in _titleToken.allMatches(text.toLowerCase())) {
    final t = m.group(0)!;
    if (t == '(' || t == '[') {
      depth++;
    } else if (t == ')' || t == ']') {
      if (depth > 0) depth--;
    } else {
      final number = _canonicalNumber(t);
      final year = number != null && _year.hasMatch(number);
      if (!(depth > 0 && year)) words.add(number ?? t);
    }
  }
  return words;
}

/// A number's plain form (7 for "007", "7.0" and 7.0; 1.5), or null.
String? _canonicalNumber(Object? value) {
  final n = num.tryParse(pyStr(value).trim());
  if (n == null) return null;
  return n == n.truncate() ? n.truncate().toString() : n.toString();
}

/// Whether [title] already names the series and its number: the series'
/// words there as a run of whole words, and [position] (when given) as a
/// whole number outside that run. Years in brackets, case, punctuation
/// and leading zeros don't count ("Moth Girl - Harbor #002" names Moth
/// Girl: Harbor #2; "Night Owlet #1" and "Night Owl #15" don't name Night
/// Owl #1 and #5).
///
/// v2: whole words (Python matched letters and digits run together, as
/// "Flash" inside "Flashpoint", and dropped any year-like number).
bool seriesInTitle(String title, String seriesName, Object? position) {
  final words = _titleWords(title);
  final series = _titleWords(seriesName);
  if (series.isEmpty) return false;
  final number = position == null ? null : (_canonicalNumber(position) ?? pyStr(position).trim().toLowerCase());
  for (var start = 0; start + series.length <= words.length; start++) {
    var run = true;
    for (var k = 0; k < series.length && run; k++) {
      run = words[start + k] == series[k];
    }
    if (!run) continue;
    if (number == null) return true;
    for (var i = 0; i < words.length; i++) {
      final outside = i < start || i >= start + series.length;
      if (outside && words[i] == number) return true;
    }
  }
  return false;
}

/// "Series #N" for display, or null when it would only repeat what the title
/// already says ([seriesInTitle]).
String? selectiveSeriesText(String? title, String? seriesName, Object? position) {
  if (!pyTruthy(title) || !pyTruthy(seriesName)) return null;

  var posStr = '';
  if (position != null) {
    var p = pyStr(position);
    if (p.endsWith('.0')) p = p.substring(0, p.length - 2);
    posStr = ' #$p';
  }
  if (seriesInTitle(title!, seriesName!, position)) return null;
  return '$seriesName$posStr';
}

/// Library DB role columns shown in the mini-detail credits, in order.
const List<String> kLibraryCreditRoles = ['writer', 'penciller', 'inker', 'colorist', 'letterer', 'editor'];

String _capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1).toLowerCase();

/// Mini-detail data for a local library row.
Map<String, dynamic> formatLibraryMetadata(Map<String, dynamic> meta) {
  final creds = <String>[];
  for (final role in kLibraryCreditRoles) {
    final val = meta[role];
    if (pyTruthy(val)) creds.add('${_capitalize(role)}: ${pyStr(val)}');
  }
  final title = meta['title'];
  final series = meta['series'];
  return {
    'credits': creds.join('\n'),
    'publisher': meta['publisher'],
    // For the mini details: short month names.
    'published': formatPublicationDate(meta['month'], meta['year'], short: true),
    'summary': meta['summary'],
    'web': meta['web'],
    'manga': meta['manga'],
    'notes': meta['notes'],
    'imprint': meta['imprint'],
    'genre': meta['genre'],
    'pages': meta['page_count'],
    'title': title,
    'series': selectiveSeriesText(title is String ? title : null, series is String ? series : null, meta['issue']),
  };
}

/// An issue number's whole value when it is all digits ("7", "07"; not
/// "7.5" or "7a"), as Python's str.isdigit() test; null otherwise.
int? wholeIssueNumber(String? issue) =>
    issue != null && RegExp(r'^[0-9]+$').hasMatch(issue) ? int.parse(issue) : null;

/// Numbers as sorted, de-duplicated runs: "1-5,7", a pair as "3,4".
///
/// port: ui/views/local_library.py (format_ranges)
String formatRanges(Iterable<int> numbers) {
  final nums = numbers.toSet().toList()..sort();
  if (nums.isEmpty) return '';
  final ranges = <String>[];
  void add(int s, int e) => ranges.add(s == e ? '$s' : (e == s + 1 ? '$s,$e' : '$s-$e'));
  var start = nums.first;
  var end = nums.first;
  for (final n in nums.skip(1)) {
    if (n == end + 1) {
      end = n;
    } else {
      add(start, end);
      start = end = n;
    }
  }
  add(start, end);
  return ranges.join(',');
}
