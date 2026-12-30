// A book's description, HTML or plain (core/metadata/description_text.dart),
// drawn as styled text; links open in the browser.
//
// port: Python's description labels (base_detail.py add_description,
//       mini_detail_popover.py): Qt rich text with setOpenExternalLinks.

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/metadata/description_text.dart';
import '../platform/open_link.dart';

class DescriptionView extends StatefulWidget {
  /// The runs to draw (descriptionRuns, perhaps cut by truncateRuns).
  final List<DescriptionRun> runs;
  final TextStyle style;

  /// Links' colour (underlined too).
  final Color linkColor;

  const DescriptionView({super.key, required this.runs, required this.style, required this.linkColor});

  @override
  State<DescriptionView> createState() => _DescriptionViewState();
}

class _DescriptionViewState extends State<DescriptionView> {
  final List<TapGestureRecognizer> _taps = [];

  void _clearTaps() {
    for (final t in _taps) {
      t.dispose();
    }
    _taps.clear();
  }

  @override
  void dispose() {
    _clearTaps();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _clearTaps();
    return Text.rich(
      TextSpan(children: [
        for (final r in widget.runs)
          TextSpan(
            text: r.text,
            style: TextStyle(
              fontWeight: r.bold ? FontWeight.bold : null,
              fontStyle: r.italic ? FontStyle.italic : null,
              color: r.link != null ? widget.linkColor : null,
              decoration: r.link != null ? TextDecoration.underline : null,
              decorationColor: r.link != null ? widget.linkColor : null,
            ),
            recognizer: r.link == null ? null : _tap(r.link!),
            mouseCursor: r.link == null ? null : SystemMouseCursors.click,
          ),
      ]),
      style: widget.style,
    );
  }

  TapGestureRecognizer _tap(String link) {
    final t = TapGestureRecognizer()..onTap = () => openLink(link);
    _taps.add(t);
    return t;
  }
}
