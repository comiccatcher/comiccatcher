// A catalog search: the URL for a query from the feed's search template,
// and the per-feed lists of recent and pinned queries.
//
// port: ui/app_layout.py (_execute_search, _on_pin_search,
//       _on_remove_search, _on_clear_search)

import '../util/url.dart';

/// Python: the history keeps this many queries.
const int kSearchHistoryMax = 50;

/// An RFC 6570 query expansion holding the query ('{?query}',
/// '{?query,page}').
final RegExp _queryExpansion = RegExp(r'\{\?[^\}]*\}');

/// Any template expression left.
final RegExp _anyExpression = RegExp(r'\{[^\}]+\}');

/// The URL searching [template] for [query] (Python _execute_search): an
/// RFC 6570 `{?query...}` expansion becomes `?query=`, else OpenSearch's
/// `{searchTerms}` or `{query}` is filled in; else the other expressions are
/// dropped and `query=` is added.
String searchUrl(String template, String query) {
  final q = pyQuote(query);
  final m = _queryExpansion.firstMatch(template);
  if (m != null && m.group(0)!.contains('query')) {
    return '${template.substring(0, m.start)}?query=$q${template.substring(m.end)}';
  }
  if (template.contains('{searchTerms}')) return template.replaceAll('{searchTerms}', q);
  if (template.contains('{query}')) return template.replaceAll('{query}', q);
  final clean = template.replaceAll(_anyExpression, '');
  return '$clean${clean.contains('?') ? '&' : '?'}query=$q';
}

/// A search's results, as their crumb names them: the query, quoted. Python
/// has "Search: 'q'"; here the crumb's search icon says "Search".
String searchTitle(String query) => "'$query'";

/// [history] after searching [query]: it moves to the front, the oldest past
/// [kSearchHistoryMax] dropped.
List<String> withSearch(List<String> history, String query) =>
    [query, ...history.where((h) => h != query)].take(kSearchHistoryMax).toList();

/// [pinned] with [query] pinned, or unpinned when it was (Python: a toggle;
/// new pins go last).
List<String> withPinToggled(List<String> pinned, String query) =>
    pinned.contains(query) ? [...pinned.where((x) => x != query)] : [...pinned, query];
