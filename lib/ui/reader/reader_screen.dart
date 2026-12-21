// The one reader screen, for local comics and streamed OPDS books alike
// (see ReaderBook): viewport, chrome, scrubber and progress. Prototype of
// spec step 3; spreads, continuous mode, background modes and the
// adjacent-book card come next.
//
// port: ui/base_reader.py (chrome, counter, thumbnail slider, progress)

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/reader/page_source.dart';
import '../../data/reader/reader_book.dart';
import '../style/ui_constants.dart';
import 'reader_viewport.dart';

/// Progress is written this long after the page last changed.
const Duration kProgressSaveDelay = Duration(seconds: 1);

/// Width of the scrubber's page preview.
const double kScrubPreviewWidth = 110;

const Duration kChromeFade = Duration(milliseconds: 180);

class ReaderScreen extends StatefulWidget {
  final ReaderBook book;
  final bool rtl;
  const ReaderScreen({super.key, required this.book, this.rtl = false});

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  PageSource? _source;
  Object? _error;
  int _index = 0;
  bool _chrome = false;
  Timer? _saveTimer;

  /// Page under the scrubber thumb while dragging.
  int? _scrubbing;

  bool get _mobile => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  @override
  void initState() {
    super.initState();
    _applySystemUi();
    _open();
  }

