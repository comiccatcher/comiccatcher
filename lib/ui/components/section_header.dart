// The header of a collapsible section: chevron, title, an optional button
// right after the title, and optional trailing text. Shared by the feed
// browser's sections and the library's groups, in the library's style.
// Its menu, when it has one, opens with a right-click or a long press, where
// it was pressed.
//
// port: ui/components/section_header.py (SectionHeader: toggle button,
//       title, action widget, on_context_menu). Python draws the chevron in another colour;
//       v2 follows the Flutter library's style for now.

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../feed/card_cursor_controller.dart';
import '../keys/menu_back.dart';
import '../keys/tv_focus.dart' show afterTvHoldReleased;
import '../style/theme_manager.dart';
import '../style/ui_constants.dart';
import 'book_card.dart' show cardOutline;

// Sizes before UI scaling.
/// A section header menu's Expand All and Collapse All icons (Feather's
/// chevrons-down and chevrons-up).
const String kExpandAllIcon = 'chevrons_down';
const String kCollapseAllIcon = 'chevrons_up';

const double _kChevronSize = 18;
const double _kChevronGap = 8;
const double _kPadV = 8;
const double _kAfterTitleGap = 8;
const double _kTrailingFont = 12;

class SectionHeaderRow extends StatefulWidget {
  final String title;
  final bool collapsed;
  final Map<String, Color> colors;
  final VoidCallback onToggle;

  /// Right after the title (the browser's "More" button).
  final Widget? afterTitle;

  /// At the far end (the library's item count).
  final String? trailingText;

  /// The header's menu (right-click or long press); none when null or empty.
  final List<Widget>? menuItems;

  /// The keyboard cursor (a TV's D-pad) is on it: a card's accent ring.
  final bool atCursor;

  /// The card cursor and this header's section: the menu registers with it,
  /// for the keys to open (TV: a held Select).
  final CardCursorController? cursor;
  final int? section;

  const SectionHeaderRow({
    super.key,
    required this.title,
    required this.collapsed,
    required this.colors,
    required this.onToggle,
    this.afterTitle,
    this.trailingText,
    this.menuItems,
    this.atCursor = false,
    this.cursor,
    this.section,
  });

  @override
  State<SectionHeaderRow> createState() => _SectionHeaderRowState();
}

class _SectionHeaderRowState extends State<SectionHeaderRow> {
  final MenuController _menu = MenuController();

  bool get _hasMenu => widget.menuItems?.isNotEmpty ?? false;

  void _openMenu(Offset at) => _menu.open(position: at);

  /// The menu's items' focus, the first that takes it to start when the
  /// keys opened it.
  final List<FocusNode> _items = [];

  /// From the keys: under the header, its first item focused once Select
  /// is let go.
  void _openFromKeys() {
    _menu.open();
    afterTvHoldReleased(() {
      for (final n in _items) {
        final first = n.traversalDescendants.firstOrNull;
        if (first != null) return first.requestFocus();
      }
    });
  }

  void _register() {
    final cursor = widget.cursor, section = widget.section;
    if (cursor != null && section != null && _hasMenu) cursor.registerHeaderMenu(section, _openFromKeys);
  }

  void _unregister(SectionHeaderRow w) {
    final cursor = w.cursor, section = w.section;
    if (cursor != null && section != null) cursor.unregisterHeaderMenu(section, _openFromKeys);
  }

  @override
  void initState() {
    super.initState();
    _register();
  }

  @override
  void didUpdateWidget(SectionHeaderRow old) {
    super.didUpdateWidget(old);
    _unregister(old);
    _register();
  }

  @override
  void dispose() {
    _unregister(widget);
    for (final n in _items) {
      n.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final row = _row(context);
    if (!_hasMenu) return row;
    final items = widget.menuItems!;
    while (_items.length < items.length) {
      _items.add(FocusNode(skipTraversal: true, canRequestFocus: false));
    }
    return MenuAnchor(
      controller: _menu,
      onOpen: () {
        widget.cursor?.headerMenuOpen = true;
        MenuBack.instance.opened(_menu);
      },
      onClose: () {
        widget.cursor?.headerMenuOpen = false;
        MenuBack.instance.closed(_menu);
      },
      menuChildren: [
        // A remote's Back is the system Back, which closes the menu
        // (keys/menu_back.dart); its key is left to it.
        for (var i = 0; i < items.length; i++) Focus(focusNode: _items[i], child: items[i]),
      ],
      child: GestureDetector(
        onSecondaryTapDown: (d) => _openMenu(d.localPosition),
        onLongPressStart: (d) {
          Feedback.forLongPress(context);
          _openMenu(d.localPosition);
        },
        child: row,
      ),
    );
  }

  Widget _row(BuildContext context) {
    final s = UIConstants.s;
    final title = widget.title;
    final collapsed = widget.collapsed;
    final colors = widget.colors;
    final afterTitle = widget.afterTitle;
    final trailingText = widget.trailingText;
    // Drawn over the row: the row stays put as the cursor comes and goes.
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(UIConstants.cardRounding),
        border: widget.atCursor ? Border.fromBorderSide(cardOutline(colors, atCursor: true)) : null,
      ),
      child: Semantics(
        button: true,
        expanded: !collapsed,
        child: InkWell(
          onTap: widget.onToggle,
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: s(_kPadV)),
            child: Row(
              children: [
                Icon(
                  getIconData(collapsed ? 'chevron_right' : 'chevron_down'),
                  color: colors['content_primary'],
                  size: s(_kChevronSize),
                ),
                SizedBox(width: s(_kChevronGap)),
                // The title takes all the room the rest leaves (with a Spacer
                // beside it, it got only half), and the button stays after it.
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: UIConstants.fontSizeSectionHeader,
                            fontWeight: FontWeight.bold,
                            color: colors['content_primary'],
                          ),
                        ),
                      ),
                      if (afterTitle != null) ...[
                        SizedBox(width: s(_kAfterTitleGap)),
                        afterTitle,
                      ],
                    ],
                  ),
                ),
                if (trailingText != null) ...[
                  SizedBox(width: s(_kAfterTitleGap)),
                  Text(
                    trailingText,
                    style: TextStyle(fontSize: s(_kTrailingFont), color: colors['content_secondary']),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
