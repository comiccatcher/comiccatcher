// A help popup listing keys and what they do, by section: the reader's,
// and each view's (H / Ctrl+H). Centred; any click or key closes it.
//
// port: ui/components/help_popover.py (HelpPopover)

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../l10n/l10n.dart';
import '../style/ui_constants.dart';

/// One help row: the keys and what they do.
typedef HelpRow = (String keys, String action);

/// A titled list of rows, e.g. ('GLOBAL NAVIGATION', [...]).
typedef HelpSection = (String title, List<HelpRow> rows);

/// It takes the keyboard while open (so the key that closes it does
/// nothing else).
class HelpPopover extends StatefulWidget {
  final String title;
  final List<HelpSection> sections;
  final Map<String, Color> colors;
  final VoidCallback onClose;

  const HelpPopover({super.key, required this.title, required this.sections, required this.colors, required this.onClose});

  @override
  State<HelpPopover> createState() => _HelpPopoverState();
}

class _HelpPopoverState extends State<HelpPopover> {
  final FocusNode _focus = FocusNode(debugLabel: 'help');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    final onClose = widget.onClose;
    final s = UIConstants.s;
    final brand = colors['brand_primary']!;
    final text = colors['content_primary']!;
    final base = TextStyle(color: text, fontSize: s(13));
    final section = TextStyle(color: brand, fontSize: s(14), fontWeight: FontWeight.bold);
    return Focus(
      focusNode: _focus,
      onKeyEvent: (_, e) {
        if (e is KeyDownEvent) onClose();
        return KeyEventResult.handled;
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onClose,
        child: Center(
          child: Container(
            width: s(450),
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height - s(20)),
            margin: EdgeInsets.all(s(10)),
            decoration: BoxDecoration(
              color: colors['bg_header'],
              border: Border.all(color: brand, width: s(2).clamp(1, double.infinity).toDouble()),
              borderRadius: BorderRadius.circular(s(15)),
              boxShadow: [BoxShadow(color: colors['reader_help_shadow']!, blurRadius: s(30))],
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.all(s(25)),
              child: DefaultTextStyle(
                style: base,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(widget.title,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: brand, fontSize: s(18), fontWeight: FontWeight.bold)),
                    SizedBox(height: s(10)),
                    for (final (title, rows) in widget.sections) ...[
                      Padding(padding: EdgeInsets.only(top: s(10), bottom: s(8)), child: Text(title, style: section)),
                      for (final (keys, action) in rows)
                        Padding(
                          padding: EdgeInsets.only(bottom: s(8)),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: EdgeInsets.symmetric(horizontal: s(4)),
                                decoration: BoxDecoration(
                                  color: colors['reader_help_key_bg'],
                                  borderRadius: BorderRadius.circular(s(3)),
                                ),
                                child: Text(keys,
                                    style: monoText(base.copyWith(fontWeight: FontWeight.bold))),
                              ),
                              SizedBox(width: s(6)),
                              Expanded(child: Text(action)),
                            ],
                          ),
                        ),
                    ],
                    SizedBox(height: s(10)),
                    Text(
                      context.l10n.helpClose,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colors['content_secondary'], fontSize: s(11), fontStyle: FontStyle.italic),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
