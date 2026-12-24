// A catalog's custom HTTP headers as the edit dialog shows them: one
// "Name: Value" per line.
//
// port: ui/views/feed_management.py (FeedEditDialog: the custom headers'
//       text, parsed in test_connection / save_and_close and written back
//       when the dialog opens)

/// Python's parse: each line with a colon, split at the first one, name
/// and value trimmed; other lines are skipped. A later line with the same
/// name wins (Python's dict).
Map<String, String> parseHeaderLines(String text) {
  final headers = <String, String>{};
  for (final line in text.trim().split('\n')) {
    final colon = line.indexOf(':');
    if (colon < 0) continue;
    headers[line.substring(0, colon).trim()] = line.substring(colon + 1).trim();
  }
  return headers;
}

/// Python's text for the dialog: "Name: Value" lines.
String formatHeaderLines(Map<String, String> headers) =>
    [for (final e in headers.entries) '${e.key}: ${e.value}'].join('\n');
