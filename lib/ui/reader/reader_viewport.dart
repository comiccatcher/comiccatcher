// The reader's page viewport: draws one page, its pull-to-turn arrow, and
// hosts the input adapters. State and every decision live in
// ReaderController; how input behaves per device in ReaderBehavior.
//
// Spec §8 "Touch reinterpretation". Not InteractiveViewer: its gesture model
// cannot express typewriter steps or pull-to-turn.
//
// Page turning is the Python reader's: pages change instantly (no sliding
// strip, no neighbour peeking in).
//   drag (finger, mouse, trackpad two-finger pan): pans what is larger than
//     the screen; past a horizontal edge (or at once, when the page fits the
//     width) the pull builds up damped and a round arrow slides in from that
//     side, turning to the accent colour once a release would turn the
//     page. Pan lock per device profile (Python: trackpad yes, mouse no).
//   pinch (touch, trackpad): zoom around the fingers, rubber-banding
//   double tap: zoom in on that point; when zoomed, back to fit
//   tap / click: side thirds = back / forward (typewriter steps when
//     zoomed), middle = toggle the chrome
//   mouse wheel: smart step; Ctrl+wheel: zoom under the mouse
//   keys: see keyboard_input.dart
//
// port: ui/base_reader.py (view and overlays), components/nav_indicator.py

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/reader/page_background.dart';
import '../../core/reader/reader_behavior.dart';
import '../../core/reader/spreads.dart';
import '../../data/reader/page_source.dart';
import '../style/ui_constants.dart';
import 'input/keyboard_input.dart';
import 'input/pointer_input.dart';
import 'page_sample.dart';
import 'reader_controller.dart';

/// Re-decoded page widths are rounded up to this, so small zoom changes do
/// not re-decode.
/// The icon shown for a page that could not be decoded.
const double kBrokenPageIconSize = 48;

const int kDecodeWidthStep = 256;

/// The image for page [p] decoded for [logicalWidth] on screen. The page
/// widget and the neighbour pre-decode both use this, so a turn finds the
/// decoded image already in the image cache (same provider key).
ImageProvider pageImageProvider(PageImage p, double logicalWidth, double dpr) {
  final wanted = (logicalWidth * dpr / kDecodeWidthStep).ceil() * kDecodeWidthStep;
  final decode = math.min(p.width, math.max(kDecodeWidthStep, wanted));
  return ResizeImage(MemoryImage(p.bytes), width: decode, policy: ResizeImagePolicy.fit);
}

/// The debug zoom badge (Python zoom_label: bold, 12 px).
const double kZoomBadgeFontSize = 12;
const double kZoomBadgePadding = 8;

/// Python zoom_label text: f"{int(view_scale * 100)}%".
String zoomLevelLabel(double scale) => '${(scale * 100).truncate()}%';

class ReaderViewport extends StatefulWidget {
  final PageSource source;

  /// The page shown. The viewport reports turns through [onIndexChanged];
  /// the parent may also set it (scrubber jumps).
  final int index;
  final ValueChanged<int> onIndexChanged;
  final VoidCallback onToggleChrome;

  /// Called when a turn is attempted past the first (false) or last (true)
  /// page (the adjacent-book card hangs off this later).
  final ValueChanged<bool>? onBoundary;

  /// The reader acted on the page (see ReaderController.onReadingAction).
  final VoidCallback? onReadingAction;

  /// Escape: leave the reader.
  final VoidCallback? onExit;

  /// TV: Select tapped (see ReaderController.onSelect).
  final bool Function()? onSelect;

  /// TV: the remote's Back (see ReaderController.onBack).
  final VoidCallback? onBack;

  /// Actions the screen owns (help, menu, full screen).
  final ValueChanged<ReaderAction>? onScreenAction;
  final bool rtl;

  /// Single, two-page or automatic; the first page shown alone; the
  /// pairing shifted by a page (see core/reader/spreads.dart).
  final PageLayout layout;
  final bool firstPageIsCover;
  final bool offsetSwapped;
  /// Theme colours (reader_page_bg, reader_overlay_text_dim).
  final Map<String, Color> colors;

  /// The background behind the given pages (the reader's ReaderBackground);
  /// null for the theme's reader_page_bg. During a slide turn each side has
  /// its own: the page's slides away with it, uncovering the next one's.
  final Widget Function(List<int> pages)? backgroundFor;

  /// Python Page Quality: how pages are scaled to the screen.
  final PageQuality quality;

