// A cover loaded through CoverCache, fitted inside its box.
//
// port: ui/components/base_card_delegate.py (draw_cover_pixmap: aspect fit,
//       centred, small images enlarged at most 2x), api/image_manager.py
//       (THUMBNAIL_SIZE 400, high-quality downscale)
//
// Covers are decoded at twice their on-screen pixel size (capped) and drawn
// with mipmapped filtering. Decoding straight to the final size uses a
// cheap resampler and looks grainy.
//
// The request is held only while the widget is mounted: a card that
// scrolls away releases it, which cancels the download if nobody else
// wants it.

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../data/images/cover_cache.dart';

/// Decode at this multiple of the on-screen size, then filter down.
const double kCoverDecodeOversample = 2.0;

/// Python THUMBNAIL_SIZE: the largest decode width per logical pixel ratio.
const double kCoverMaxDecodeLogical = 400;

/// Images narrower than this are treated as icons (Python: pw < 64).
const int kSmallImageWidth = 64;

/// Icons are enlarged at most this much (Python: min(scale, 2.0)).
const double kSmallImageMaxScale = 2.0;

class CoverImage extends StatefulWidget {
  final String? url;
  final CoverCache cache;

  /// Logical width of the box the cover is shown in.
  final double displayWidth;
  final Widget placeholder;

  const CoverImage({
    super.key,
    required this.url,
    required this.cache,
    required this.displayWidth,
    this.placeholder = const SizedBox.shrink(),
  });

  @override
  State<CoverImage> createState() => _CoverImageState();
}

class _CoverImageState extends State<CoverImage> {
  CoverRequest? _request;
  Uint8List? _bytes;
  ImageStream? _stream;
  ImageStreamListener? _listener;
  ImageInfo? _info;
  bool _failed = false;
  int? _decodeWidth;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(CoverImage old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url || !identical(old.cache, widget.cache)) {
      _reset();
      _start();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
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
      if (b == null) {
        setState(() => _failed = true);
        return;
      }
      _bytes = b;
      _resolve();
    });
  }

  /// Decodes [_bytes] at the size this widget needs.
  void _resolve() {
    final bytes = _bytes;
    if (bytes == null || !mounted) return;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final width = math.min(widget.displayWidth * kCoverDecodeOversample, kCoverMaxDecodeLogical) * dpr;
    final decodeWidth = width.round();
    if (decodeWidth == _decodeWidth && _stream != null) return;
    _decodeWidth = decodeWidth;

    final provider = ResizeImage(MemoryImage(bytes), width: decodeWidth, policy: ResizeImagePolicy.fit);
    final stream = provider.resolve(createLocalImageConfiguration(context));
    if (stream.key == _stream?.key) return;
    _unlisten();
    _listener = ImageStreamListener(
      (info, _) {
        if (!mounted) {
          info.dispose();
          return;
        }
        setState(() {
          _info?.dispose();
          _info = info;
        });
      },
      onError: (error, stack) {
        if (mounted) setState(() => _failed = true);
      },
    );
    _stream = stream..addListener(_listener!);
  }

  void _unlisten() {
    if (_stream != null && _listener != null) _stream!.removeListener(_listener!);
    _stream = null;
    _listener = null;
  }

  void _reset() {
    _request?.release();
    _request = null;
    _unlisten();
    _info?.dispose();
    _info = null;
    _bytes = null;
    _failed = false;
    _decodeWidth = null;
  }

  @override
  void dispose() {
    _reset();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final info = _info;
    if (info == null || _failed) return widget.placeholder;
    final image = info.image;
    return LayoutBuilder(builder: (context, box) {
      // Aspect fit in logical pixels; the decoded size stands in for the
      // original's proportions (decoding never enlarges).
      final w = image.width / info.scale;
      final h = image.height / info.scale;
      var scale = math.min(box.maxWidth / w, box.maxHeight / h);
      if (image.width < kSmallImageWidth) scale = math.min(scale, kSmallImageMaxScale);
      return Center(
        child: SizedBox(
          width: w * scale,
          height: h * scale,
          child: RawImage(image: image, fit: BoxFit.fill, filterQuality: FilterQuality.medium),
        ),
      );
    });
  }
}

/// A cover from a file (the library's cover cache), decoded at the size
/// [CoverImage] decodes at, aspect-fit and centred (Python
/// draw_cover_pixmap); [placeholder] until it shows, or if it fails.
class FileCoverImage extends StatelessWidget {
  final File file;

  /// Logical width of the box the cover is shown in.
  final double displayWidth;
  final Widget placeholder;

  const FileCoverImage({super.key, required this.file, required this.displayWidth, required this.placeholder});

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final width = (math.min(displayWidth * kCoverDecodeOversample, kCoverMaxDecodeLogical) * dpr).round();
    return Image(
      image: ResizeImage(FileImage(file), width: width, policy: ResizeImagePolicy.fit),
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      frameBuilder: (context, child, frame, sync) => frame == null && !sync ? placeholder : child,
      errorBuilder: (context, error, stack) => placeholder,
    );
  }
}
