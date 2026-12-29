// No English written straight into the interface: its text comes from the
// ARB files (context.l10n), so a new screen can't quietly add text that
// stays English in every language.
//
// A heuristic over lib/ui: a string literal with words in it, given to a
// Text or TextSpan, or as a tooltip, label, title, message, hint and the
// like; and a String constant holding a phrase. Interpolations alone
// ('$count', '${page}%') are formatting, not text.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Developer tools, kept in English: the debug bar and its log, and the
/// input diagnostics screen.
const Set<String> kEnglishOnlyFiles = {
  'lib/ui/components/debug_bar.dart',
  'lib/ui/screens/input_diagnostics_screen.dart',
};

/// Literals that are not text for people, by file.
const Map<String, Set<String>> kNotText = {
  // A sample measuring a line's height.
  'lib/ui/components/book_card.dart': {'Ag'},
};

final RegExp _given = RegExp(
  r'''(?:\bText\(|\bTextSpan\(\s*text:|\b(?:tooltip|label|title|message|hintText|labelText|helperText|errorText|'''
  r'''confirmLabel|cancelLabel|semanticLabel|semanticsLabel|resetLabel|downTooltip|upTooltip|subtitle|content)'''
  r'''\s*:\s*(?:const\s+)?(?:Text\()?)\s*(['"])((?:(?!\1).)*?)\1''',
  dotAll: true,
);

final RegExp _phraseConstant = RegExp(r'''const String (k\w+)\s*=\s*(['"])([^'"]*)\2''');

final RegExp _interpolation = RegExp(r'\$\{[^}]*\}|\$\w+');
final RegExp _word = RegExp(r'[A-Za-z]{2,}');
final RegExp _phrase = RegExp(r'[A-Za-z]{2,}\s+[A-Za-z]');

/// [source] with its comments blanked (string literals kept).
String withoutComments(String source) {
  final out = StringBuffer();
  for (final line in source.split('\n')) {
    String? quote;
    var cut = line.length;
    for (var i = 0; i < line.length; i++) {
      final c = line[i];
      if (quote != null) {
        if (c == r'\') {
          i++;
        } else if (c == quote) {
          quote = null;
        }
      } else if (c == "'" || c == '"') {
        quote = c;
      } else if (c == '/' && i + 1 < line.length && line[i + 1] == '/') {
        cut = i;
        break;
      }
    }
    out.writeln(line.substring(0, cut));
  }
  return out.toString();
}

/// The text written into the interface in [source] (file [path]).
List<String> hardCodedText(String path, String source) {
  final code = withoutComments(source);
  final allowed = kNotText[path] ?? const {};
  final found = <String>[];
  void check(int at, String literal, {required RegExp words}) {
    if (allowed.contains(literal)) return;
    if (!words.hasMatch(literal.replaceAll(_interpolation, ''))) return;
    final line = '\n'.allMatches(code.substring(0, at)).length + 1;
    found.add('$path:$line: $literal');
  }

  for (final m in _given.allMatches(code)) {
    check(m.start, m.group(2)!, words: _word);
  }
  for (final m in _phraseConstant.allMatches(code)) {
    check(m.start, m.group(3)!, words: _phrase);
  }
  return found;
}

void main() {
  test('the heuristic finds text, and passes lookups, formatting and comments', () {
    const path = 'lib/ui/sample.dart';
    expect(hardCodedText(path, "Text('Scan Library')"), hasLength(1));
    expect(hardCodedText(path, "tooltip: 'Details',"), hasLength(1));
    expect(hardCodedText(path, "title: const Text(\n  'Book Details'),"), hasLength(1));
    expect(hardCodedText(path, "const String kHint = 'Choose a folder';"), hasLength(1));
    expect(hardCodedText(path, 'Text(context.l10n.libraryScan)'), isEmpty);
    expect(hardCodedText(path, r"Text('${state.current} / ${state.total}')"), isEmpty);
    expect(hardCodedText(path, r"Text('$value')"), isEmpty);
    expect(hardCodedText(path, "// title: 'A comment'"), isEmpty);
    expect(hardCodedText(path, "const String kIcon = 'folder_sync';"), isEmpty);
  });

  test('the interface has no English written into it (lib/ui; the text is in lib/l10n/app_en.arb)', () {
    final found = <String>[
      for (final file in Directory('lib/ui').listSync(recursive: true).whereType<File>())
        if (file.path.endsWith('.dart') && !kEnglishOnlyFiles.contains(file.path))
          ...hardCodedText(file.path, file.readAsStringSync()),
    ];
    expect(found, isEmpty, reason: 'move these into lib/l10n/app_en.arb:\n${found.join('\n')}');
  });
}
