// TV: tells Android when a text field has the focus, for the Chromecast's
// keyboard (MainActivity.kt's text editor stand-in): without it the
// keyboard shows but gets no text.

import 'dart:io';

import 'package:flutter/widgets.dart';

import '../../data/platform/television.dart';

/// Whether [node] is a text field's.
bool isTextFieldFocus(FocusNode? node) => node?.context?.findAncestorWidgetOfExactType<EditableText>() != null;

class TvTextInput extends StatefulWidget {
  final Widget child;

  /// Tells the device (Android only); tests stand in for it.
  final void Function(bool editing) tell;

  const TvTextInput({super.key, required this.child, this.tell = tellTextEditing});

  @override
  State<TvTextInput> createState() => _TvTextInputState();
}

/// Android: a text field has the focus ([editing]) or no longer has.
void tellTextEditing(bool editing) {
  if (!Platform.isAndroid) return;
  kDeviceChannel.invokeMethod<void>('textEditing', {'on': editing}).catchError((Object _) {});
}

class _TvTextInputState extends State<TvTextInput> {
  bool _editing = false;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_check);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_check);
    super.dispose();
  }

  void _check() {
    final editing = isTextFieldFocus(FocusManager.instance.primaryFocus);
    if (editing == _editing) return;
    _editing = editing;
    widget.tell(editing);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