  /// Python Image Filters > De-Yellow: each page's channels stretched
  /// (autocontrast), shown only once its levels are known.
  final bool deYellow;

  /// The background behind the pages is sampled from them: the pages
  /// either side are sampled ahead too, so a turn changes the colour with
  /// the page.
  final bool sampleNeighbours;

  /// TV mode's keys (ReaderKeyboardInput.tv).
  final bool tv;

  /// Per-device behaviour; defaults to [ReaderBehaviors.standard].
  final ReaderBehaviors? behaviors;

  /// A page change goes back to fit (ReaderController.resetZoomOnTurn).
  final bool resetZoomOnTurn;

  /// Settings > Debug: a badge with the zoom level (Python zoom_label).
  final bool showZoomLevel;

  const ReaderViewport({
    super.key,
    required this.source,
    required this.index,
    required this.onIndexChanged,
    required this.onToggleChrome,
    this.onBoundary,
    this.onReadingAction,
    this.onExit,
    this.onSelect,
    this.onBack,
    this.onScreenAction,
    this.rtl = false,
    this.layout = PageLayout.single,
    this.firstPageIsCover = true,
    this.offsetSwapped = false,
    required this.colors,
    this.backgroundFor,
    this.quality = PageQuality.smooth,
    this.deYellow = false,
    this.sampleNeighbours = false,
    this.tv = false,
    this.behaviors,
    this.resetZoomOnTurn = false,
    this.showZoomLevel = false,
  });

  @override
  State<ReaderViewport> createState() => ReaderViewportState();
}

class ReaderViewportState extends State<ReaderViewport> with TickerProviderStateMixin {
  late final ReaderController controller = ReaderController(
    source: widget.source,
    index: widget.index,
    vsync: this,
    behaviors: widget.behaviors,
    rtl: widget.rtl,
  );
  final FocusNode _focus = FocusNode(debugLabel: 'reader');

  /// The mouse position over the page: zoom keys anchor here.
  Offset? _hover;

  /// The backgrounds' keys: the one beneath a slide turn takes the next
  /// key, and becomes the screen's when the turn lands (keeping its colour,
  /// with no fade). [_bgSlideTarget] is the page that turn is going to.
  int _bgKey = 0;
  int? _bgSlideTarget;

  /// Page and screen size the neighbours were last pre-decoded for.
  (int, Size, bool, bool)? _predecodedFor;

  bool get zoomed => controller.zoomed;
  int get index => controller.index;

  /// Gives the reader the keyboard again (after a popup or menu).
  void requestFocus() => _focus.requestFocus();

  @override
  void initState() {
    super.initState();
    _wire();
    controller.addListener(_changed);
  }

  /// Keeps the controller's callbacks and settings in step with the widget.
  void _wire() {
    controller
      ..onIndexChanged = widget.onIndexChanged
      ..onToggleChrome = widget.onToggleChrome
      ..onBoundary = widget.onBoundary
      ..onReadingAction = widget.onReadingAction
      ..onExit = widget.onExit
      ..onSelect = widget.onSelect
      ..onBack = widget.onBack
      ..onScreenAction = widget.onScreenAction
      ..rtl = widget.rtl
      ..resetZoomOnTurn = widget.resetZoomOnTurn
      ..tv = widget.tv
      ..source = widget.source
      ..setLayout(widget.layout, firstPageIsCover: widget.firstPageIsCover, offsetSwapped: widget.offsetSwapped);
    if (widget.behaviors != null) controller.behaviors = widget.behaviors!;
  }

  void _changed() => setState(() {});

  /// Decodes the pages of the spreads either side ahead of time, at the
  /// size they will be shown, so turning to them never shows an empty frame
  /// while decoding (nor, sampled ahead, the last page's background).
  void _predecodeNeighbours(Size vp) {
    final i = controller.index;
    final key = (i, vp, widget.sampleNeighbours, widget.deYellow);
    if (_predecodedFor == key) return;
    _predecodedFor = key;
    for (final n in controller.neighbourPages) {
      widget.source.page(n, prefetch: true).then((p) {
        if (!mounted || controller.index != i) return;
        final dpr = MediaQuery.devicePixelRatioOf(context);
        precacheImage(pageImageProvider(p, controller.landingDecodeWidth(n), dpr), context);
        // De-yellow's levels need the sample too (the page waits for them).
        if (widget.deYellow) {
          deYellowLevels(p).ignore();
        } else if (widget.sampleNeighbours) {
          pageSample(p).ignore();
        }
      }, onError: (_) {});
    }
  }

