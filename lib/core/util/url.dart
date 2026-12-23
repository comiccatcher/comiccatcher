// URL resolution with Python `urllib.parse.urljoin` semantics.
//
// port: CPython 3.14 Lib/urllib/parse.py (urljoin, _urlsplit, _urlunsplit)
//
// Dart's Uri.resolve differs from urljoin: it percent-encodes characters,
// keeps empty path segments, and normalises case. The PyQt app builds every
// cover, page, and pagination URL with urljoin, so the port reproduces it.

import 'dart:convert';

const String _schemeChars = 'abcdefghijklmnopqrstuvwxyz'
    'ABCDEFGHIJKLMNOPQRSTUVWXYZ'
    '0123456789'
    '+-.';

const Set<String> _usesRelative = {
  '', 'ftp', 'http', 'gopher', 'nntp', 'imap', 'wais', 'file', 'https', 'shttp', 'mms',
  'prospero', 'rtsp', 'rtsps', 'rtspu', 'sftp', 'svn', 'svn+ssh', 'ws', 'wss',
};

const Set<String> _usesNetloc = {
  '', 'ftp', 'http', 'gopher', 'nntp', 'telnet', 'imap', 'wais', 'file', 'mms', 'https',
  'shttp', 'snews', 'prospero', 'rtsp', 'rtsps', 'rtspu', 'rsync', 'svn', 'svn+ssh', 'sftp',
  'nfs', 'git', 'git+ssh', 'ws', 'wss', 'itms-services',
};

/// Characters stripped from the start of a URL (WHATWG C0 control or space).
bool _isC0OrSpace(int c) => c <= 0x20;

/// Components of a split URL. Absent components are null (Python's
/// `_urlsplit(url, None)` distinguishes "absent" from "empty").
class UrlParts {
  final String? scheme;
  final String? netloc;
  final String path;
  final String? query;
  final String? fragment;

  const UrlParts(this.scheme, this.netloc, this.path, this.query, this.fragment);
}

/// Python `urllib.parse._urlsplit(url, None, True)`.
UrlParts urlSplit(String url) {
  var start = 0;
  while (start < url.length && _isC0OrSpace(url.codeUnitAt(start))) {
    start++;
  }
  url = url.substring(start).replaceAll('\t', '').replaceAll('\r', '').replaceAll('\n', '');

  String? scheme;
  String? netloc;
  String? query;
  String? fragment;

  final i = url.indexOf(':');
  if (i > 0 && RegExp(r'^[A-Za-z]').hasMatch(url)) {
    final candidate = url.substring(0, i);
    if (candidate.split('').every(_schemeChars.contains)) {
      scheme = candidate.toLowerCase();
      url = url.substring(i + 1);
    }
  }
  if (url.startsWith('//')) {
    var delim = url.length;
    for (final c in const ['/', '?', '#']) {
      final w = url.indexOf(c, 2);
      if (w >= 0 && w < delim) delim = w;
    }
    netloc = url.substring(2, delim);
    url = url.substring(delim);
  }
  final hash = url.indexOf('#');
  if (hash >= 0) {
    fragment = url.substring(hash + 1);
    url = url.substring(0, hash);
  }
  final q = url.indexOf('?');
  if (q >= 0) {
    query = url.substring(q + 1);
    url = url.substring(0, q);
  }
  return UrlParts(scheme, netloc, url, query, fragment);
}

/// Python `urllib.parse._urlunsplit`.
String urlUnsplit(String? scheme, String? netloc, String path, String? query, String? fragment) {
  var url = path;
  if (netloc != null) {
    if (url.isNotEmpty && !url.startsWith('/')) url = '/$url';
    url = '//$netloc$url';
  } else if (url.startsWith('//')) {
    url = '//$url';
  }
  if (scheme != null && scheme.isNotEmpty) url = '$scheme:$url';
  if (query != null) url = '$url?$query';
  if (fragment != null) url = '$url#$fragment';
  return url;
}

