// The reader's overlays: top bar (back, title, menu), bottom bar (page
// counter and scrubber), the scrubber's page preview and the help popup.
// Sizes and colours are the Python reader's on desktop; on phones the bars
// are touch-sized (ReaderChromeMetrics), everything else is shared.
//
// port: ui/base_reader.py (header / footer overlays, reapply_theme overlay
//       styles, ThumbnailSlider popup, HelpPopover)

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../l10n/l10n.dart';
import '../../core/reader/page_background.dart';
import '../../core/reader/fit_zoom.dart';
import '../../core/reader/spreads.dart';
import '../../data/reader/page_source.dart';
import '../components/app_icon.dart';
import '../components/help_popover.dart';
import '../style/ui_constants.dart';
import 'reader_viewport.dart' show pageImageProvider;
import '../style/window_size.dart';

/// Python bg_icons: the Background Color menu's icons.
const Map<BackgroundMode, String> kBackgroundIcons = {
  BackgroundMode.black: 'fit_original',
  BackgroundMode.white: 'fit_page',
  BackgroundMode.custom: 'sliders',
  BackgroundMode.median: 'quality_smooth',
  BackgroundMode.vibrant: 'quality_smooth',
  BackgroundMode.contrast: 'quality_smooth',
  BackgroundMode.smooth: 'quality_smooth',
  BackgroundMode.gradient: 'quality_smooth',
  BackgroundMode.clean: 'quality_smooth',
  BackgroundMode.vibe: 'quality_smooth',
  BackgroundMode.vibeGradient: 'quality_smooth',
  BackgroundMode.temporalVibe: 'quality_smooth',
};

/// The menu's fit icons (their names: reader_labels.dart).
const Map<FitMode, String> kFitIcons = {
  FitMode.fitPage: 'fit_page',
  FitMode.fitWidth: 'fit_width',
  FitMode.fitHeight: 'fit_height',
  FitMode.original: 'fit_original',
  FitMode.custom: 'sliders',
};

/// The Display Mode menu's icons (their names: reader_labels.dart).
const Map<PageLayout, String> kLayoutIcons = {
  PageLayout.single: 'layout_single',
  PageLayout.spread: 'layout_double',
  PageLayout.auto: 'layout_auto',
};

/// Bar sizes (logical px, before UI scaling).
class ReaderChromeMetrics {
  final double headerHeight;
  final double buttonSize;
  final double iconSize;
  final double scrubberHeight;

  const ReaderChromeMetrics({
    required this.headerHeight,
    required this.buttonSize,
    required this.iconSize,
    required this.scrubberHeight,
  });

  /// Python _layout_overlays and READER_BTN_SIZE / READER_ICON_SIZE.
  static const desktop =
      ReaderChromeMetrics(headerHeight: 38, buttonSize: 36, iconSize: 20, scrubberHeight: 30);

  /// Touch-sized targets (Material's 48 px minimum).
  static const touch =
      ReaderChromeMetrics(headerHeight: 52, buttonSize: 48, iconSize: 24, scrubberHeight: 44);

  /// The footer: the scrubber across, and under it a row of buttons (the
  /// flow, the counter, the display mode), with its margins.
  double get footerHeight => _kFooterTop + scrubberHeight + buttonSize + _kFooterBottom;
}

// Text sizes before UI scaling: Python's, but the title 2 smaller than its
// 19 (asked for on desktop and tablets).
const double _kTitleFont = 17;
const double _kSubtitleFont = 15;

/// The compact (phone) layout's title and subtitle: smaller, as the
/// app's top bars are there (style/header_theme.dart).
const double kCompactReaderTitleFont = 15;
const double kCompactReaderSubtitleFont = 12;

/// Python header margins (10, 5, 10, 5): the title's top and bottom room.
const double _kTitleVerticalMargin = 5;
const double _kCounterFont = 16;

/// The footer's margins: above the scrubber, below the button row, and at
/// the sides.
const double _kFooterTop = 6;
const double _kFooterBottom = 4;
const double _kFooterSide = 10;

/// Room either side of the counter.
const double _kCounterPadding = 6;

/// A footer button's colour's strength when it doesn't apply (the layout
/// in continuous flow).
const double kReaderButtonDimmedAlpha = 0.35;

class ReaderHeader extends StatelessWidget {
  final ReaderChromeMetrics metrics;
  final Map<String, Color> colors;
  final String title;
  final String? subtitle;
  final VoidCallback onBack;

  /// A tap on the title shows the book's information (Python
  /// on_title_clicked).
  final VoidCallback? onTitleTap;

  /// Builds the menu button (it anchors the menu).
  final Widget menuButton;
  const ReaderHeader({
    super.key,
    required this.metrics,
    required this.colors,
    required this.title,
    required this.subtitle,
    required this.onBack,
    this.onTitleTap,
    required this.menuButton,
  });

