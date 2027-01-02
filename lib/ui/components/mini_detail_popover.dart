import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../l10n/l10n.dart';
import '../../core/metadata/formatting.dart';
import '../style/ui_constants.dart';
import '../style/window_size.dart';
import 'app_icon.dart';
import 'bubble_painter.dart';
import '../platform/open_link.dart';
import '../../core/metadata/description_text.dart';
import 'description_view.dart';
import '../keys/tv_focus.dart' show afterTvHoldReleased;

/// Lines the title and the subtitle may wrap to before they are cut off.
const int kPopoverTitleLines = 3;
const int kPopoverSubtitleLines = 2;

class PopoverAction {
  final String iconName;
  final String tooltip;
  final VoidCallback onPressed;

  /// Off: shown dimmed and not tappable (Python setEnabled(False)).
  final bool enabled;

  const PopoverAction({
    required this.iconName,
    required this.tooltip,
    required this.onPressed,
    this.enabled = true,
  });
}

/// A disabled action's icon opacity.
const double kPopoverActionDisabledOpacity = 0.35;

/// The loading spinner's size and its inset from the popover's corner.
// port: ui/components/mini_detail_popover.py (LoadingSpinner size=s(24), padding s(10))
const double kPopoverSpinnerSize = 24;
const double kPopoverSpinnerInset = 10;
const double kPopoverSpinnerStroke = 2;

class MiniDetailPopover extends StatefulWidget {
  final bool showCover;
  final Widget? coverWidget;

  /// Left out where the title is already on screen (the reader's header).
  final String? title;
  final String? subtitle;
  final String? series;
  final List<String> credits;
  final String? publisher;
  final String? published;
  final int? pages;
  final int? bytes;
  final String? description;

  /// What [description]'s relative links are relative to (a catalog page).
  final String? descriptionBaseUrl;
  final String? webUrl;
  final List<PopoverAction> actions;
  final Map<String, Color> colors;
  final String arrowSide;
  final double arrowPos;

  /// The cover above the details instead of beside them (narrow screens).
  final bool stacked;

  /// Scales the text only, not the layout.
  final double textScale;

  /// More details are on their way: a spinner in the corner.
  final bool loading;

  /// A line above the actions (e.g. that they apply to a selection).
  final String? actionsNote;

  /// TV mode: worked by a remote's D-pad. It starts on the first action
  /// (once the Select that opened it is let go); Left and Right go along
  /// the actions, Up onto the text, where Up and Down scroll it and Down
  /// at its end goes back to the actions. What has focus is ringed.
  final bool tv;

  const MiniDetailPopover({
    super.key,
    this.showCover = true,
    this.coverWidget,
    this.title,
    this.subtitle,
    this.series,
    this.credits = const [],
    this.publisher,
    this.published,
    this.pages,
    this.bytes,
    this.description,
    this.descriptionBaseUrl,
    this.webUrl,
    this.actions = const [],
    required this.colors,
    this.arrowSide = 'left',
    this.arrowPos = 0.5,
    this.stacked = false,
    this.textScale = 1.0,
    this.loading = false,
    this.actionsNote,
    this.tv = false,
  });

  @override
  State<MiniDetailPopover> createState() => _MiniDetailPopoverState();
}

class _MiniDetailPopoverState extends State<MiniDetailPopover> {
  final ScrollController _scroll = ScrollController();

  /// TV: the text's stop and the first enabled action's.
  final FocusNode _text = FocusNode(debugLabel: 'popover text');
  final FocusNode _firstAction = FocusNode(debugLabel: 'popover first action');

  @override
  void initState() {
    super.initState();
    _text.addListener(_ringChanged);
    // Not while the Select that opened it is still down: its repeats would
    // press the action.
    if (widget.tv) afterTvHoldReleased(() => mounted ? _firstAction.requestFocus() : null);
  }

  void _ringChanged() => setState(() {});

  @override
  void dispose() {
    _scroll.dispose();
    _text.dispose();
    _firstAction.dispose();
    super.dispose();
  }

