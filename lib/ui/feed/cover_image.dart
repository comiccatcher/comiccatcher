// A cover loaded through CoverCache, decoded at its display size.
//
// The request is held only while the widget is mounted: a card that
// scrolls away releases it, which cancels the download if nobody else
// wants it.

import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../data/images/cover_cache.dart';

class CoverImage extends StatefulWidget {
  final String? url;
  final CoverCache cache;

  /// Logical size the image is shown at; it is decoded at this width times
  /// the device pixel ratio.
  final double displayWidth;
  final BoxFit fit;
  final Widget placeholder;

  const CoverImage({
    super.key,
    required this.url,
    required this.cache,
    required this.displayWidth,
    this.fit = BoxFit.cover,
    this.placeholder = const SizedBox.shrink(),
  });

  @override
  State<CoverImage> createState() => _CoverImageState();
}

class _CoverImageState extends State<CoverImage> {
  CoverRequest? _request;
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(CoverImage old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url || !identical(old.cache, widget.cache)) {
      _request?.release();
      _request = null;
      _bytes = null;
      _start();
    }
  }

  void _start() {
    final url = widget.url;
    if (url == null || url.isEmpty) return;
    _bytes = widget.cache.peek(url);
    if (_bytes != null) return;
    final req = widget.cache.request(url);
    _request = req;
    req.bytes.then((b) {
      if (!mounted || !identical(_request, req) || b == null) return;
      setState(() => _bytes = b);
    });
  }

  @override
  void dispose() {
    _request?.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    if (bytes == null) return widget.placeholder;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return Image.memory(
      bytes,
      cacheWidth: (widget.displayWidth * dpr).round(),
      fit: widget.fit,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      errorBuilder: (context, error, stack) => widget.placeholder,
    );
  }
}