  @override
  Widget build(BuildContext context) {
    final s = UIConstants.s;
    final sub = subtitle?.trim();
    final compact = WindowSizeClass.of(context).isCompact;
    final titleFont = s(compact ? kCompactReaderTitleFont : _kTitleFont);
    final subtitleFont = s(compact ? kCompactReaderSubtitleFont : _kSubtitleFont);
    return Material(
      color: colors['reader_overlay_bg'],
      child: SafeArea(
        bottom: false,
        // At least the bar height; taller when a subtitle takes a second
        // line (Python's title label is two lines in its 38 px bar).
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: s(metrics.headerHeight)),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: s(10)),
            child: Row(
              children: [
                ReaderBarButton(metrics: metrics, colors: colors, icon: 'back', tooltip: context.l10n.readerExitTooltip, onPressed: onBack),
                SizedBox(width: s(15)),
                Expanded(
                  child: MouseRegion(
                    cursor: onTitleTap == null ? MouseCursor.defer : SystemMouseCursors.click,
                    child: GestureDetector(
                      key: const ValueKey('reader-title-tap'),
                      behavior: HitTestBehavior.opaque,
                      onTap: onTitleTap,
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: s(_kTitleVerticalMargin)),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              title,
                              key: const ValueKey('reader-title'),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: colors['reader_overlay_text'], fontSize: titleFont),
                            ),
                            if (sub != null && sub.isNotEmpty)
                              Text(
                                sub,
                                key: const ValueKey('reader-subtitle'),
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: colors['reader_overlay_subtitle'],
                                  fontSize: subtitleFont,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: s(15)),
                menuButton,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A white icon button on the dark bars (Python "reader_button").
class ReaderBarButton extends StatelessWidget {
  final ReaderChromeMetrics metrics;
  final Map<String, Color> colors;
  final String icon;
  final String tooltip;
  final VoidCallback onPressed;

  /// TV: so the reader can put D-pad focus here.
  final FocusNode? focusNode;

  /// Off: dimmed, and does nothing.
  final bool enabled;

  const ReaderBarButton({
    super.key,
    required this.metrics,
    required this.colors,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.focusNode,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final size = UIConstants.s(metrics.buttonSize);
    return SizedBox(
      width: size,
      height: size,
      child: IconButton(
        padding: EdgeInsets.zero,
        tooltip: tooltip,
        onPressed: enabled ? onPressed : null,
        focusNode: focusNode,
        icon: AppIcon(icon,
            size: UIConstants.s(metrics.iconSize),
            color: enabled ? colors['reader_overlay_text'] : colors['reader_overlay_text']!.withValues(alpha: kReaderButtonDimmedAlpha)),
      ),
    );
  }
}

class ReaderFooter extends StatelessWidget {
  final ReaderChromeMetrics metrics;
  final Map<String, Color> colors;
  final String counter;

  /// The widest counter this book shows: the counter's slot fits it, so the
  /// scrubber doesn't shift as the numbers change.
  final String widestCounter;

  /// The PageScrubber (in TV mode wrapped to take D-pad focus).
  final Widget scrubber;

  /// Either side of the counter, under the scrubber: the reading flow's
  /// button and the display mode's; none on TV.
  final Widget? leading;
  final Widget? trailing;

  const ReaderFooter(
      {super.key, required this.metrics, required this.colors, required this.counter, required this.widestCounter, required this.scrubber, this.leading, this.trailing});

  /// [text]'s width in [style], as it would be drawn here.
  static double _textWidth(BuildContext context, String text, TextStyle style) => (TextPainter(
        text: TextSpan(text: text, style: DefaultTextStyle.of(context).style.merge(style)),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout())
          .width
          .ceilToDouble();

  @override
  Widget build(BuildContext context) {
    final s = UIConstants.s;
    final counterStyle = TextStyle(color: colors['reader_overlay_text'], fontSize: s(_kCounterFont), fontWeight: FontWeight.bold);
    return Material(
      color: colors['reader_overlay_bg'],
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: s(metrics.footerHeight),
          child: Padding(
            padding: EdgeInsets.fromLTRB(s(_kFooterSide), s(_kFooterTop), s(_kFooterSide), s(_kFooterBottom)),
            child: Column(
              children: [
                SizedBox(height: s(metrics.scrubberHeight), child: scrubber),
                // Centred under it: the flow, the counter, the display mode.
                SizedBox(
                  height: s(metrics.buttonSize),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ?leading,
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: s(_kCounterPadding)),
                        child: SizedBox(
                          width: _textWidth(context, widestCounter, counterStyle),
                          child: Text(counter, textAlign: TextAlign.center, maxLines: 1, style: counterStyle),
                        ),
                      ),
                      ?trailing,
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Python ThumbnailSlider popup.
const double _kPreviewWidth = 100;
const double _kPreviewHeight = 150;
const double _kPreviewGap = 10;
const double _kPreviewImageWidth = 96;
const double _kPreviewImageHeight = 136;

/// The page under the scrubber pointer, floating above it: "Page N" until
/// the page has loaded, then its image.
class ScrubPreview extends StatelessWidget {
  final PageSource source;
  final Map<String, Color> colors;
  final int page;

  /// The pointer's x and the scrubber's top, in the reader's coordinates.
  final Offset anchor;
  final double readerWidth;

  const ScrubPreview({
    super.key,
    required this.source,
    required this.colors,
    required this.page,
    required this.anchor,
    required this.readerWidth,
  });

  @override
  Widget build(BuildContext context) {
    final s = UIConstants.s;
    final w = s(_kPreviewWidth), h = s(_kPreviewHeight);
    final left = (anchor.dx - w / 2).clamp(0.0, (readerWidth - w).clamp(0.0, double.infinity)).toDouble();
    final top = (anchor.dy - h - s(_kPreviewGap)).clamp(0.0, double.infinity).toDouble();
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return Positioned(
      left: left,
      top: top,
      width: w,
      height: h,
      child: IgnorePointer(
        child: Container(
          decoration: BoxDecoration(
            color: colors['reader_popup_bg'],
            border: Border.all(color: colors['reader_popup_border']!, width: s(1).clamp(1, double.infinity).toDouble()),
            borderRadius: BorderRadius.circular(s(4)),
          ),
          alignment: Alignment.center,
          child: FutureBuilder<PageImage>(
            key: ValueKey(page),
            future: source.page(page),
            initialData: source.peek(page),
            builder: (context, snap) {
              final p = snap.data;
              if (p == null) {
                return Text(
                  context.l10n.readerPagePlaceholder(page + 1),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors['reader_overlay_text'], fontSize: s(11)),
                );
              }
              return SizedBox(
                width: s(_kPreviewImageWidth),
                height: s(_kPreviewImageHeight),
                child: Image(
                  image: pageImageProvider(p, s(_kPreviewImageWidth), dpr),
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                  gaplessPlayback: true,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Python HelpPopover, limited to controls that exist so far.
List<HelpSection> readerHelpSections(AppLocalizations l, {required bool fullScreen}) => [
      (
        l.readerHelpNavigation,
        [
          (l.keyLeftRightArrows, l.readerHelpPanTurn),
          (l.keyUpDown, l.readerHelpPanNextPrev),
          ('PgUp / PgDn', l.readerHelpStepPan),
          (l.keyEnterReturn, l.readerHelpOverlays),
          ('I', l.readerHelpInfo),
          ('M', l.readerHelpMenu),
          ('Home / End', l.readerHelpFirstLast),
          ('[ / ]', l.readerHelpPrevNextBook),
          (l.keySwipeDrag, l.readerHelpSwipe),
          if (fullScreen) ('F / F11', l.readerHelpFullscreen),
          ('Esc', l.readerExitTooltip),
        ],
      ),
      (
        l.readerHelpZoomPan,
        [
          (l.keyCtrlWheel, l.readerHelpDynamicZoom),
          (l.keyPinch, l.readerHelpPinch),
          ('+ / -', l.readerHelpStepZoom),
          ('0', l.readerHelpResetZoom),
          (l.keyDoubleClick, l.readerHelpCycleZoom),
          (l.keyDrag, l.readerHelpDragPan),
        ],
      ),
      (
        l.readerHelpFlowLayout,
        [
          ('R', l.readerHelpCycleFlow),
          ('L', l.readerHelpCycleDisplay),
          ('O', l.readerHelpSwapOffset),
          ('C', l.readerHelpCycleFit),
        ],
      ),
      (
        l.readerHelpSmartScroll,
        [
          (l.keySpaceWheelDown, l.readerHelpFlowPan),
          (l.keyShiftSpaceUp, l.readerHelpOppositePan),
          (l.keyPageEdge, l.readerHelpBumper),
        ],
      ),
    ];

/// The reader's help popup (Python HelpPopover "Reader Controls").
class ReaderHelp extends StatelessWidget {
  final Map<String, Color> colors;
  final bool fullScreen;
  final VoidCallback onClose;

  const ReaderHelp({super.key, required this.colors, required this.fullScreen, required this.onClose});

  @override
  Widget build(BuildContext context) => HelpPopover(
        title: context.l10n.readerHelpTitle,
        sections: readerHelpSections(context.l10n, fullScreen: fullScreen),
        colors: colors,
        onClose: onClose,
      );
}
