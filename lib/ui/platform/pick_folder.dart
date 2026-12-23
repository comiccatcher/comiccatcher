// Choosing the library folder with the system's folder dialog.
//
// port: ui/views/settings.py (_on_browse_clicked: QFileDialog
//       .getExistingDirectory, starting at the current folder or home)
//
// Desktop: the system's folder dialog. Android: its folder chooser, which
// grants the app the folder (data/library/granted_folder_store.dart). On
// iOS a picked folder can't be kept (access lasts one session), so the
// library stays the app's own folder.

import 'dart:io';

import 'package:file_selector/file_selector.dart';

import '../../data/library/granted_folder_store.dart';

/// Whether this platform has the folder dialog.
bool get canPickFolder => Platform.isLinux || Platform.isWindows || Platform.isMacOS || Platform.isAndroid;

/// The folder chosen, or null when the dialog was cancelled. It opens at
/// [current] when that exists, else the home folder.
Future<String?> pickFolder(String current) {
  if (Platform.isAndroid) return pickGrantedFolder(current);
  final home = Platform.environment[Platform.isWindows ? 'USERPROFILE' : 'HOME'];
  return getDirectoryPath(
    initialDirectory: Directory(current).existsSync() ? current : home,
    confirmButtonText: 'Select',
  );
}
