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

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import 'app_storage_comics.dart';
import '../../data/providers.dart';
import '../platform/pick_folder.dart';
import '../style/ui_constants.dart';

class LibraryFolderField extends ConsumerStatefulWidget {
  final Map<String, Color> colors;

  /// Whether the folder dialog is offered (null: if the device has one,
  /// canPickFolderProvider), and the dialog (for tests).
  final bool? canPick;
  final Future<String?> Function(String current) pick;

  /// With the dialog: the folder as a label with the button under it,
  /// rather than a field with the button beside it.
  final bool asLabel;

  /// Without the dialog: the folder as a label with an info button (where
  /// it is in the Files app: iOS), rather than the path to type.
  final bool filesHint;

  LibraryFolderField(
      {super.key, required this.colors, this.canPick, this.pick = pickFolder, bool? asLabel, bool? filesHint})
      : asLabel = asLabel ?? Platform.isAndroid,
        filesHint = filesHint ?? Platform.isIOS;

  @override
  ConsumerState<LibraryFolderField> createState() => _LibraryFolderFieldState();
}

class _LibraryFolderFieldState extends ConsumerState<LibraryFolderField> {
  late final TextEditingController _text = TextEditingController(text: _shown(ref.read(settingsProvider).libraryDir));

  String _shown(String dir) => libraryFolderName(context, ref, dir);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _set(String dir) {
    if (dir.isEmpty) return;
    ref.read(settingsProvider.notifier).setLibraryDir(dir);
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(context.l10n.folderUpdated(_shown(dir)))));
  }

  Future<void> _change() => changeLibraryFolder(context, ref, widget.pick);

  /// iOS: where the library is in the Files app.
  void _showFilesInfo(BuildContext context) {
    final colors = widget.colors;
    final text = TextStyle(color: colors['content_primary'], fontSize: UIConstants.s(14.0));
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: Text.rich(TextSpan(style: text, children: [
          // iOS: where the app's folder is, and how comics get into it
          // (Info.plist shares it).
          TextSpan(text: '${context.l10n.folderFilesBefore} '),
          TextSpan(text: context.l10n.folderFilesLocation, style: monoText(text)),
          TextSpan(text: '.\n\n${context.l10n.folderFilesAfter}'),
        ])),
        actions: [TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: Text(context.l10n.commonOk))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    final s = UIConstants.s;
    // The field follows the setting (a folder chosen, or set elsewhere).
    ref.listen<String>(settingsProvider.select((st) => st.libraryDir), (_, dir) {
      if (_text.text != _shown(dir)) _text.text = _shown(dir);
    });
    // A real path in the fixed-width font; the app's own folder by its name
    // (once it is known).
    final dir = ref.watch(settingsProvider.select((st) => st.libraryDir));
    final isPath = dir != ref.watch(appStorageLibraryDirProvider);
    final plain = TextStyle(color: colors['content_primary'], fontSize: s(14.0));
    final bool canPick = widget.canPick ?? ref.watch(canPickFolderProvider);
    final field = TextField(
      controller: _text,
      readOnly: canPick,
      style: monoText(plain),
      decoration: InputDecoration(
        filled: true,
        fillColor: colors['card_bg'],
        border: OutlineInputBorder(borderSide: BorderSide(color: colors['card_border']!, width: s(1.0))),
        suffixIcon: canPick
            ? null
            : IconButton(tooltip: context.l10n.commonSave, icon: const Icon(Icons.save), onPressed: () => _set(_text.text.trim())),
      ),
      onSubmitted: canPick ? null : (val) => _set(val.trim()),
    );
    final label = SelectableText(_shown(dir), style: isPath ? monoText(plain) : plain);
    if (!canPick) {
      // Android with no folder chooser (Google TV): the app's folder, as is.
      if (widget.asLabel) return label;
      if (!widget.filesHint) return field;
      return Row(children: [
        Flexible(child: label),
        IconButton(
          key: const ValueKey('library-files-info'),
          tooltip: context.l10n.folderWhere,
          icon: Icon(Icons.info_outline, size: s(20.0), color: colors['content_secondary']),
          onPressed: () => _showFilesInfo(context),
        ),
      ]);
    }
    final button =
        OutlinedButton(onPressed: _change, child: Text(context.l10n.folderChange, style: TextStyle(color: colors['content_primary'])));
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
