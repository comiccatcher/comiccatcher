// Settings: the library folder. Where the system's folder dialog is
// available: on desktop as Python, the folder in a read-only field with
// Change Folder... beside it; on Android (a phone's width) the folder as a
// label, wrapping, with the button under it (an Android granted folder by
// its name). On iOS (no dialog yet) the app's folder as a label, with how
// to add comics to it in the Files app. Elsewhere without a dialog, the
// path to type.
//
// port: ui/views/settings.py (library_path_input, btn_browse_path,
//       _on_browse_clicked)

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_storage_comics.dart';
import '../../data/providers.dart';
import '../platform/pick_folder.dart';
import '../style/ui_constants.dart';

/// Python btn_browse_path's text.
const String kChangeFolderLabel = 'Change Folder...';

/// iOS: how comics get into the app's folder (Info.plist shares it).
const String kFilesAppHint = 'Add comics with the Files app: On My iPad (or iPhone) > ComicCatcher.';

class LibraryFolderField extends ConsumerStatefulWidget {
  final Map<String, Color> colors;

  /// Whether the folder dialog is offered, and the dialog (for tests).
  final bool canPick;
  final Future<String?> Function(String current) pick;

  /// With the dialog: the folder as a label with the button under it,
  /// rather than a field with the button beside it.
  final bool asLabel;

  /// Without the dialog: the folder as a label with [kFilesAppHint] (iOS),
  /// rather than the path to type.
  final bool filesHint;

  LibraryFolderField(
      {super.key, required this.colors, bool? canPick, this.pick = pickFolder, bool? asLabel, bool? filesHint})
      : canPick = canPick ?? canPickFolder,
        asLabel = asLabel ?? Platform.isAndroid,
        filesHint = filesHint ?? Platform.isIOS;

  @override
  ConsumerState<LibraryFolderField> createState() => _LibraryFolderFieldState();
}

class _LibraryFolderFieldState extends ConsumerState<LibraryFolderField> {
  late final TextEditingController _text = TextEditingController(text: _shown(ref.read(settingsProvider).libraryDir));

  String _shown(String dir) => libraryFolderName(ref, dir);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _set(String dir) {
    if (dir.isEmpty) return;
    ref.read(settingsProvider.notifier).setLibraryDir(dir);
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(libraryFolderUpdatedText(_shown(dir)))));
  }

  Future<void> _change() => changeLibraryFolder(context, ref, widget.pick);

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    final s = UIConstants.s;
    // The app's private folder is shown by name once it is known.
    ref.watch(appStorageLibraryDirProvider);
    // The field follows the setting (a folder chosen, or set elsewhere).
    ref.listen<String>(settingsProvider.select((st) => st.libraryDir), (_, dir) {
      if (_text.text != _shown(dir)) _text.text = _shown(dir);
    });
    final field = TextField(
      controller: _text,
      readOnly: widget.canPick,
      style: TextStyle(color: colors['content_primary'], fontSize: s(14.0)),
      decoration: InputDecoration(
        filled: true,
        fillColor: colors['card_bg'],
        border: OutlineInputBorder(borderSide: BorderSide(color: colors['card_border']!, width: s(1.0))),
        suffixIcon: widget.canPick
            ? null
            : IconButton(tooltip: 'Save', icon: const Icon(Icons.save), onPressed: () => _set(_text.text.trim())),
      ),
      onSubmitted: widget.canPick ? null : (val) => _set(val.trim()),
    );
    final label = SelectableText(_shown(ref.watch(settingsProvider.select((st) => st.libraryDir))),
        style: TextStyle(color: colors['content_primary'], fontSize: s(14.0)));
    if (!widget.canPick) {
      if (!widget.filesHint) return field;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          label,
          SizedBox(height: UIConstants.layoutMarginDefault),
          Text(kFilesAppHint, style: TextStyle(color: colors['content_secondary'], fontSize: s(12.0))),
        ],
      );
    }
    final button =
        OutlinedButton(onPressed: _change, child: Text(kChangeFolderLabel, style: TextStyle(color: colors['content_primary'])));
    if (widget.asLabel) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          label,
          SizedBox(height: UIConstants.layoutMarginDefault),
          button,
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: field),
        SizedBox(width: UIConstants.layoutMarginDefault),
        button,
      ],
    );
  }
}
