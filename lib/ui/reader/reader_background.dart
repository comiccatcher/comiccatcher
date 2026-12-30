// What lies behind the pages: Black, White, a custom colour, or a colour
// sampled from the page(s) shown, fading to each new one in the temporal
// modes.
//
// port: ui/base_reader.py (_update_background, _apply_background_style,
//       _bg_anim)

import 'package:material_ui/material_ui.dart';

import '../../core/reader/page_background.dart';
import '../../data/reader/page_source.dart';
import 'page_sample.dart';

Color colorOf(Rgb c) => Color.fromARGB(255, c.r, c.g, c.b);
Rgb rgbOf(Color c) => (r: (c.r * 255).round(), g: (c.g * 255).round(), b: (c.b * 255).round());

class ReaderBackground extends StatefulWidget {
  final PageSource source;

  /// The pages shown (one, or a spread's two in reading order).
  final List<int> pages;

  /// The mode in effect (continuous flow has already made sampled ones black).
  final BackgroundMode mode;
  final Rgb custom;

  /// Sample the pages as de-yellow shows them (Python samples the filtered page).
  final bool deYellow;

  const ReaderBackground({
    super.key,
    required this.source,
    required this.pages,
    required this.mode,
    required this.custom,
    this.deYellow = false,
  });

  @override
  State<ReaderBackground> createState() => _ReaderBackgroundState();
}

class _ReaderBackgroundState extends State<ReaderBackground> {
  late PageBackground _bg = fixedBackground(BackgroundMode.black, widget.custom);

  /// Only the newest sample is shown.
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _update();
  }

  @override
  void didUpdateWidget(ReaderBackground old) {
    super.didUpdateWidget(old);
    if (old.mode != widget.mode ||
        old.custom != widget.custom ||
        old.deYellow != widget.deYellow ||
        old.source != widget.source ||
        !_samePages(old.pages, widget.pages)) {
      _update();
    }
  }

  static bool _samePages(List<int> a, List<int> b) => a.length == b.length && a.indexed.every((e) => b[e.$1] == e.$2);

  Future<void> _update() async {
    final generation = ++_generation;
    final mode = widget.mode;
    if (!mode.sampled) {
      setState(() => _bg = fixedBackground(mode, widget.custom));
      return;
    }
    final deYellow = widget.deYellow;
    PageBackground backgroundOf(List<RgbaImage> images) =>
        sampleBackground(mode, images.length == 1 ? images.first : RgbaImage.beside(images.first, images.last));

    // Samples already made (the pages either side are sampled ahead): the
    // colour changes in the same frame as the page, not a few frames later.
    RgbaImage? readySample(int i) {
      final page = widget.source.peek(i);
      final sample = page == null ? null : peekPageSample(page);
      if (sample == null || !deYellow) return sample;
      final levels = peekDeYellowLevels(page!);
      return levels == null ? null : sample.leveled(levels);
    }

    final ready = [for (final i in widget.pages) readySample(i)];
    if (ready.isNotEmpty && ready.every((r) => r != null)) {
      setState(() => _bg = backgroundOf(ready.cast<RgbaImage>()));
      return;
    }
    try {
      Future<RgbaImage> sampleOf(int i) async {
        final page = await widget.source.page(i);
        final sample = await pageSample(page);
        return deYellow ? sample.leveled(await deYellowLevels(page)) : sample;
      }

      // A spread's pages are decoded together.
      final images = await Future.wait([for (final i in widget.pages) sampleOf(i)]);
      if (images.isEmpty) return;
      final bg = backgroundOf(images);
      if (mounted && generation == _generation) setState(() => _bg = bg);
    } catch (_) {
      // A page that will not load keeps the last background (Python: black
      // for a missing pixmap, but the page shows its own error).
    }
  }

  @override
  Widget build(BuildContext context) {
    final bg = _bg;
    final top = bg.top, bottom = bg.bottom;
    return AnimatedContainer(
      key: const ValueKey('reader-background'),
      duration: widget.mode.animated ? kBackgroundFade : Duration.zero,
      decoration: BoxDecoration(
        color: top == null ? colorOf(bg.color) : null,
        gradient: top == null
            ? null
            : LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [colorOf(top), colorOf(bottom!)],
              ),
      ),
    );
  }
}
