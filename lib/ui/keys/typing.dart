// Plain-letter shortcuts (H, F...) must not fire while the user types in a
// text field: Python's is_input_focused check (app_layout eventFilter).

import 'package:flutter/widgets.dart';

/// Whether the keyboard focus is in a text field.
bool get typingInTextField {
  final context = FocusManager.instance.primaryFocus?.context;
  if (context == null) return false;
  return context.widget is EditableText || context.findAncestorStateOfType<EditableTextState>() != null;
}

/// A shortcut action that stands aside while the user types: the key then
/// goes to the text field as a character.
class NotWhileTypingAction<T extends Intent> extends CallbackAction<T> {
  NotWhileTypingAction({required super.onInvoke});

  @override
  bool isEnabled(T intent) => !typingInTextField;
}
