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
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/platform/app_mode.dart';
import '../../data/library/granted_folder_store.dart';
import '../../data/providers.dart' show appModeProvider;

/// Whether this platform has the folder dialog.
bool get canPickFolder => Platform.isLinux || Platform.isWindows || Platform.isMacOS || Platform.isAndroid;

/// Whether this device has it: on Android, only if some app answers the
/// folder chooser's request (none does on Google TV). Asked at start-up.
Future<bool> deviceCanPickFolder() async => canPickFolder && (!Platform.isAndroid || await hasFolderChooser());

/// [deviceCanPickFolder], as found at start-up (main.dart); the platform's
/// answer until then (and in tests).
final canPickFolderProvider = Provider<bool>((ref) => canPickFolder);

/// Whether the library folder can be changed here: the device has the
/// dialog ([device]), and not in TV mode on Android, where a folder chosen
/// can't be read (the Chromecast) and a remote is the input. A PC in TV
/// mode keeps it (a mouse may be at hand).
bool offersFolderPicker({required bool device, required AppMode mode, required bool android}) =>
    device && !(android && mode == AppMode.tv);

/// [offersFolderPicker] for this device and mode.
final folderPickerProvider = Provider<bool>((ref) => offersFolderPicker(
    device: ref.watch(canPickFolderProvider), mode: ref.watch(appModeProvider), android: Platform.isAndroid));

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
