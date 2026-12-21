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
// The image comes through the catalog's cover cache, so it is fetched
// with the catalog's credentials, kept on disk, and loaded wherever it is
// first shown. (Python only loads it into memory from some screens, so
// the header and folder cards could show the generic icon until then.)

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/images/cover_cache.dart';
import '../../data/images/image_providers.dart';
import '../../data/local/database.dart';
import '../../data/opds/opds_http.dart';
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
    return FeedIconImage(
      url: feed.iconUrl,
      cache: ref.watch(coverCacheProvider(FeedAuth.fromFeed(feed))),
      size: size,
      fallbackColor: colors[fallbackColorKey]!,
    );
  }
}

/// The icon at [url] loaded through [cache], [size] square; the generic
/// "feeds" icon in [fallbackColor] when [url] is empty or fails.
class FeedIconImage extends StatefulWidget {
  final String? url;
  final CoverCache cache;
  final double size;
  final Color fallbackColor;

  const FeedIconImage({
    super.key,
    required this.url,
    required this.cache,
    required this.size,
    required this.fallbackColor,
  });

  @override
  State<FeedIconImage> createState() => _FeedIconImageState();
}

class _FeedIconImageState extends State<FeedIconImage> {
  CoverRequest? _request;
  Uint8List? _bytes;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(FeedIconImage old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url || !identical(old.cache, widget.cache)) {
      _stop();
      _start();
    }
  }

  void _start() {
    final url = widget.url;
    if (url == null || url.isEmpty) return;
    final hit = widget.cache.peek(url);
    if (hit != null) {
      _bytes = hit;
      return;
    }
    final req = widget.cache.request(url);
    _request = req;
    req.bytes.then((b) {
      if (!mounted || !identical(_request, req)) return;
      setState(() {
        _bytes = b;
        _failed = b == null;
      });
    });
  }

  void _stop() {
    _request?.release();
    _request = null;
    _bytes = null;
    _failed = false;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final fallback = AppIcon('feeds', size: size, color: widget.fallbackColor);
    final bytes = _bytes;
    if (bytes == null || _failed) return SizedBox.square(dimension: size, child: fallback);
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
