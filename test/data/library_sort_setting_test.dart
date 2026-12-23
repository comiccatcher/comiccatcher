// The library's sort is kept, under Python's names and values.

import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('alpha, ascending at first; a choice is there after a restart', () async {
    SharedPreferences.setMockInitialValues({kSettingLibraryDir: '/books'});
    final prefs = await SharedPreferences.getInstance();
    final first = SettingsNotifier(prefs);
    expect(first.state.librarySortOrder, kSortAlpha);
    expect(first.state.librarySortAscending, isTrue);

    await first.setLibrarySortOrder(kSortAddedDate);
    await first.setLibrarySortAscending(false);
    expect(prefs.getString('library_sort_order'), 'added_date');
    expect(prefs.getString('library_sort_direction'), 'desc');

    final restarted = SettingsNotifier(prefs);
    expect(restarted.state.librarySortOrder, kSortAddedDate);
    expect(restarted.state.librarySortAscending, isFalse);
  });
}
