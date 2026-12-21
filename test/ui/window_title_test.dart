import 'package:comiccatcher_flutter/ui/window_title.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the app name, then the book if one is open, else the section', () {
    expect(composeWindowTitle(), 'ComicCatcher');
    expect(composeWindowTitle(section: 'Library'), 'ComicCatcher - Library');
    expect(composeWindowTitle(section: 'Library', book: 'Batman #1'), 'ComicCatcher - Batman #1');
    expect(composeWindowTitle(section: 'Library', book: '  '), 'ComicCatcher - Library');
  });

  test('sets the window only when the title changes', () {
    final shown = <String>[];
    final t = WindowTitle(shown.add)
      ..setSection('Catalogs')
      ..setSection('Catalogs')
      ..setBook('Saga #1')
      ..setSection('Library') // tab changed under the reader: book stays
      ..setBook(null);
    expect(shown, ['ComicCatcher - Catalogs', 'ComicCatcher - Saga #1', 'ComicCatcher - Library']);
    expect(t.text, 'ComicCatcher - Library');
  });
}
