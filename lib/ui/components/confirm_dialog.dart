// The app's questions and notices: one look, in the theme's colours.
//
// port: Python QMessageBox.question / QMessageBox.information

import 'package:flutter/material.dart';

const String kCancelLabel = 'Cancel';

/// Asks [message] under [title]: true when [confirmLabel] is chosen, false
/// for [cancelLabel] or when dismissed. [destructive] draws the confirm
/// button in the danger colour.
Future<bool> confirmDialog(
  BuildContext context, {
  required Map<String, Color> colors,
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = kCancelLabel,
  bool destructive = false,
}) async {
  final yes = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: colors['card_bg'],
      title: Text(title, style: TextStyle(color: colors['content_primary'])),
      content: Text(message, style: TextStyle(color: colors['content_secondary'])),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(cancelLabel, style: TextStyle(color: colors['content_secondary'])),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirmLabel, style: TextStyle(color: colors[destructive ? 'status_danger' : 'brand_primary'])),
        ),
      ],
    ),
  );
  return yes ?? false;
}

/// Tells [message] under [title], with an OK button.
Future<void> messageDialog(
  BuildContext context, {
  required Map<String, Color> colors,
  required String title,
  required String message,
}) =>
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: colors['card_bg'],
        title: Text(title, style: TextStyle(color: colors['content_primary'])),
        content: Text(message, style: TextStyle(color: colors['content_secondary'])),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(MaterialLocalizations.of(context).okButtonLabel, style: TextStyle(color: colors['brand_primary'])),
          ),
        ],
      ),
    );
