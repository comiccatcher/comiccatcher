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
      ..setSection(kCatalogsSection, 'Catalogs')
      ..setSection(kCatalogsSection, 'Catalogs')
      ..setBook('Saga #1')
      ..setSection(kLibrarySection, 'Library') // tab changed under the reader: book stays
      ..setBook(null);
    expect(shown, ['ComicCatcher - Catalogs', 'ComicCatcher - Saga #1', 'ComicCatcher - Library']);
    expect(t.text, 'ComicCatcher - Library');
  });

  test("a section's detail (the open catalog) follows its name, only on that tab", () {
    expect(composeWindowTitle(section: 'Catalogs', sectionDetail: 'My Server'), 'ComicCatcher - Catalogs - My Server');
    expect(composeWindowTitle(section: 'Catalogs', sectionDetail: 'My Server', book: 'Saga #1'), 'ComicCatcher - Saga #1');
    final t = WindowTitle((_) {})
      ..setSection(kCatalogsSection, 'Catalogs')
      ..setSectionDetail(kCatalogsSection, 'My Server');
    expect(t.text, 'ComicCatcher - Catalogs - My Server');
    t.setSection(kLibrarySection, 'Library');
    expect(t.text, 'ComicCatcher - Library');
    t.setSection(kCatalogsSection, 'Catalogs');
    expect(t.text, 'ComicCatcher - Catalogs - My Server');
  });

  test('a closing page does not clear a newer catalog name', () {
    final t = WindowTitle((_) {})
      ..setSection(kCatalogsSection, 'Catalogs')
      ..setSectionDetail(kCatalogsSection, 'Old')
      ..setSectionDetail(kCatalogsSection, 'New')
      ..clearSectionDetail(kCatalogsSection, 'Old');
    expect(t.text, 'ComicCatcher - Catalogs - New');
    t.clearSectionDetail(kCatalogsSection, 'New');
    expect(t.text, 'ComicCatcher - Catalogs');
  });
}
