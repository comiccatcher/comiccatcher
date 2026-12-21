// Which entries of a comic archive are pages, and in what order.
//
// port: ui/local_archive.py (list_archive_pages), which uses comicbox:
//   comicbox/box/archive/read.py       namelist sorted by name.lower()
//   comicbox/box/archive/filenames.py  _IGNORE_RE, IMAGE_EXT_RE
//   comiccatcher ui/utils.py           IMAGE_EXTS (suffix filter on top)
// Plain case-insensitive order, as Python: no natural sort, so "Page10"
// comes before "page2".

/// Dot-files (not "../" leaders) and macOS resource forks, at any depth.
final RegExp _ignore = RegExp(r'(?:^|/)(?:\.[^.]|__MACOSX)', caseSensitive: false);

/// comicbox IMAGE_EXT_RE.
final RegExp _imageExt = RegExp(r'\.(jxl|jpe?g|webp|png|gif)$', caseSensitive: false);

/// comiccatcher IMAGE_EXTS (Path.suffix, lower-cased).
const Set<String> kComicImageExts = {'.jpg', '.jpeg', '.png', '.webp', '.jxl', '.gif'};

/// Python `Path(name).suffix`: from the last dot of the last component,
/// unless that dot starts the name.
String _suffix(String name) {
  final base = name.substring(name.lastIndexOf('/') + 1);
  final dot = base.lastIndexOf('.');
  return (dot <= 0 || dot == base.length - 1) ? '' : base.substring(dot);
}

/// Python `str` comparison of `a.lower()` and `b.lower()`: by code point,
/// not UTF-16 unit, so characters outside the BMP sort as in Python.
int pyLowerCompare(String a, String b) {
  final x = a.toLowerCase().runes.iterator;
  final y = b.toLowerCase().runes.iterator;
  while (true) {
    final hx = x.moveNext(), hy = y.moveNext();
    if (!hx || !hy) return hx == hy ? 0 : (hx ? 1 : -1);
    final c = x.current - y.current;
    if (c != 0) return c;
  }
}

/// The page names among [entryNames] (file entries of an archive, in
/// archive order), in reading order. Names equal apart from case keep their
/// archive order, as Python's stable sort does.
List<String> comicPageNames(Iterable<String> entryNames) {
  final indexed = entryNames.indexed.toList()
    ..sort((x, y) {
      final c = pyLowerCompare(x.$2, y.$2);
      return c != 0 ? c : x.$1 - y.$1;
    });
  final names = [for (final e in indexed) e.$2];
  return [
    for (final n in names)
      if (!_ignore.hasMatch(n) && _imageExt.hasMatch(n) && kComicImageExts.contains(_suffix(n).toLowerCase())) n,
  ];
}
