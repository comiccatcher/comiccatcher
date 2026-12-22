// The reader's overlays: top bar (back, title, menu), bottom bar (page
// counter and scrubber), the scrubber's page preview and the help popup.
// Sizes and colours are the Python reader's on desktop; on phones the bars
// are touch-sized (ReaderChromeMetrics), everything else is shared.
//
// port: ui/base_reader.py (header / footer overlays, reapply_theme overlay
//       styles, ThumbnailSlider popup, HelpPopover)

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/reader/page_background.dart';
import '../../core/reader/fit_zoom.dart';
import '../../core/reader/spreads.dart';
import '../../data/reader/page_source.dart';
import '../components/app_icon.dart';
import '../style/ui_constants.dart';
import 'page_scrubber.dart';
import 'reader_viewport.dart' show pageImageProvider;

/// Python bg_icons: the Background Color menu's icons.
const Map<BackgroundMode, String> kBackgroundIcons = {
  BackgroundMode.black: 'fit_original',
  BackgroundMode.white: 'fit_page',
  BackgroundMode.custom: 'settings',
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

/// Python _FIT_LABELS and the menu's fit icons.
const Map<FitMode, String> kFitLabels = {
  FitMode.fitPage: 'Fit to Window',
  FitMode.fitWidth: 'Full Width',
  FitMode.fitHeight: 'Full Height',
  FitMode.original: 'Original Size',
  FitMode.custom: 'Custom Zoom',
};
const Map<FitMode, String> kFitIcons = {
  FitMode.fitPage: 'fit_page',
  FitMode.fitWidth: 'fit_width',
  FitMode.fitHeight: 'fit_height',
  FitMode.original: 'fit_original',
  FitMode.custom: 'settings',
};

/// Python _LAYOUT_LABELS and the Display Mode menu's icons.
const Map<PageLayout, String> kLayoutLabels = {
  PageLayout.single: 'Single Page',
  PageLayout.spread: 'Two-Page Spread',
  PageLayout.auto: 'Automatic Layout',
};
const Map<PageLayout, String> kLayoutIcons = {
  PageLayout.single: 'layout_single',
  PageLayout.spread: 'layout_double',
  PageLayout.auto: 'layout_auto',
};

/// Bar sizes (logical px, before UI scaling).
class ReaderChromeMetrics {
  final double headerHeight;
  final double footerHeight;
  final double buttonSize;
  final double iconSize;
  final double scrubberHeight;

  const ReaderChromeMetrics({
    required this.headerHeight,
    required this.footerHeight,
    required this.buttonSize,
    required this.iconSize,
    required this.scrubberHeight,
  });

  /// Python _layout_overlays and READER_BTN_SIZE / READER_ICON_SIZE.
  static const desktop =
      ReaderChromeMetrics(headerHeight: 38, footerHeight: 50, buttonSize: 36, iconSize: 20, scrubberHeight: 30);

  /// Touch-sized targets (Material's 48 px minimum).
  static const touch =
      ReaderChromeMetrics(headerHeight: 52, footerHeight: 60, buttonSize: 48, iconSize: 24, scrubberHeight: 44);
}

// Python text sizes (before UI scaling).
const double _kTitleFont = 19;
const double _kSubtitleFont = 15;

/// Python header margins (10, 5, 10, 5): the title's top and bottom room.
const double _kTitleVerticalMargin = 5;
const double _kCounterFont = 16;
const double _kCounterWidth = 95;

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
                ReaderBarButton(metrics: metrics, colors: colors, icon: 'back', tooltip: 'Exit Reader', onPressed: onBack),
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
                              style: TextStyle(color: colors['reader_overlay_text'], fontSize: s(_kTitleFont), fontWeight: FontWeight.bold),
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
                                  fontSize: s(_kSubtitleFont),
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

  const ReaderBarButton({
    super.key,
    required this.metrics,
    required this.colors,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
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
        onPressed: onPressed,
        icon: AppIcon(icon, size: UIConstants.s(metrics.iconSize), color: colors['reader_overlay_text']),
      ),
    );
  }
}

class ReaderFooter extends StatelessWidget {
  final ReaderChromeMetrics metrics;
  final Map<String, Color> colors;
  final String counter;
  final PageScrubber scrubber;