  Future<void> _open() async {
    try {
      final opened = await widget.book.open();
      if (!mounted) {
        await opened.source.close();
        return;
      }
      setState(() {
        _source = opened.source;
        _index = opened.startIndex;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _saveProgress();
    _source?.close();
    widget.book.close();
    if (_mobile) SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _applySystemUi() {
    if (!_mobile) return;
    SystemChrome.setEnabledSystemUIMode(_chrome ? SystemUiMode.edgeToEdge : SystemUiMode.immersiveSticky);
  }

  void _toggleChrome() {
    setState(() => _chrome = !_chrome);
    _applySystemUi();
  }

  void _onIndexChanged(int i) {
    setState(() => _index = i);
    _saveTimer?.cancel();
    _saveTimer = Timer(kProgressSaveDelay, _saveProgress);
  }

  void _saveProgress() {
    final source = _source;
    if (source == null) return;
    widget.book.savePosition(_index, source.pageCount);
  }

  void _onBoundary(bool atEnd) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: Text(atEnd ? 'Last page' : 'First page'),
      duration: const Duration(milliseconds: 900),
      behavior: SnackBarBehavior.floating,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final source = _source;
    return Scaffold(
      backgroundColor: Colors.black,
      body: switch ((source, _error)) {
        (_, final Object e) => _Message(
            icon: Icons.error_outline,
            text: e.toString(),
            action: TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Back')),
          ),
        (null, _) => const _Message(
            icon: null,
            text: 'Opening…',
          ),
        (final PageSource s, _) => Stack(
            children: [
              Positioned.fill(
                child: ReaderViewport(
                  source: s,
                  index: _index,
                  rtl: widget.rtl,
                  onIndexChanged: _onIndexChanged,
                  onToggleChrome: _toggleChrome,
                  onBoundary: _onBoundary,
                  onExit: () => Navigator.of(context).maybePop(),
                ),
              ),
              _TopBar(visible: _chrome, title: s.title, counter: '${_index + 1} / ${s.pageCount}'),
              _Scrubber(
                visible: _chrome,
                source: s,
                index: _scrubbing ?? _index,
                rtl: widget.rtl,
                onChanged: (i) {
                  if (i != _scrubbing) HapticFeedback.selectionClick();
                  setState(() => _scrubbing = i);
                },
                onChangeEnd: (i) {
                  setState(() => _scrubbing = null);
                  _onIndexChanged(i);
                },
              ),
              if (_scrubbing != null) _ScrubPreview(source: s, index: _scrubbing!),
            ],
          ),
      },
    );
  }
}

class _Message extends StatelessWidget {
  final IconData? icon;
  final String text;
  final Widget? action;
  const _Message({required this.icon, required this.text, this.action});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(UIConstants.s(24)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon == null)
                const CircularProgressIndicator()
              else
                Icon(icon, color: Colors.white70, size: UIConstants.s(48)),
              SizedBox(height: UIConstants.s(16)),
              Text(text, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
              if (action != null) ...[SizedBox(height: UIConstants.s(8)), action!],
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final bool visible;
  final String title;
  final String counter;
  const _TopBar({required this.visible, required this.title, required this.counter});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      top: 0,
      child: IgnorePointer(
        ignoring: !visible,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: kChromeFade,
          child: Material(
            color: Colors.black.withValues(alpha: 0.75),
            child: SafeArea(
              bottom: false,
              child: Row(
                children: [
                  const BackButton(color: Colors.white),
                  Expanded(
                    child: Text(title,
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white)),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: UIConstants.s(12)),
                    child: Text(counter, style: const TextStyle(color: Colors.white70)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Scrubber extends StatelessWidget {
  final bool visible;
  final PageSource source;
  final int index;
  final bool rtl;
  final ValueChanged<int> onChanged;
  final ValueChanged<int> onChangeEnd;
  const _Scrubber({
    required this.visible,
    required this.source,
    required this.index,
    required this.rtl,
    required this.onChanged,
    required this.onChangeEnd,
  });

  @override
  Widget build(BuildContext context) {
    final last = source.pageCount - 1;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: IgnorePointer(
        ignoring: !visible,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: kChromeFade,
          child: Material(
            color: Colors.black.withValues(alpha: 0.75),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: UIConstants.s(8)),
                child: Row(
                  children: [
                    Expanded(
                      // Right-to-left books scrub right to left.
                      child: Directionality(
                        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                        child: Slider(
                          value: index.toDouble(),
                          max: last.toDouble(),
                          divisions: last > 0 ? last : null,
                          onChanged: last > 0 ? (v) => onChanged(v.round()) : null,
                          onChangeEnd: (v) => onChangeEnd(v.round()),
                        ),
                      ),
                    ),
                    Text('${index + 1} / ${source.pageCount}', style: const TextStyle(color: Colors.white70)),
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

/// The page under the scrubber thumb, floating above the scrubber.
class _ScrubPreview extends StatelessWidget {
  final PageSource source;
  final int index;
  const _ScrubPreview({required this.source, required this.index});

  @override
  Widget build(BuildContext context) {
    final width = UIConstants.s(kScrubPreviewWidth);
    return Positioned(
      left: 0,
      right: 0,
      bottom: UIConstants.s(80) + MediaQuery.paddingOf(context).bottom,
      child: IgnorePointer(
        child: Center(
          child: Container(
            width: width,
            decoration: BoxDecoration(
              color: Colors.black,
              border: Border.all(color: Colors.white54),
              borderRadius: BorderRadius.circular(UIConstants.s(4)),
            ),
            padding: EdgeInsets.all(UIConstants.s(4)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AspectRatio(
                  aspectRatio: 2 / 3,
                  child: FutureBuilder<PageImage>(
                    key: ValueKey(index),
                    future: source.page(index),
                    initialData: source.peek(index),
                    builder: (context, snap) {
                      final p = snap.data;
                      if (p == null) return const Center(child: CircularProgressIndicator(strokeWidth: 2));
                      final dpr = MediaQuery.devicePixelRatioOf(context);
                      return Image(
                        image: ResizeImage(MemoryImage(p.bytes), width: (width * dpr).round(), policy: ResizeImagePolicy.fit),
                        fit: BoxFit.contain,
                        gaplessPlayback: true,
                      );
                    },
                  ),
                ),
                SizedBox(height: UIConstants.s(4)),
                Text('${index + 1}', style: const TextStyle(color: Colors.white)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
