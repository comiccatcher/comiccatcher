// Choosing the library folder, and the comics left behind in the app's
// private folder (phones) when another is chosen: moved into the new
// folder (reading progress kept), deleted, or left. Settings' Change
// Folder..., the empty Library's Choose Folder... and Settings' maintenance
// row all come here.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../core/metadata/formatting.dart';
import '../../data/library/app_storage.dart';
import '../../data/library/library_store.dart';
import '../../data/providers.dart';
import '../style/theme_manager.dart';
import '../style/ui_constants.dart';

/// What was done with comics in app storage.
enum AppStorageChoice { move, delete, leave }

/// The app's own library folder's name, in [l]'s language: private, or in
/// the Files app (iOS).
String appStorageName(AppLocalizations l, {bool? inFiles}) =>
    (inFiles ?? appStorageInFiles) ? l.storageAppInFiles : l.storageAppPrivate;

/// The library setting [dir] as shown.
String libraryFolderName(BuildContext context, WidgetRef ref, String dir) =>
    libraryStoreFor(dir, appStorageDir: ref.read(appStorageLibraryDirProvider))
        .displayRoot(appStorage: appStorageName(context.l10n));

/// Asks for a library folder with [pick] (opened at the current one) and
/// makes it the library. Leaving the app's private folder, its comics are
/// offered to move along. True when the library changed.
Future<bool> changeLibraryFolder(BuildContext context, WidgetRef ref, Future<String?> Function(String current) pick) async {
  final current = ref.read(settingsProvider).libraryDir;
  final dir = await pick(current);
  if (dir == null || dir.isEmpty || dir == current || !context.mounted) return false;
  final appDir = ref.read(appStorageLibraryDirProvider);
  if (appDir != null && current == appDir) {
    final comics = await comicsIn(appDir);
    if (comics.isNotEmpty && context.mounted) {
      await handleAppStorageComics(context, ref, comics, libraryStoreFor(dir));
    }
  }
  await ref.read(settingsProvider.notifier).setLibraryDir(dir);
  if (context.mounted) {
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(context.l10n.folderUpdated(libraryFolderName(context, ref, dir)))));
  }
  return true;
}

/// Asks what to do with [comics] in app storage, and does it: move them
/// into [to], delete them, or leave them. The choice, null if it failed.
Future<AppStorageChoice?> handleAppStorageComics(
    BuildContext context, WidgetRef ref, List<StoreEntry> comics, LibraryStore to) async {
  final colors = ref.read(themeProvider).colors;
  final bytes = comics.fold<int>(0, (sum, e) => sum + e.size);
  final l = context.l10n;
  final what = l.storageComics(comics.length, formatFileSize(bytes));
  final choice = await showDialog<AppStorageChoice>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      backgroundColor: colors['card_bg'],
      title: Text(l.storageTitle, style: TextStyle(color: colors['content_primary'])),
      content: Text(
        l.storageMessage(comics.length, what, to.displayRoot(appStorage: appStorageName(l))),
        style: TextStyle(color: colors['content_secondary']),
      ),
      actions: [
        TextButton(
          // The safe choice has the focus to start, as a confirmation's No.
          autofocus: true,
          onPressed: () => Navigator.pop(context, AppStorageChoice.leave),
          child: Text(l.storageLeave, style: TextStyle(color: colors['content_secondary'])),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, AppStorageChoice.delete),
          child: Text(l.commonDelete, style: TextStyle(color: colors['status_danger'])),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, AppStorageChoice.move),
          child: Text(l.storageMove, style: TextStyle(color: colors['brand_primary'])),
        ),
      ],
    ),
  );
  if (choice == null || choice == AppStorageChoice.leave || !context.mounted) return choice;
  final db = ref.read(databaseProvider);
  final done = ValueNotifier<int>(0);
  final navigator = Navigator.of(context);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      backgroundColor: colors['card_bg'],
      content: ValueListenableBuilder<int>(
        valueListenable: done,
        builder: (context, n, _) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              choice == AppStorageChoice.move ? l.storageMoving(n, comics.length) : l.storageDeleting,
              style: TextStyle(color: colors['content_primary']),
            ),
            SizedBox(height: UIConstants.layoutMarginDefault),
            LinearProgressIndicator(value: n / comics.length, color: colors['brand_primary']),
          ],
        ),
      ),
    ),
  );
  String message;
  AppStorageChoice? result = choice;
  try {
    if (choice == AppStorageChoice.move) {
      await moveComics(comics, to, db, onMoved: (n) => done.value = n);
      message = l.storageMoved(what, to.displayRoot(appStorage: appStorageName(l)));
    } else {
      await deleteComicFiles(comics, db);
      message = l.storageDeleted(what);
    }
  } catch (e) {
    message = l.storageStopped(done.value, comics.length, '$e');
    result = null;
  }
  navigator.pop();
  done.dispose();
  if (context.mounted) ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(message)));
  ref.read(scanStateProvider.notifier).scan();
  return result;
}

/// Settings' maintenance: comics left in app storage, while the library is
/// another folder. Nothing when there are none.
class AppStorageComicsRow extends ConsumerStatefulWidget {
  final Map<String, Color> colors;
  const AppStorageComicsRow({super.key, required this.colors});

  @override
  ConsumerState<AppStorageComicsRow> createState() => _AppStorageComicsRowState();
}

class _AppStorageComicsRowState extends ConsumerState<AppStorageComicsRow> {
  Future<List<StoreEntry>>? _comics;
  String? _for;

  /// The comics left, looked up again when the folders change.
  Future<List<StoreEntry>>? _lookUp(String? appDir, String libraryDir) {
    final key = '$appDir|$libraryDir';
    if (key != _for) {
      _for = key;
      _comics = appDir == null || appDir == libraryDir ? null : comicsIn(appDir);
    }
    return _comics;
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    final s = UIConstants.s;
    final appDir = ref.watch(appStorageLibraryDirProvider);
    final libraryDir = ref.watch(settingsProvider.select((st) => st.libraryDir));
    return FutureBuilder<List<StoreEntry>>(
      future: _lookUp(appDir, libraryDir),
      builder: (context, snap) {
        final comics = snap.data ?? const <StoreEntry>[];
        if (comics.isEmpty) return const SizedBox.shrink();
        final bytes = comics.fold<int>(0, (sum, e) => sum + e.size);
        return Padding(
          padding: EdgeInsets.only(top: s(16.0)),
          child: Wrap(
            spacing: s(10.0),
            runSpacing: s(10.0),
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                context.l10n.storageLeft(comics.length, formatFileSize(bytes)),
                style: TextStyle(fontSize: s(14.0), color: colors['content_primary']),
              ),
              OutlinedButton(
                onPressed: () async {
                  await handleAppStorageComics(context, ref, comics, ref.read(libraryStoreProvider));
                  if (mounted) setState(() => _for = null);
                },
                child: Text(context.l10n.storageMoveOrDelete, style: TextStyle(color: colors['content_primary'])),
              ),
            ],
          ),
        );
      },
    );
  }
}
