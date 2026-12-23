// Settings: the library folder. Where the system's folder dialog is
// available, as Python: the folder (read-only; an Android granted folder by
// its name) and Change Folder...; where it isn't, the path to type.
//
// port: ui/views/settings.py (library_path_input, btn_browse_path,
//       _on_browse_clicked)

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/library/library_store.dart';
import '../../data/providers.dart';
import '../platform/pick_folder.dart';
import '../style/ui_constants.dart';

/// Python btn_browse_path's text.
const String kChangeFolderLabel = 'Change Folder...';

class LibraryFolderField extends ConsumerStatefulWidget {
  final Map<String, Color> colors;

  /// Whether the folder dialog is offered, and the dialog (for tests).
  final bool canPick;
  final Future<String?> Function(String current) pick;

  LibraryFolderField({super.key, required this.colors, bool? canPick, this.pick = pickFolder})
      : canPick = canPick ?? canPickFolder;

  @override
  ConsumerState<LibraryFolderField> createState() => _LibraryFolderFieldState();
}

class _LibraryFolderFieldState extends ConsumerState<LibraryFolderField> {
  late final TextEditingController _text = TextEditingController(text: _shown(ref.read(settingsProvider).libraryDir));

  /// The library setting [dir] as shown.
  String _shown(String dir) => libraryStoreFor(dir).displayRoot;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _set(String dir) {
    if (dir.isEmpty) return;
    ref.read(settingsProvider.notifier).setLibraryDir(dir);
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text('Library directory updated to: ${_shown(dir)}')));
  }

  Future<void> _change() async {
    final dir = await widget.pick(ref.read(settingsProvider).libraryDir);
    if (dir != null && mounted) _set(dir);
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    final s = UIConstants.s;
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
    if (!widget.canPick) return field;
    return Row(
      children: [
        Expanded(child: field),
        SizedBox(width: UIConstants.layoutMarginDefault),
        OutlinedButton(onPressed: _change, child: Text(kChangeFolderLabel, style: TextStyle(color: colors['content_primary']))),
      ],
    );
  }
}
