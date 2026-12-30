// Settings' library folder: Change Folder... with the dialog, as Python;
// on iOS the app's folder with the Files hint; the path to type otherwise.

import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/ui/components/library_folder_field.dart';
import 'package:comiccatcher_flutter/ui/platform/pick_folder.dart';
import 'package:comiccatcher_flutter/ui/style/ui_constants.dart' show kMonoFontFamily;
import 'package:comiccatcher_flutter/ui/style/theme_manager.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/l10n.dart';

Future<ProviderContainer> _pump(WidgetTester tester, LibraryFolderField field, {bool? deviceCanPick}) async {
  SharedPreferences.setMockInitialValues({kSettingLibraryDir: '/comics'});
  final container = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
    if (deviceCanPick != null) canPickFolderProvider.overrideWithValue(deviceCanPick),
  ]);
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp(home: Scaffold(body: field)),
  ));
  return container;
}

final _colors = AppTheme.fromName('dark').colors;

void main() {
  testWidgets('Change Folder... opens the dialog at the folder; its choice is the library', (tester) async {
    String? openedAt;
    final container = await _pump(
      tester,
      LibraryFolderField(colors: _colors, canPick: true, pick: (current) async {
        openedAt = current;
        return '/elsewhere';
      }),
    );
    expect(tester.widget<TextField>(find.byType(TextField)).readOnly, isTrue, reason: 'as Python');
    await tester.tap(find.text(en.folderChange));
    await tester.pumpAndSettle();
    expect(openedAt, '/comics');
    expect(container.read(settingsProvider).libraryDir, '/elsewhere');
    expect(find.text('/elsewhere'), findsOneWidget, reason: 'the field shows it');
  });

  testWidgets("not told: as the device found at start-up; Android without a chooser (Google TV): the folder alone",
      (tester) async {
    await _pump(tester, LibraryFolderField(colors: _colors, asLabel: true), deviceCanPick: true);
    expect(find.text(en.folderChange), findsOneWidget);

    await _pump(tester, LibraryFolderField(colors: _colors, asLabel: true), deviceCanPick: false);
    expect(find.text(en.folderChange), findsNothing);
    expect(find.byType(TextField), findsNothing, reason: 'no path to type');
    expect(find.text('/comics'), findsOneWidget);
  });

  testWidgets('cancelling the dialog changes nothing', (tester) async {
    final container = await _pump(tester, LibraryFolderField(colors: _colors, canPick: true, pick: (_) async => null));
    await tester.tap(find.text(en.folderChange));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).libraryDir, '/comics');
  });

  testWidgets('without the dialog: type the path and save', (tester) async {
    final container = await _pump(tester, LibraryFolderField(colors: _colors, canPick: false, filesHint: false));
    expect(find.text(en.folderChange), findsNothing);
    await tester.enterText(find.byType(TextField), '/typed');
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).libraryDir, '/typed');
  });

  testWidgets("iOS: the folder as a label; its info button says where it is in Files", (tester) async {
    await _pump(tester, LibraryFolderField(colors: _colors, canPick: false, filesHint: true));
    expect(find.byType(TextField), findsNothing);
    expect(find.text(en.folderChange), findsNothing);
    expect(find.text('/comics'), findsOneWidget);
    expect(find.textContaining(en.folderFilesLocation, findRichText: true), findsNothing);
    await tester.tap(find.byKey(const ValueKey('library-files-info')));
    await tester.pumpAndSettle();
    expect(find.textContaining(en.folderFilesLocation, findRichText: true), findsOneWidget);
    expect(find.textContaining(en.folderFilesAfter, findRichText: true), findsOneWidget);
  });

  testWidgets('a folder path shows in the fixed-width font', (tester) async {
    await _pump(tester, LibraryFolderField(colors: _colors, canPick: false));
    expect(tester.widget<TextField>(find.byType(TextField)).style?.fontFamily, kMonoFontFamily);
  });

  testWidgets('an Android granted folder: the setting holds its reference, the field its name', (tester) async {
    const tree = 'content://com.android.externalstorage.documents/tree/primary%3AComics';
    final container = await _pump(tester, LibraryFolderField(colors: _colors, canPick: true, pick: (_) async => tree));
    await tester.tap(find.text(en.folderChange));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).libraryDir, tree);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'Comics');
    expect(find.text('Library folder updated to: Comics'), findsOneWidget);
  });

  testWidgets('as a label (Android): the folder by name, wrapping, the button under it; follows the choice', (tester) async {
    const tree = 'content://com.android.externalstorage.documents/tree/primary%3AComics';
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pump(tester, LibraryFolderField(colors: _colors, canPick: true, asLabel: true, pick: (_) async => tree));
    expect(find.byType(TextField), findsNothing);
    expect(find.text('/comics'), findsOneWidget);
    final label = tester.getRect(find.text('/comics'));
    final button = tester.getRect(find.text(en.folderChange));
    expect(button.top, greaterThan(label.bottom), reason: 'the button under the folder');
    await tester.tap(find.text(en.folderChange));
    await tester.pumpAndSettle();
    expect(find.text('Comics'), findsOneWidget);
  });

  testWidgets('as a field (desktop): the button beside it, as Python', (tester) async {
    await _pump(tester, LibraryFolderField(colors: _colors, canPick: true, asLabel: false, pick: (_) async => null));
    final field = tester.getRect(find.byType(TextField));
    final button = tester.getRect(find.text(en.folderChange));
    expect(button.left, greaterThan(field.right));
  });
}