  /// TV, on the text: Up and Down scroll it a step; Down at its end goes to
  /// the actions (Up at its top stays).
  KeyEventResult _onTextKey(FocusNode node, KeyEvent e) {
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    final down = e.logicalKey == LogicalKeyboardKey.arrowDown;
    if (!down && e.logicalKey != LogicalKeyboardKey.arrowUp) return KeyEventResult.ignored;
    final p = _scroll.hasClients ? _scroll.position : null;
    if (down && (p == null || p.pixels >= p.maxScrollExtent)) {
      _firstAction.requestFocus();
    } else if (p != null) {
      final step = p.viewportDimension * kPopoverScrollStep * (down ? 1 : -1);
      _scroll.animateTo((p.pixels + step).clamp(p.minScrollExtent, p.maxScrollExtent),
          duration: kPopoverScrollDuration, curve: Curves.easeOut);
    }
    return KeyEventResult.handled;
  }

  /// TV, on an action: Up goes to the text.
  KeyEventResult _onActionsKey(FocusNode node, KeyEvent e) {
    if (e is KeyUpEvent || e.logicalKey != LogicalKeyboardKey.arrowUp) return KeyEventResult.ignored;
    _text.requestFocus();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    final double s = UIConstants.scale(1.0);
    // Text sizes: the UI scale and this popover's text scale.
    final double t = s * widget.textScale;

    // Stacked, the cover sits above the details and needs no width of its
    // own: as narrow as without one (fits a phone unshrunk).
    final popoverWidth = (widget.showCover && !widget.stacked ? kPopoverWidthWithCover : kPopoverWidth) * s;
    final double arrowW = kPopoverArrowWidth * s;
    // The arrow adds to the side it points from.
    final sideArrow = widget.arrowSide == 'left' || widget.arrowSide == 'right';
    final endArrow = widget.arrowSide == 'top' || widget.arrowSide == 'bottom';
    final double totalWidth = popoverWidth + (sideArrow ? arrowW : 0);
    final title = widget.title;

    final List<String> pubParts = [];
    if (widget.publisher != null && widget.publisher!.isNotEmpty) pubParts.add(widget.publisher!);
    if (widget.published != null && widget.published!.isNotEmpty) pubParts.add(widget.published!);

    final List<String> sizeParts = [];
    if (widget.pages != null && widget.pages! > 0) sizeParts.add(context.l10n.pageCount(widget.pages!));
    if (widget.bytes != null && widget.bytes! > 0) sizeParts.add(fileSize(context.l10n, widget.bytes!));

    return Material(
      color: Colors.transparent,
      child: CustomPaint(
        painter: BubblePainter(
          backgroundColor: colors['card_bg']!,
          borderColor: colors['brand_primary']!,
          arrowSide: widget.arrowSide,
          arrowPos: widget.arrowPos,
        ),
        child: Stack(children: [
        Container(
          width: totalWidth,
          // Stacked, the cover and its gap come on top of the details.
          height: kPopoverHeight * s + (widget.stacked && widget.showCover ? (kPopoverCoverHeight + 20) * s : 0) + (endArrow ? arrowW : 0),
          padding: EdgeInsets.only(
            left: 12 * s + (widget.arrowSide == 'left' ? arrowW : 0),
            right: 12 * s + (widget.arrowSide == 'right' ? arrowW : 0),
            top: 12 * s + (widget.arrowSide == 'top' ? arrowW : 0),
            bottom: 12 * s + (widget.arrowSide == 'bottom' ? arrowW : 0),
          ),
          child: Flex(
            direction: widget.stacked ? Axis.vertical : Axis.horizontal,
            crossAxisAlignment: widget.stacked ? CrossAxisAlignment.stretch : CrossAxisAlignment.start,
            children: [
            // Cover (centred when stacked)
            if (widget.showCover) ...[
              Align(
                alignment: widget.stacked ? Alignment.center : Alignment.topLeft,
                widthFactor: 1,
                heightFactor: 1,
                child: SizedBox(
                  width: kPopoverCoverWidth * s,
                  height: kPopoverCoverHeight * s,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8 * s),
                    child: widget.coverWidget ?? Container(
                      color: colors['bg_item_hover'],
                      child: Center(
                        child: Icon(Icons.book, size: 40 * s, color: colors['content_secondary']),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 20 * s, height: 20 * s),
            ],
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _textStop(colors, s, SingleChildScrollView(
                      controller: _scroll,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // The heading (its link too) scrolls with the rest:
                          // one text, only the actions fixed below.
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (title != null && title.isNotEmpty)
                                    Text(
                                      title,
                                      style: TextStyle(
                                        color: colors['content_primary'],
                                        fontSize: 16 * t,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      maxLines: kPopoverTitleLines,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (widget.subtitle != null && widget.subtitle!.isNotEmpty)
                                      Text(
                                        widget.subtitle!,
                                        // The detail page's subtitle colour.
                                        style: TextStyle(
                                          color: colors['brand_primary'],
                                          fontSize: 14 * t,
                                        ),
                                        maxLines: kPopoverSubtitleLines,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    if (widget.series != null && widget.series!.isNotEmpty)
                                      Text(
                                        widget.series!,
                                        style: TextStyle(
                                          color: colors['content_primary'],
                                          fontSize: 13 * t,
                                          fontStyle: FontStyle.italic,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    if (pubParts.isNotEmpty)
                                      Text(
                                        pubParts.join(' • '),
                                        style: TextStyle(
                                          color: colors['content_secondary'],
                                          fontSize: 12 * t,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    if (sizeParts.isNotEmpty)
                                      Text(
                                        sizeParts.join(' • '),
                                        style: TextStyle(
                                          color: colors['content_secondary'],
                                          fontSize: 12 * t,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                  ],
                                ),
                              ),
                              if (widget.webUrl != null && widget.webUrl!.isNotEmpty)
                                Padding(
                                  padding: EdgeInsets.only(left: 8 * s),
                                  child: Tooltip(
                                    message: context.l10n.openInBrowser(widget.webUrl!),
                                    child: InkWell(
                                      onTap: () => openLink(widget.webUrl!),
                                      child: AppIcon(
                                        'globe',
                                        size: 24 * s,
                                        color: colors['brand_primary'],
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          SizedBox(height: 8 * s),
                          Divider(color: colors['layout_divider'], height: 1),
                          SizedBox(height: 8 * s),
                          // Python: a grid, the role column as wide as its
                          // widest role, names wrapping beside it.
                          if (widget.credits.isNotEmpty) ...[
                            Table(
                              columnWidths: const {0: IntrinsicColumnWidth(), 1: FlexColumnWidth()},
                              children: [
                                for (final c in widget.credits)
                                  TableRow(children: [
                                    Padding(
                                      padding: EdgeInsets.only(right: 4 * s, bottom: 4 * s),
                                      child: Text(
                                        context.l10n.labelColon(creditRole(context.l10n, c.split(':').first.trim())),
                                        style: TextStyle(
                                          color: colors['content_secondary'],
                                          fontSize: 12 * t,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.only(bottom: 4 * s),
                                      child: Text(
                                        c.contains(':') ? c.substring(c.indexOf(':') + 1).trim() : '',
                                        style: TextStyle(
                                          color: colors['content_primary'],
                                          fontSize: 12 * t,
                                        ),
                                      ),
                                    ),
                                  ]),
                              ],
                            ),
                            SizedBox(height: 8 * s),
                          ],
                          // Python: rich text when it looks like HTML, links open.
                          if (widget.description != null && widget.description!.isNotEmpty)
                            DescriptionView(
                              runs: descriptionRuns(widget.description!, baseUrl: widget.descriptionBaseUrl),
                              linkColor: colors['brand_primary']!,
                              style: TextStyle(
                                color: colors['content_primary'],
                                fontSize: 13 * t,
                              ),
                            ),
                        ],
                      ),
                    )),
                  ),
                  SizedBox(height: 12 * s),
                  if (widget.actionsNote case final note?) ...[
                    Text(
                      note,
                      key: const ValueKey('popover-actions-note'),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colors['content_secondary'], fontSize: 12 * t),
                    ),
                    SizedBox(height: 6 * s),
                  ],
                  // Actions
                  if (widget.actions.isNotEmpty)
                    Focus(
                      canRequestFocus: false,
                      skipTraversal: true,
                      onKeyEvent: widget.tv ? _onActionsKey : null,
                      child: SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          alignment: WrapAlignment.spaceEvenly,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          runSpacing: 8 * s,
                          children: [
                            for (final (i, action) in widget.actions.indexed)
                              _ActionButton(
                                action: action,
                                colors: colors,
                                focusNode: i == widget.actions.indexWhere((a) => a.enabled) ? _firstAction : null,
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
        // Python LoadingSpinner: top right, over the details.
        if (widget.loading)
          Positioned(
            top: (kPopoverSpinnerInset * s) + (widget.arrowSide == 'top' ? arrowW : 0),
            right: (kPopoverSpinnerInset * s) + (widget.arrowSide == 'right' ? arrowW : 0),
            child: SizedBox.square(
              dimension: kPopoverSpinnerSize * s,
              child: CircularProgressIndicator(strokeWidth: kPopoverSpinnerStroke * s, color: colors['brand_primary']),
            ),
          ),
        ]),
      ),
    );
  }

  /// TV: the text, a stop for the D-pad (ringed while it has it).
  Widget _textStop(Map<String, Color> colors, double s, Widget text) {
    if (!widget.tv) return text;
    return Focus(
      focusNode: _text,
      onKeyEvent: _onTextKey,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4 * s),
          border: _text.hasFocus ? Border.all(color: colors['brand_primary']!, width: kPopoverFocusRing * s) : null,
        ),
        child: text,
      ),
    );
  }
}

/// An action's icon button, ringed while it has focus (a keyboard's, a
/// remote's).
class _ActionButton extends StatefulWidget {
  final PopoverAction action;
  final Map<String, Color> colors;
  final FocusNode? focusNode;
  const _ActionButton({required this.action, required this.colors, this.focusNode});

  @override
  State<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<_ActionButton> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final s = UIConstants.scale(1.0);
    final action = widget.action;
    final radius = BorderRadius.circular(4 * s);
    return Tooltip(
      message: action.tooltip,
      child: InkWell(
        focusNode: widget.focusNode,
        onTap: action.enabled ? action.onPressed : null,
        onFocusChange: (focused) => setState(() => _focused = focused),
        borderRadius: radius,
        child: Container(
          padding: EdgeInsets.all(4 * s),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: _focused ? Border.all(color: widget.colors['brand_primary']!, width: kPopoverFocusRing * s) : null,
          ),
          child: Opacity(
            opacity: action.enabled ? 1 : kPopoverActionDisabledOpacity,
            child: AppIcon(action.iconName, size: 24 * s, color: widget.colors['brand_primary']),
          ),
        ),
      ),
    );
  }
}

/// The focus ring's width (before UI scaling).
const double kPopoverFocusRing = 2;

/// TV: a step of the text's scrolling (a share of its height), and its
/// animation.
const double kPopoverScrollStep = 0.6;
const Duration kPopoverScrollDuration = Duration(milliseconds: 150);

/// The popover's size (Python MiniDetailPopover): wider with a cover.
const double kPopoverWidth = 320;
const double kPopoverWidthWithCover = 460;
const double kPopoverHeight = 340;
const double kPopoverArrowWidth = 15;

/// The cover's size beside the details.
const double kPopoverCoverWidth = 140;
const double kPopoverCoverHeight = 210;

/// Whether a popover has room for a cover ([kPopoverWidthWithCover]) on a
/// window [width] wide: an expanded one (a landscape tablet, a desktop),
/// whatever it's beside, so its size doesn't change from place to place.
bool coverPopoverFits(double width) => WindowSizeClass.forWidth(width) == WindowSizeClass.expanded;

/// The arrow side of a popover without a tail.
const String kPopoverNoArrow = 'none';

/// Python ViewportHelper.position_popover: a popover beside [target] (a
/// global rect), on its right, or its left where the right has no room;
/// kept on screen, its arrow pointing at the target's middle. Not in
/// Python: a target with room on neither side (a list row) has it at the
/// screen's right, level with it and without a tail, over the row's end
/// rather than its start (its cover and title). It is a
/// route over the app, so Esc or a click outside closes it. [builder]
/// gets the arrow's side and place, and a function that closes it.
///
/// Not in Python: on a phone ([WindowSizeClass.compact]) the popover would
/// cover its card anyway, so it is centred on the screen, without a tail.
Future<void> showAnchoredPopover({
  required BuildContext context,
  required Rect target,
  required double width,
  required double height,
  required Widget Function(BuildContext context, String arrowSide, double arrowPos, VoidCallback close) builder,
}) {
  return Navigator.of(context, rootNavigator: true).push(PageRouteBuilder<void>(
    opaque: false,
    barrierDismissible: true,
    barrierColor: Colors.transparent,
    // Shown and closed at once (Python's popover), not a page sliding in.
    transitionDuration: Duration.zero,
    reverseTransitionDuration: Duration.zero,
    pageBuilder: (context, _, __) {
      void close() => Navigator.of(context).pop();
      final screen = MediaQuery.sizeOf(context);
      final outside = Positioned.fill(
        // A click outside, either button, closes it.
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: close,
          onSecondaryTap: close,
        ),
      );
      if (WindowSizeClass.forWidth(screen.width).isCompact) {
        return Stack(children: [
          outside,
          Center(
            child: Material(
              color: Colors.transparent,
              child: builder(context, kPopoverNoArrow, 0.5, close),
            ),
          ),
        ]);
      }
      var arrowSide = 'left';
      var left = target.right;
      var top = target.center.dy - height / 2;
      if (left + width > screen.width) {
        arrowSide = 'right';
        left = target.left - width;
      }
      if (left < 0) {
        arrowSide = kPopoverNoArrow;
        left = math.max(0, screen.width - width);
      }
      var arrowPos = 0.5;
      if (top + height > screen.height) {
        final overflow = top + height - screen.height;
        top -= overflow;
        arrowPos = (height / 2 + overflow) / height;
      } else if (top < 0) {
        final overflow = -top;
        top += overflow;
        arrowPos = (height / 2 - overflow) / height;
      }
      return Stack(
        children: [
          outside,
          Positioned(
            left: left,
            top: top,
            child: Material(
              color: Colors.transparent,
              child: builder(context, arrowSide, arrowPos.clamp(0.1, 0.9), close),
            ),
          ),
        ],
      );
    },
  ));
}

/// Actions that close the popover before acting.
List<PopoverAction> closingActions(List<PopoverAction> actions, VoidCallback close) => [
      for (final a in actions)
        PopoverAction(
          iconName: a.iconName,
          tooltip: a.tooltip,
          enabled: a.enabled,
          onPressed: () {
            close();
            a.onPressed();
          },
        ),
    ];

/// Python MiniDetailPopover.populate(data, title, subtitle) and show,
/// beside [target] (a global rect): [data] as formatLibraryMetadata or
/// formatOpdsPublication give it.
void showMiniDetailPopover({
  required BuildContext context,
  required Rect target,
  required Map<String, dynamic> data,
  bool showCover = true,
  Widget? cover,
  String? title,
  String? subtitle,
  List<PopoverAction> actions = const [],
  String? actionsNote,
  required Map<String, Color> colors,
  bool tv = false,
}) {
  final s = UIConstants.scale(1.0);
  showAnchoredPopover(
    context: context,
    target: target,
    width: ((showCover ? kPopoverWidthWithCover : kPopoverWidth) + kPopoverArrowWidth) * s,
    height: kPopoverHeight * s,
    builder: (context, arrowSide, arrowPos, close) => miniDetailFromData(
      data,
      arrowSide: arrowSide,
      arrowPos: arrowPos,
      colors: colors,
      cover: cover,
      showCover: showCover,
      title: title,
      subtitle: subtitle,
      actions: closingActions(actions, close),
      actionsNote: actionsNote,
      tv: tv,
    ),
  );
}

/// Python MiniDetailPopover.populate from its data dict
/// (formatOpdsPublication, formatLibraryMetadata): the credits merged as
/// format_artist_credits does, the first web link.
MiniDetailPopover miniDetailFromData(
  Map<String, dynamic> data, {
  Key? key,
  required Map<String, Color> colors,
  Widget? cover,
  bool showCover = true,
  String? title,
  String? subtitle,
  String arrowSide = 'left',
  double arrowPos = 0.5,
  bool stacked = false,
  double textScale = 1.0,
  List<PopoverAction> actions = const [],
  String? descriptionBaseUrl,
  bool loading = false,
  String? actionsNote,
  bool tv = false,
}) {
  String? text(String k) {
    final v = data[k];
    return v == null || '$v'.trim().isEmpty ? null : '$v';
  }

  int? number(String k) => int.tryParse('${data[k] ?? ''}');

  final roles = <String, String>{};
  for (final line in (text('credits') ?? '').split('\n')) {
    final colon = line.indexOf(':');
    if (colon > 0) roles[line.substring(0, colon).trim()] = line.substring(colon + 1).trim();
  }
  final web = text('web')?.split(',').map((u) => u.trim()).where((u) => u.isNotEmpty).firstOrNull;

  return MiniDetailPopover(
    key: key,
    colors: colors,
    coverWidget: cover,
    showCover: showCover,
    title: title,
    subtitle: subtitle,
    series: text('series'),
    credits: formatArtistCredits(roles),
    publisher: text('publisher'),
    published: text('published'),
    pages: number('pages'),
    bytes: number('bytes'),
    description: text('summary'),
    descriptionBaseUrl: descriptionBaseUrl,
    webUrl: web,
    arrowSide: arrowSide,
    arrowPos: arrowPos,
    stacked: stacked,
    textScale: textScale,
    actions: actions,
    loading: loading,
    actionsNote: actionsNote,
    tv: tv,
  );
}