  const ReaderFooter({super.key, required this.metrics, required this.colors, required this.counter, required this.scrubber});

  @override
  Widget build(BuildContext context) {
    final s = UIConstants.s;
    return Material(
      color: colors['reader_overlay_bg'],
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: s(metrics.footerHeight),
          child: Padding(
            padding: EdgeInsets.fromLTRB(s(10), s(6), s(10), s(8)),
            child: Row(
              children: [
                SizedBox(
                  width: s(_kCounterWidth),
                  child: Text(
                    counter,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colors['reader_overlay_text'], fontSize: s(_kCounterFont), fontWeight: FontWeight.bold),
                  ),
                ),
                SizedBox(width: s(10)),
                Expanded(child: SizedBox(height: s(metrics.scrubberHeight), child: scrubber)),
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
                  'Page\n${page + 1}',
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

/// One help row: the keys and what they do.
typedef HelpRow = (String keys, String action);

/// Python HelpPopover, limited to controls that exist so far.
List<(String, List<HelpRow>)> readerHelpSections({required bool fullScreen}) => [
      (
        'NAVIGATION',
        [
          ('Left / Right', 'Pan or Turn Page (LtR/RtL)'),
          ('Up / Down', 'Pan or Next / Prev Page'),
          ('PgUp / PgDn', 'Step Pan or Next / Prev Page'),
          ('Enter / Return', 'Toggle UI Overlays'),
          ('I', 'Show Book Information'),
          ('M', 'Show Reader Settings Menu'),
          ('Home / End', 'First / Last Page'),
          ('[ / ]', 'Previous / Next Book (Flow sensitive)'),
          ('Swipe / Drag', 'Page-turn (2-finger or mouse drag)'),
          if (fullScreen) ('F / F11', 'Toggle Fullscreen'),
          ('Esc', 'Exit Reader'),
        ],
      ),
      (
        'ZOOM & PAN',
        [
          ('Ctrl + Wheel', 'Dynamic Zoom'),
          ('Pinch', 'Trackpad dynamic zoom'),
          ('+ / -', 'Step Zoom'),
          ('0', 'Reset Zoom (Fit Page)'),
          ('Double Click', 'Cycle Zoom Levels'),
          ('Drag', 'Pan when Zoomed In (mouse/2-finger)'),
        ],
      ),
      (
        'FLOW & LAYOUT',
        [
          ('R', 'Cycle Reading Flow (LtR > RtL > Cont)'),
          ('L', 'Cycle Display Mode (Single > Double > Auto)'),
          ('O', 'Swap Two-Page Offset'),
          ('C', 'Cycle Fit Mode (Fit > Width > Height > 1:1)'),
        ],
      ),
      (
        'SMART SCROLL',
        [
          ('Space / Wheel Dn', 'Pan in flow direction, then page turn'),
          ('Shift+Space / Up', 'Pan opposite flow, then page turn'),
          ('Page Edge', 'Navigation bumper requires second press'),
        ],
      ),
    ];

/// The help popup, centred; any click or key closes it. It takes the
/// keyboard while open (the reader has it otherwise, so autofocus would not).
class ReaderHelp extends StatefulWidget {
  final Map<String, Color> colors;
  final bool fullScreen;
  final VoidCallback onClose;

  const ReaderHelp({super.key, required this.colors, required this.fullScreen, required this.onClose});

  @override
  State<ReaderHelp> createState() => _ReaderHelpState();
}

class _ReaderHelpState extends State<ReaderHelp> {
  final FocusNode _focus = FocusNode(debugLabel: 'reader help');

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
                    Text('Reader Controls',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: brand, fontSize: s(18), fontWeight: FontWeight.bold)),
                    SizedBox(height: s(10)),
                    for (final (title, rows) in readerHelpSections(fullScreen: widget.fullScreen)) ...[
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
                                    style: base.copyWith(fontFamily: 'monospace', fontWeight: FontWeight.bold)),
                              ),
                              SizedBox(width: s(6)),
                              Expanded(child: Text(action)),
                            ],
                          ),
                        ),
                    ],
                    SizedBox(height: s(10)),
                    Text(
                      'Click anywhere or press any key to close',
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
