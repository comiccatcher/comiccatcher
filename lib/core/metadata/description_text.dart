// A book's description as styled runs of text: plain text as it is, HTML
// converted (line and paragraph breaks, bold, italic, headings, lists,
// links; the rest dropped, its text kept).
//
// port: ui/views/base_detail.py add_description and mini_detail_popover.py
//       show the description as Qt rich text when it looks like HTML
//       ("<" and ">" in it), with clickable links. Python leaves long HTML
//       uncut (cutting it could break a tag); here the cut is made on the
//       converted text, so HTML gets Show More too.

import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html;

/// Python base_detail TRUNC_LIMIT: longer descriptions are cut, with Show More.
const int kDescriptionTruncLimit = 400;

/// Python's cut ends with this.
const String kDescriptionEllipsis = '...';

/// Elements that make a paragraph of their own.
const Set<String> _blockTags = {
  'p', 'div', 'section', 'article', 'blockquote', 'ul', 'ol', 'dl', 'table', 'tr', 'pre',
  'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'hr',
};

/// Elements whose text is not shown.
const Set<String> _skippedTags = {'script', 'style', 'head', 'title', 'img', 'iframe', 'object', 'noscript'};

const Set<String> _boldTags = {'b', 'strong', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'th'};
const Set<String> _italicTags = {'i', 'em', 'cite'};

/// A list item's marker.
const String kListBullet = '• ';

/// Link schemes opened in the browser; other links show as plain text.
const Set<String> _linkSchemes = {'http', 'https'};

/// One stretch of the description in one style.
class DescriptionRun {
  final String text;
  final bool bold;
  final bool italic;

  /// The web link it opens, if any.
  final String? link;

  const DescriptionRun(this.text, {this.bold = false, this.italic = false, this.link});

  bool sameStyle(DescriptionRun o) => bold == o.bold && italic == o.italic && link == o.link;

  DescriptionRun withText(String t) => DescriptionRun(t, bold: bold, italic: italic, link: link);

  @override
  bool operator ==(Object other) => other is DescriptionRun && other.text == text && sameStyle(other);

  @override
  int get hashCode => Object.hash(text, bold, italic, link);

  @override
  String toString() => 'Run(${[if (bold) 'b', if (italic) 'i', if (link != null) 'a'].join()}"$text")';
}

/// Python's test: HTML when it has a "<" and a ">".
bool looksLikeHtml(String text) => text.contains('<') && text.contains('>');

/// [text] as runs: HTML converted, plain text as one run. Relative links
/// are resolved against [baseUrl] (the page the description came from,
/// e.g. Gutenberg's "/ebooks/42671..."); without it they show as text.
List<DescriptionRun> descriptionRuns(String text, {String? baseUrl}) {
  if (!looksLikeHtml(text)) return text.trim().isEmpty ? const [] : [DescriptionRun(text.trim())];
  final out = _RunWriter();
  final base = baseUrl == null ? null : Uri.tryParse(baseUrl);
  for (final n in html.parseFragment(text).nodes) {
    _walk(n, out, const DescriptionRun(''), base);
  }
  return out.runs;
}

/// [href] as a web link to open, resolved against [base]; null when it is
/// not one (javascript:, mailto:, a relative link with no base...).
String? _webLink(String href, Uri? base) {
  final uri = Uri.tryParse(href);
  if (uri == null) return null;
  final resolved = uri.hasScheme || base == null ? uri : base.resolveUri(uri);
  return _linkSchemes.contains(resolved.scheme) ? resolved.toString() : null;
}

void _walk(dom.Node node, _RunWriter out, DescriptionRun style, Uri? base) {
  if (node is dom.Text) {
    out.text(node.text, style);
    return;
  }
  if (node is! dom.Element) return;
  final tag = node.localName ?? '';
  if (_skippedTags.contains(tag)) return;
  if (tag == 'br') {
    out.br();
    return;
  }
  final block = _blockTags.contains(tag);
  if (block) out.paragraphBreak();
  if (tag == 'li') {
    out.lineBreak();
    out.text(kListBullet, style);
  }
  final href = tag == 'a' ? node.attributes['href']?.trim() : null;
  final link = (href == null ? null : _webLink(href, base)) ?? style.link;
  final inner = DescriptionRun(
    '',
    bold: style.bold || _boldTags.contains(tag),
    italic: style.italic || _italicTags.contains(tag),
    link: link,
  );
  for (final c in node.nodes) {
    _walk(c, out, inner, base);
  }
  if (block) out.paragraphBreak();
}

/// Writes runs as a browser lays out text: spaces collapsed, at most one
/// blank line between paragraphs, none at the start or end.
class _RunWriter {
  final List<DescriptionRun> runs = [];

  /// Newlines owed before the next text (1: a line break, 2: a paragraph,
  /// the most there is).
  int _breaks = 0;
  static const int _maxBreaks = 2;

  bool get _atLineStart => runs.isEmpty || runs.last.text.endsWith('\n');
  bool get _endsWithSpace => runs.isNotEmpty && runs.last.text.endsWith(' ');

  void lineBreak() => _breaks = _breaks < 1 ? 1 : _breaks;
  void paragraphBreak() => _breaks = _maxBreaks;

  /// <br>: one more line break each (two make a blank line).
  void br() {
    if (runs.isNotEmpty && _breaks < _maxBreaks) _breaks++;
  }

  void text(String raw, DescriptionRun style) {
    var t = raw.replaceAll(RegExp(r'\s+'), ' ');
    if (t.trim().isEmpty && (_atLineStart || _breaks > 0 || _endsWithSpace)) return;
    if (runs.isNotEmpty && _breaks > 0) {
      _trimTrailingSpace();
      _append('\n' * _breaks, runs.last);
    }
    _breaks = 0;
    if (_atLineStart || _endsWithSpace) t = t.trimLeft();
    if (t.isNotEmpty) _append(t, style);
  }

  void _trimTrailingSpace() {
    final last = runs.last;
    if (!last.text.endsWith(' ')) return;
    final t = last.text.trimRight();
    if (t.isEmpty) {
      runs.removeLast();
    } else {
      runs[runs.length - 1] = last.withText(t);
    }
  }

  void _append(String t, DescriptionRun style) {
    if (runs.isNotEmpty && runs.last.sameStyle(style)) {
      runs[runs.length - 1] = runs.last.withText(runs.last.text + t);
    } else {
      runs.add(style.withText(t));
    }
  }

}

/// The length of [runs]' text.
int runsLength(List<DescriptionRun> runs) => runs.fold(0, (n, r) => n + r.text.length);

/// Python's cut: the first [limit] characters, back to the last space,
/// then "..."; [runs] as they are when not longer than [limit].
List<DescriptionRun> truncateRuns(List<DescriptionRun> runs, {int limit = kDescriptionTruncLimit}) {
  if (runsLength(runs) <= limit) return runs;
  final head = runs.map((r) => r.text).join().substring(0, limit);
  final space = head.lastIndexOf(' ');
  var keep = space > 0 ? space : limit;
  final out = <DescriptionRun>[];
  for (final r in runs) {
    if (keep <= 0) break;
    final t = r.text.length <= keep ? r.text : r.text.substring(0, keep);
    out.add(r.withText(t));
    keep -= t.length;
  }
  final last = out.removeLast();
  out.add(last.withText(last.text.trimRight() + kDescriptionEllipsis));
  return out;
}
