import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/metadata/formatting.dart';
import '../style/ui_constants.dart';
import 'app_icon.dart';
import 'bubble_painter.dart';

class PopoverAction {
  final String iconName;
  final String tooltip;
  final VoidCallback onPressed;

  const PopoverAction({
    required this.iconName,
    required this.tooltip,
    required this.onPressed,
  });
}

/// Touch screens are read closer to small text: the popover's text grows
/// by this much there (its layout does not).
const double kTouchPopoverTextScale = 1.15;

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
  final String? webUrl;
  final List<PopoverAction> actions;
  final Map<String, Color> colors;
  final String arrowSide;
  final double arrowPos;

  /// The cover above the details instead of beside them (narrow screens).
  final bool stacked;

  /// Scales the text only (e.g. kTouchPopoverTextScale on touch screens).
  final double textScale;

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
    this.webUrl,
    this.actions = const [],
    required this.colors,
    this.arrowSide = 'left',
    this.arrowPos = 0.5,
    this.stacked = false,
    this.textScale = 1.0,
  });

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  @override
  State<MiniDetailPopover> createState() => _MiniDetailPopoverState();
}

class _MiniDetailPopoverState extends State<MiniDetailPopover> {
  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    final double s = UIConstants.scale(1.0);
    // Text sizes: the UI scale and this popover's text scale.
    final double t = s * widget.textScale;

    // Stacked, the cover sits above the details and needs no width of its
    // own: as narrow as without one (fits a phone unshrunk).
    final popoverWidth = widget.showCover && !widget.stacked ? 460 * s : 320 * s;
    final double arrowW = 15 * s;
    // The arrow adds to the side it points from.
    final sideArrow = widget.arrowSide == 'left' || widget.arrowSide == 'right';
    final endArrow = widget.arrowSide == 'top' || widget.arrowSide == 'bottom';
    final double totalWidth = popoverWidth + (sideArrow ? arrowW : 0);
    final title = widget.title;

    final List<String> pubParts = [];
    if (widget.publisher != null && widget.publisher!.isNotEmpty) pubParts.add(widget.publisher!);
    if (widget.published != null && widget.published!.isNotEmpty) pubParts.add(widget.published!);

    final List<String> sizeParts = [];
    if (widget.pages != null && widget.pages! > 0) sizeParts.add('${widget.pages} pages');
    if (widget.bytes != null && widget.bytes! > 0) sizeParts.add(widget._formatBytes(widget.bytes!));

    return Material(
      color: Colors.transparent,
      child: CustomPaint(
        painter: BubblePainter(
          backgroundColor: colors['card_bg']!,
          borderColor: colors['brand_primary']!,
          arrowSide: widget.arrowSide,
          arrowPos: widget.arrowPos,
        ),
        child: Container(
          width: totalWidth,
          // Stacked, the cover and its gap come on top of the details.
          height: 340 * s + (widget.stacked && widget.showCover ? (210 + 20) * s : 0) + (endArrow ? arrowW : 0),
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
                  width: 140 * s,
                  height: 210 * s,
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
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (widget.subtitle != null && widget.subtitle!.isNotEmpty)
                              Text(
                                widget.subtitle!,
                                style: TextStyle(
                                  color: colors['content_secondary'],
                                  fontSize: 14 * t,
                                ),
                                maxLines: 1,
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
                            message: 'Open in browser: ${widget.webUrl}',
                            child: InkWell(
                              onTap: () => launchUrl(Uri.parse(widget.webUrl!)),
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
                  
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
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
                                        '${c.split(':').first.trim()}:',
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
                          if (widget.description != null && widget.description!.isNotEmpty)
                            Text(
                              widget.description!,
                              style: TextStyle(
                                color: colors['content_primary'],
                                fontSize: 13 * t,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 12 * s),
                  // Actions
                  if (widget.actions.isNotEmpty)
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceEvenly,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        runSpacing: 8 * s,
                      children: widget.actions.map((action) {
                        return Tooltip(
                          message: action.tooltip,
                          child: InkWell(
                            onTap: action.onPressed,
                            borderRadius: BorderRadius.circular(4 * s),
                            child: Container(
                              padding: EdgeInsets.all(4 * s),
                              child: AppIcon(
                                action.iconName,
                                size: 24 * s,
                                color: colors['brand_primary'],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

void showMiniDetailPopover({
  required BuildContext context,
  required Offset targetOffset,
  required Size targetSize,
  bool showCover = true,
  Widget? coverWidget,
  String? title,
  String? subtitle,
  String? series,
  List<String> credits = const [],
  String? publisher,
  String? published,
  int? pages,
  int? bytes,
  String? description,
  String? webUrl,
  List<PopoverAction> actions = const [],
  required Map<String, Color> colors,
}) {
  final overlayState = Overlay.of(context);
  late OverlayEntry overlayEntry;

  overlayEntry = OverlayEntry(
    builder: (context) {
      final double s = UIConstants.scale(1.0);
      final double arrowW = 15 * s;
      final double popoverWidth = (showCover ? 460 * s : 320 * s) + arrowW;
      final double popoverHeight = 340 * s;
      
      final screenSize = MediaQuery.of(context).size;
      
      String arrowSide = 'left';
      double left = targetOffset.dx + targetSize.width;
      double top = targetOffset.dy - (popoverHeight / 2) + (targetSize.height / 2);

      if (left + popoverWidth > screenSize.width) {
        arrowSide = 'right';
        left = targetOffset.dx - popoverWidth;
      }
      if (left < 0) left = 0;
      
      double arrowPos = 0.5;
      if (top + popoverHeight > screenSize.height) {
        double overflow = (top + popoverHeight) - screenSize.height;
        top -= overflow;
        arrowPos = (popoverHeight / 2 + overflow) / popoverHeight;
      } else if (top < 0) {
        double overflow = -top;
        top += overflow;
        arrowPos = (popoverHeight / 2 - overflow) / popoverHeight;
      }
      arrowPos = arrowPos.clamp(0.1, 0.9);

      // Wrap actions so they close the popover
      final wrappedActions = actions.map((a) => PopoverAction(
        iconName: a.iconName,
        tooltip: a.tooltip,
        onPressed: () {
          overlayEntry.remove();
          a.onPressed();
        },
      )).toList();

      return Stack(
        children: [
          // Invisible dismiss background
          Positioned.fill(
            child: GestureDetector(
              onTap: () {
                overlayEntry.remove();
              },
              onSecondaryTap: () {
                overlayEntry.remove();
              },
              behavior: HitTestBehavior.opaque,
              child: Container(
                color: Colors.transparent,
              ),
            ),
          ),
          Positioned(
            left: left,
            top: top,
            child: Material(
              color: Colors.transparent,
              child: MiniDetailPopover(
                arrowSide: arrowSide,
                arrowPos: arrowPos,
                colors: colors,
                showCover: showCover,
                coverWidget: coverWidget,
                title: title,
                subtitle: subtitle,
                series: series,
                credits: credits,
                publisher: publisher,
                published: published,
                pages: pages,
                bytes: bytes,
                description: description,
                webUrl: webUrl,
                actions: wrappedActions,
              ),
            ),
          ),
        ],
      );
    },
  );

  overlayState.insert(overlayEntry);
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
    webUrl: web,
    arrowSide: arrowSide,
    arrowPos: arrowPos,
    stacked: stacked,
    textScale: textScale,
  );
}
