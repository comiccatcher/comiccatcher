// Clip mode's result, shared. Phones and tablets: the system's share sheet
// at once (Chunky's way; it has Save Image and Copy). Desktops: a preview
// of the clip, with its size, and what the platform offers: Share (macOS's
// share menu), Copy (Linux and Windows: share_plus shares no files on
// Linux, and did nothing on Windows 10) and Save As....

import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/platform/clipboard_image.dart';
import '../../l10n/l10n.dart';
import '../style/ui_constants.dart';

/// The most of the screen's height the image takes.
const double _kMaxHeightShare = 0.6;

const String _kJpegType = 'image/jpeg';
const String _kJpegExtension = 'jpg';

/// Characters a file name can't hold on some system.
final RegExp _kUnsafeNameChars = RegExp(r'[\\/:*?"<>|]');

/// The clip's file name: the book's title and the page, e.g.
/// "Lantern Bay #1 - p12.jpg".
String clipFileName(String title, int page) => '${title.replaceAll(_kUnsafeNameChars, '_').trim()} - p$page.$_kJpegExtension';

/// The share sheet's offer on this platform (iOS, Android, macOS).
bool get _canShare => Platform.isIOS || Platform.isAndroid || Platform.isMacOS;

/// A desktop's save dialog.
bool get _canSave => Platform.isLinux || Platform.isMacOS || Platform.isWindows;

/// Shares [jpeg] (named [name], [size] pixels) from [origin] (where it was
/// cut, on screen: the iPad's share popover points there).
Future<void> shareClip(
  BuildContext context, {
  required Uint8List jpeg,
  required String name,
  required Size size,
  required Rect origin,
  required Map<String, Color> colors,
}) async {
  if (Platform.isIOS || Platform.isAndroid) {
    await _share(jpeg, name, origin);
    return;
  }
  await showDialog<void>(
    context: context,
    builder: (context) => _ClipPreview(jpeg: jpeg, name: name, size: size, origin: origin, colors: colors),
  );
}

Future<void> _share(Uint8List jpeg, String name, Rect origin) => SharePlus.instance.share(ShareParams(
      files: [XFile.fromData(jpeg, mimeType: _kJpegType, name: name)],
      fileNameOverrides: [name],
      sharePositionOrigin: origin,
    ));

class _ClipPreview extends StatefulWidget {
  final Uint8List jpeg;
  final String name;
  final Size size;
  final Rect origin;
  final Map<String, Color> colors;

  const _ClipPreview({required this.jpeg, required this.name, required this.size, required this.origin, required this.colors});

  @override
  State<_ClipPreview> createState() => _ClipPreviewState();
}

class _ClipPreviewState extends State<_ClipPreview> {
  /// What the last Copy or Save did, said under the image.
  String? _done;

  Future<void> _copy() async {
    // A failed call (no such call here, say) says so too.
    final copied = await copyImage(widget.jpeg).catchError((Object _) => false);
    if (mounted) setState(() => _done = copied ? context.l10n.readerClipCopied : context.l10n.readerClipCopyFailed);
  }

  Future<void> _save() async {
    final l = context.l10n;
    final where = await getSaveLocation(
      suggestedName: widget.name,
      acceptedTypeGroups: [XTypeGroup(label: _kJpegExtension.toUpperCase(), extensions: const [_kJpegExtension], mimeTypes: const [_kJpegType])],
    );
    if (where == null) return;
    try {
      await File(where.path).writeAsBytes(widget.jpeg);
      if (mounted) setState(() => _done = l.readerClipSaved(where.path));
    } on FileSystemException catch (e) {
      if (mounted) setState(() => _done = l.connectionError(e.message));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final colors = widget.colors;
    final screen = MediaQuery.sizeOf(context);
    final secondary = TextStyle(color: colors['content_secondary'], fontSize: UIConstants.s(12));
    TextButton action(String key, String label, VoidCallback onPressed) => TextButton(
          key: ValueKey(key),
          onPressed: onPressed,
          child: Text(label, style: TextStyle(color: colors['brand_primary'])),
        );
    return AlertDialog(
      backgroundColor: colors['card_bg'],
      title: Text(l.readerClipConfirm, style: TextStyle(color: colors['content_primary'])),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        // The preview gives way to the lines below it in a short window.
        Flexible(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: screen.height * _kMaxHeightShare),
            child: Image.memory(widget.jpeg, key: const ValueKey('clip-preview-image'), fit: BoxFit.contain),
          ),
        ),
        SizedBox(height: UIConstants.s(8)),
        Text(l.readerClipSize(widget.size.width.toInt(), widget.size.height.toInt()), style: secondary),
        // What Copy or Save did: its line kept, so nothing moves when it
        // says.
        Text(_done ?? '', key: const ValueKey('clip-done'), style: secondary),
      ]),
      actions: [
        if (_canShare) action('clip-share', l.readerClipShare, () => _share(widget.jpeg, widget.name, widget.origin)),
        if (canCopyImage) action('clip-copy', l.readerClipCopy, _copy),
        if (_canSave) action('clip-save', l.readerClipSave, _save),
        action('clip-close', MaterialLocalizations.of(context).closeButtonLabel, () => Navigator.pop(context)),
      ],
    );
  }
}