/// Python `urllib.parse.urljoin(base, url)`.
String urljoin(String? base, String? url) {
  if (base == null || base.isEmpty) return url ?? '';
  if (url == null || url.isEmpty) return base;

  final b = urlSplit(base);
  final u = urlSplit(url);

  var scheme = u.scheme ?? b.scheme;
  var netloc = u.netloc;
  var path = u.path;
  var query = u.query;
  var fragment = u.fragment;

  if (scheme != b.scheme || (scheme != null && scheme.isNotEmpty && !_usesRelative.contains(scheme))) {
    return url;
  }
  if (scheme == null || scheme.isEmpty || _usesNetloc.contains(scheme)) {
    if (netloc != null && netloc.isNotEmpty) {
      return urlUnsplit(scheme, netloc, path, query, fragment);
    }
    netloc = b.netloc;
  }

  if (path.isEmpty) {
    path = b.path;
    if (query == null) {
      query = b.query;
      fragment ??= b.fragment;
    }
    return urlUnsplit(scheme, netloc, path, query, fragment);
  }

  final baseParts = b.path.split('/');
  if (baseParts.last != '') baseParts.removeLast();

  List<String> segments;
  if (path.startsWith('/')) {
    segments = path.split('/');
  } else {
    segments = [...baseParts, ...path.split('/')];
    // Drop empty interior segments that would produce redundant slashes.
    if (segments.length > 2) {
      final interior = segments.sublist(1, segments.length - 1).where((s) => s.isNotEmpty);
      segments = [segments.first, ...interior, segments.last];
    }
  }

  final resolved = <String>[];
  for (final seg in segments) {
    if (seg == '..') {
      if (resolved.isNotEmpty) resolved.removeLast();
    } else if (seg == '.') {
      continue;
    } else {
      resolved.add(seg);
    }
  }
  if (segments.last == '.' || segments.last == '..') resolved.add('');

  final joined = resolved.join('/');
  return urlUnsplit(scheme, netloc, joined.isEmpty ? '/' : joined, query, fragment);
}

/// Schemes whose last path segment may carry ";params" (Python `uses_params`).
const Set<String> _usesParams = {
  '', 'ftp', 'hdl', 'prospero', 'http', 'imap', 'https', 'shttp', 'rtsp', 'rtsps', 'rtspu', 'sip', 'sips', 'mms',
  'sftp', 'tel',
};

/// Python `urlparse(url).path`: the split path without ";params" on its
/// last segment.
String urlparsePath(String url) {
  final parts = urlSplit(url);
  final path = parts.path;
  if (!_usesParams.contains(parts.scheme ?? '') || !path.contains(';')) return path;
  final slash = path.lastIndexOf('/');
  final i = slash >= 0 ? path.indexOf(';', slash) : path.indexOf(';');
  return i < 0 ? path : path.substring(0, i);
}

/// Python `urlparse(url).query` ("" when absent).
String urlparseQuery(String url) => urlSplit(url).query ?? '';

final RegExp _hexPair = RegExp(r'^[0-9A-Fa-f]{2}$');

/// Python `urllib.parse.quote(s)`: UTF-8, every byte but letters, digits,
/// `_.-~` and `/` percent-encoded (upper-case hex).
String pyQuote(String s) {
  final out = StringBuffer();
  for (final b in utf8.encode(s)) {
    final c = String.fromCharCode(b);
    if (_quoteSafe.hasMatch(c)) {
      out.write(c);
    } else {
      out.write('%${b.toRadixString(16).toUpperCase().padLeft(2, '0')}');
    }
  }
  return out.toString();
}

final RegExp _quoteSafe = RegExp(r'^[A-Za-z0-9_.\-~/]$');

/// Python `urllib.parse.unquote_plus` (UTF-8, malformed bytes replaced).
/// A "%" not followed by two hex digits is kept literally.
String unquotePlus(String s) {
  final src = s.replaceAll('+', ' ');
  if (!src.contains('%')) return src;
  final out = StringBuffer();
  final bytes = <int>[];
  void flushBytes() {
    if (bytes.isEmpty) return;
    out.write(utf8.decode(bytes, allowMalformed: true));
    bytes.clear();
  }

  var i = 0;
  while (i < src.length) {
    if (src[i] == '%' && i + 3 <= src.length && _hexPair.hasMatch(src.substring(i + 1, i + 3))) {
      bytes.add(int.parse(src.substring(i + 1, i + 3), radix: 16));
      i += 3;
      continue;
    }
    flushBytes();
    out.write(src[i]);
    i++;
  }
  flushBytes();
  return out.toString();
}

/// Python `urllib.parse.parse_qs(query)`: "&"-separated pairs, blank values
/// and pairs without "=" dropped, names and values unquoted; values grouped
/// per name in order.
Map<String, List<String>> parseQs(String query) {
  final result = <String, List<String>>{};
  for (final pair in query.split('&')) {
    if (pair.isEmpty) continue;
    final eq = pair.indexOf('=');
    if (eq < 0) continue;
    final value = pair.substring(eq + 1);
    if (value.isEmpty) continue;
    result.putIfAbsent(unquotePlus(pair.substring(0, eq)), () => []).add(unquotePlus(value));
  }
  return result;
}
