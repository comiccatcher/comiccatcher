// After leaving TV mode: keep the new interface, or go back to TV by
// itself after a countdown, as a TV's picture settings do. A remote that
// can't work the new interface can't press Keep, so no one is stranded.
//
// New in v2.

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';

/// How long the new interface waits for Keep before going back.
const int kKeepModeSeconds = 15;

/// True when Keep was pressed; false when Switch Back was, or the time ran
/// out (or Back).
Future<bool> askKeepMode(BuildContext context, Map<String, Color> colors, {int seconds = kKeepModeSeconds}) async =>
    await showDialog<bool>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: false,
      builder: (_) => KeepModeDialog(colors: colors, seconds: seconds),
    ) ??
    false;

class KeepModeDialog extends StatefulWidget {
  final Map<String, Color> colors;
  final int seconds;

  const KeepModeDialog({super.key, required this.colors, this.seconds = kKeepModeSeconds});

  @override
  State<KeepModeDialog> createState() => _KeepModeDialogState();
}

class _KeepModeDialogState extends State<KeepModeDialog> {
  late int _left = widget.seconds;
  late final Timer _timer = Timer.periodic(const Duration(seconds: 1), (_) {
    if (!mounted) return;
    if (_left <= 1) {
      Navigator.of(context).pop(false);
    } else {
      setState(() => _left--);
    }
  });

  @override
  void initState() {
    super.initState();
    _timer; // starts it
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    final l = context.l10n;
    return AlertDialog(
      backgroundColor: colors['card_bg'],
      title: Text(l.keepModeTitle, style: TextStyle(color: colors['content_primary'])),
      content: Text(l.keepModeMessage(_left), style: TextStyle(color: colors['content_secondary'])),
      actions: [
        // Switch Back has the focus to start: the safe answer.
        TextButton(
          autofocus: true,
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l.keepModeSwitchBack, style: TextStyle(color: colors['content_secondary'])),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l.keepModeKeep, style: TextStyle(color: colors['brand_primary'])),
        ),
      ],
    );
  }
}
