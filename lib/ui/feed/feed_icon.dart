// A catalog's icon at a given size: the server's icon (see
// data/feed/feed_icon_discovery.dart), fitted in a square and kept in
// proportion, or the generic "feeds" icon when there is none or it cannot
// be loaded.
//
// port: Python's icon displays (feed_list.py 48 px, feed_management.py
//       32 px, app_layout.update_header 24 px, feed_browser LoadingOverlay
//       256 px, base_card_delegate folder branding), which all scale the
//       cached icon with KeepAspectRatio and SmoothTransformation.
//
// The image comes from the catalog icon store (data/images/
// feed_icon_store.dart): showing it never goes to the network. An icon
// not stored yet shows the generic one until a visit, Test Connection or
// a save stores it.

import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/images/feed_icon_store.dart';
import '../../data/images/image_providers.dart';
import '../../data/local/database.dart';
import '../components/app_icon.dart';
import '../style/theme_manager.dart';

/// Decode at this multiple of the on-screen size, then filter down
/// (as covers do; decoding straight to size looks grainy).
const double kFeedIconOversample = 2.0;

/// The icon of [feed], [size] logical pixels square.
class FeedIcon extends ConsumerWidget {
  final Feed feed;
  final double size;

  /// Theme key for the generic icon's colour (Python get_icon default).
  final String fallbackColorKey;

  const FeedIcon({super.key, required this.feed, required this.size, this.fallbackColorKey = 'content_primary'});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = ref.watch(themeProvider).colors;
    return FeedIconImage(url: feed.iconUrl, size: size, fallbackColor: colors[fallbackColorKey]!);
  }
}

/// The stored icon at [url], [size] square; the generic "feeds" icon in
/// [fallbackColor] when [url] is empty, not stored, or does not decode.
class FeedIconImage extends ConsumerStatefulWidget {
  final String? url;
  final double size;
  final Color fallbackColor;

  const FeedIconImage({super.key, required this.url, required this.size, required this.fallbackColor});

  @override
  ConsumerState<FeedIconImage> createState() => _FeedIconImageState();
}

class _FeedIconImageState extends ConsumerState<FeedIconImage> {
  late final FeedIconStore _store;
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _store = ref.read(feedIconStoreProvider)..addListener(_onStored);
    _load();
  }

  @override
  void didUpdateWidget(FeedIconImage old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) {
      _bytes = null;
      _load();
    }
  }

  @override
  void dispose() {
    _store.removeListener(_onStored);
    super.dispose();
  }

  // An icon stored after this was shown (a visit fetched it, say).
  void _onStored() {
    if (_bytes == null && mounted) setState(_load);
  }

  void _load() {
    final url = widget.url;
    if (url == null || url.isEmpty) return;
    final hit = _store.peek(url);
    if (hit != null) {
      _bytes = hit;
      return;
    }
    _store.read(url).then((b) {
      if (!mounted || widget.url != url || b == null) return;
      setState(() => _bytes = b);
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final fallback = AppIcon('feeds', size: size, color: widget.fallbackColor);
    final bytes = _bytes;
    if (bytes == null) return SizedBox.square(dimension: size, child: fallback);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final decode = (size * kFeedIconOversample * dpr).round();
    return SizedBox.square(
      dimension: size,
      child: Image(
        image: ResizeImage(MemoryImage(bytes), width: decode, height: decode, policy: ResizeImagePolicy.fit),
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        gaplessPlayback: true,
        // An icon that does not decode (an .ico Flutter cannot read, say)
        // falls back like a missing one.
        errorBuilder: (context, error, stack) => fallback,
      ),
    );
  }
}
