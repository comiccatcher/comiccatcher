// A cover loaded through CoverCache, fitted to its box: a portrait cover
// fills the box's height (its sides trimmed if it is wider than the box),
// a landscape one the box's width; centred. Not Python's, which fits the
// whole cover inside a wider box (draw_cover_pixmap); the boxes are
// narrower here, near a comic's shape, so cards take less width.
//
// port: ui/components/base_card_delegate.py (draw_cover_pixmap: small
//       images enlarged at most 2x), api/image_manager.py (THUMBNAIL_SIZE
//       400, high-quality downscale)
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

import 'package:material_ui/material_ui.dart';
import 'package:logging/logging.dart';

import '../../data/images/cover_cache.dart';

/// Decode at this multiple of the on-screen size, then filter down.
const double kCoverDecodeOversample = 2.0;

/// Python THUMBNAIL_SIZE: the largest decode width per logical pixel ratio.
const double kCoverMaxDecodeLogical = 400;

/// Images narrower than this are treated as icons (Python: pw < 64).
const int kSmallImageWidth = 64;

final Logger _log = Logger('comiccatcher.net.covers');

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
    // A cover already in memory (from _start), or the box's new width: no
    // download will come to decode it, so decode now.
    _resolve();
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
        _log.warning('Cover decode failed: $error');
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
    return FittedCover(info: info);
  }
}

/// The size a cover of [image] (logical pixels; the decoded size stands in
/// for the original's proportions, as decoding never enlarges) is drawn at
/// in [box]: portrait fills the height, landscape the width; an icon-sized
/// image is enlarged at most [kSmallImageMaxScale].
Size coverFitSize(Size image, Size box, {bool small = false}) {
  final portrait = image.height >= image.width;
  var scale = portrait ? box.height / image.height : box.width / image.width;
  if (small) scale = math.min(scale, kSmallImageMaxScale);
  return image * scale;
}

/// A decoded cover drawn at [coverFitSize], centred, anything past the box
/// (a wide portrait cover's sides) trimmed.
class FittedCover extends StatelessWidget {
  final ImageInfo info;

  const FittedCover({super.key, required this.info});

  @override
  Widget build(BuildContext context) {
    final image = info.image;
    return LayoutBuilder(builder: (context, box) {
      final size = coverFitSize(
        Size(image.width / info.scale, image.height / info.scale),
        box.biggest,
        small: image.width < kSmallImageWidth,
      );
      // Exactly that size, smaller than the box (landscape) or bigger
      // (a wide portrait cover's sides), centred.
      return ClipRect(
        child: OverflowBox(
          minWidth: size.width,
          maxWidth: size.width,
          minHeight: size.height,
          maxHeight: size.height,
          child: SizedBox.fromSize(
            size: size,
            child: RawImage(image: image, fit: BoxFit.fill, filterQuality: FilterQuality.medium),
          ),
        ),
      );
    });
  }
}

/// A cover from a file (the library's cover cache), decoded at the size
/// [CoverImage] decodes at and fitted as it is ([FittedCover]);
/// [placeholder] until it shows, or if it fails.
class FileCoverImage extends StatefulWidget {
  final File file;

  /// Logical width of the box the cover is shown in.
  final double displayWidth;
  final Widget placeholder;

  const FileCoverImage({super.key, required this.file, required this.displayWidth, required this.placeholder});

  @override
  State<FileCoverImage> createState() => _FileCoverImageState();
}

class _FileCoverImageState extends State<FileCoverImage> {
  ImageStream? _stream;
  ImageStreamListener? _listener;
  ImageInfo? _info;
  bool _failed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(FileCoverImage old) {
    super.didUpdateWidget(old);
    if (old.file.path != widget.file.path || old.displayWidth != widget.displayWidth) _resolve();
  }

  void _resolve() {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final width = (math.min(widget.displayWidth * kCoverDecodeOversample, kCoverMaxDecodeLogical) * dpr).round();
    final stream = ResizeImage(FileImage(widget.file), width: width, policy: ResizeImagePolicy.fit)
        .resolve(createLocalImageConfiguration(context));
    if (stream.key == _stream?.key) return;
    _unlisten();
    _failed = false;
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

  @override
  void dispose() {
    _unlisten();
    _info?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final info = _info;
    if (info == null || _failed) return widget.placeholder;
    return FittedCover(info: info);
  }
}