  @override
  void didUpdateWidget(ReaderViewport old) {
    super.didUpdateWidget(old);
    _wire();
    // Only a change is a jump: an unchanged index may be stale, when the
    // wiring above has just realigned to another spread.
    if (widget.index != old.index) controller.showFromParent(widget.index);
  }

  @override
  void dispose() {
    controller.removeListener(_changed);
    controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      controller.setViewport(box.biggest);
      final vp = box.biggest;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _predecodeNeighbours(vp);
      });
      return ReaderKeyboardInput(
        controller: controller,
        focusNode: _focus,
        zoomAnchor: () => _hover,
        tv: widget.tv,
        child: ReaderPointerInput(
          controller: controller,
          onHover: (p) => _hover = p,
          onPressed: _focus.requestFocus,
          child: ClipRect(
            child: ColoredBox(
              color: widget.backgroundFor == null ? widget.colors['reader_page_bg']! : Colors.transparent,
              child: Stack(children: [
                ..._pages(),
                ..._indicator(box.biggest),
                if (widget.showZoomLevel) _zoomBadge(),
              ]),
            ),
          ),
        ),
      );
    });
  }

  /// The zoom level, as Python's zoom_label: image pixels shown at this
  /// percentage, in the top right clear of the system bars.
  Widget _zoomBadge() {
    final inset = MediaQuery.paddingOf(context);
    final pad = UIConstants.s(kZoomBadgePadding);
    return Positioned(
      top: inset.top + pad,
      right: inset.right + pad,
      child: IgnorePointer(
        child: DecoratedBox(
          key: const ValueKey('zoom-level'),
          decoration: BoxDecoration(
            color: widget.colors['reader_overlay_bg'],
            borderRadius: BorderRadius.circular(UIConstants.s(kZoomBadgePadding)),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: pad, vertical: pad / 2),
            child: Text(
              zoomLevelLabel(controller.scale),
              style: TextStyle(
                color: widget.colors['reader_overlay_text'],
                fontSize: UIConstants.s(kZoomBadgeFontSize),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The page, or both pages of a spread, each in its place, on its
  /// background; while a page slides away (touch), the page it reveals lies
  /// beneath it, on its own background. Pages are keyed by index, so the
  /// revealed page keeps its image when it becomes the current one.
  List<Widget> _pages() {
    final under = controller.underlayRects;
    final shown = controller.pageRects;
    final background = widget.backgroundFor;
    // A turn landed (perhaps with the next one already starting): the
    // background that lay beneath it is now the screen's.
    final target = under.isEmpty ? null : under.first.$1;
    if (_bgSlideTarget != null && target != _bgSlideTarget && shown.any((r) => r.$1 == _bgSlideTarget)) _bgKey++;
    _bgSlideTarget = target;
    Widget backdrop(int key, List<(int, Rect)> rects, {double shift = 0}) => Positioned.fill(
          key: ValueKey(('reader-backdrop', key)),
          child: Transform.translate(
            offset: Offset(shift, 0),
            child: background!(controller.continuous ? [controller.index] : [for (final r in rects) r.$1]),
          ),
        );
    return [
        if (background != null && under.isNotEmpty) backdrop(_bgKey + 1, under),
        for (final (i, rect) in under)
          Positioned.fromRect(
            rect: rect,
            child: _PageImage(
              key: ValueKey(i),
              source: widget.source,
              index: i,
              decodeWidth: controller.landingDecodeWidth(i),
              errorColor: widget.colors['reader_overlay_text_dim']!,
              quality: widget.quality,
              deYellow: widget.deYellow,
            ),
          ),
        if (background != null) backdrop(_bgKey, shown, shift: controller.slideBackdropShift ?? 0),
        for (final (i, rect) in shown)
          Positioned.fromRect(
            rect: rect,
            child: _PageImage(
              key: ValueKey(i),
              source: widget.source,
              index: i,
              decodeWidth: controller.decodeWidthOf(i),
              errorColor: widget.colors['reader_overlay_text_dim']!,
              quality: widget.quality,
              deYellow: widget.deYellow,
            ),
          ),
      ];
  }

  List<Widget> _indicator(Size vp) {
    final p = controller.pullIndicator;
    if (p == null) return const [];
    return [
      NavIndicator(
        key: ValueKey(p.left ? 'nav-left' : 'nav-right'),
        left: p.left,
        pull: p.pull,
        threshold: p.threshold,
        viewport: vp,
      ),
    ];
  }
}

/// One page image, decoded for its on-screen width (re-decoded larger once
/// a zoom settles: the mipmap equivalent).
class _PageImage extends StatefulWidget {
  final PageSource source;
  final int index;

  /// Logical width the page is decoded for.
  final double decodeWidth;

  /// The broken-page icon's colour.
  final Color errorColor;
  final PageQuality quality;
  final bool deYellow;

  const _PageImage({
    super.key,
    required this.source,
    required this.index,
    required this.decodeWidth,
    required this.errorColor,
    required this.quality,
    required this.deYellow,
  });

  @override
  State<_PageImage> createState() => _PageImageState();
}

class _PageImageState extends State<_PageImage> {
  PageImage? _page;
  Object? _error;

  /// De-yellow's levels for the page, once known.
  ChannelLevels? _levels;

  @override
  void initState() {
    super.initState();
    _page = widget.source.peek(widget.index);
    if (_page == null) {
      widget.source
          .page(widget.index)
          .then(
            (p) {
              if (!mounted) return;
              setState(() => _page = p);
              _loadLevels();
            },
            onError: (Object e) {
              if (mounted) setState(() => _error = e);
            },
          );
    } else {
      _loadLevels();
    }
  }

  @override
  void didUpdateWidget(_PageImage old) {
    super.didUpdateWidget(old);
    if (widget.deYellow && !old.deYellow) _loadLevels();
  }

  void _loadLevels() {
    final p = _page;
    if (!widget.deYellow || p == null || _levels != null) return;
    deYellowLevels(p).then(
      (l) {
        if (mounted) setState(() => _levels = l);
      },
      // A page that cannot be sampled is shown unfiltered.
      onError: (Object _) {
        if (mounted) setState(() => _levels = ChannelLevels.identity);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = _page;
    if (_error != null) {
      return Center(child: Icon(Icons.broken_image_outlined, color: widget.errorColor, size: UIConstants.s(kBrokenPageIconSize)));
    }
    final levels = widget.deYellow ? _levels : ChannelLevels.identity;
    if (p == null || levels == null) {
      return const Center(child: SizedBox(width: 32, height: 32, child: CircularProgressIndicator(strokeWidth: 2)));
    }
    final image = Image(
      image: pageImageProvider(p, widget.decodeWidth, MediaQuery.devicePixelRatioOf(context)),
      fit: BoxFit.fill,
      // Python Fast: nearest pixel (Qt FastTransformation); Smooth: filtered.
      filterQuality: widget.quality == PageQuality.fast ? FilterQuality.none : FilterQuality.medium,
      gaplessPlayback: true,
    );
    if (!widget.deYellow) return image;
    return ColorFiltered(colorFilter: ColorFilter.matrix(levels.colorMatrix), child: image);
  }
}

/// Size of the pull-to-turn circle and its distance from the screen edge
/// when fully in (Python NavIndicator _size, _margin).
const double kNavIndicatorSize = 48;
const double kNavIndicatorMargin = 20;
const double kNavIndicatorIcon = 24;

/// The round arrow that slides in from a screen edge while pulling to turn
/// (Python components/nav_indicator.py). It is fully in, and switches to the
/// accent colour, once the pull reaches the turn threshold.
class NavIndicator extends StatelessWidget {
  /// Shown on the left edge (pulling from the left).
  final bool left;
  final double pull;
  final double threshold;
  final Size viewport;

  const NavIndicator({
    super.key,
    required this.left,
    required this.pull,
    required this.threshold,
    required this.viewport,
  });

  bool get active => pull >= threshold;

  @override
  Widget build(BuildContext context) {
    final size = UIConstants.s(kNavIndicatorSize);
    final margin = UIConstants.s(kNavIndicatorMargin);
    final progress = math.min(pull / threshold, 1.0);
    // Slides in from off-screen by up to its size plus the margin.
    final shown = progress * (size + margin);
    final scheme = Theme.of(context).colorScheme;
    final base = active ? scheme.primary : scheme.surfaceContainerHighest;
    return Positioned(
      left: left ? shown - size : viewport.width - shown,
      top: (viewport.height - size) / 2,
      width: size,
      height: size,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(shape: BoxShape.circle, color: base.withValues(alpha: progress * 0.9)),
          child: Icon(
            left ? Icons.chevron_left : Icons.chevron_right,
            size: UIConstants.s(kNavIndicatorIcon),
            // Python draws the icon unfaded, in text_primary / text_secondary.
            color: active ? scheme.onSurface : scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
