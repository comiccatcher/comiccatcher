// The launch animation: the comic reeled up out of the water (made by
// tool/make_splash_gif.py), played once over the icon's teal before the
// app fades in (a tap or a key skips it); and on a tap of the About icon,
// staying until a tap or key clears it. At launch unless turned off in
// Settings (on by default, in every mode).
//
// A trial: the animation is a GIF for now.

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/platform/app_mode.dart';
import '../data/providers.dart';
import 'style/theme_manager.dart';

const String kSplashAsset = 'assets/splash.gif';

/// The GIF's frames (tool/make_splash_gif.py), and how long its last is
/// held. The splash ends when the GIF has shown its last frame and held
/// it, however long loading it took (a timer from the start would cut
/// it short on a busy launch).
const int kSplashFrames = 60;
const Duration kSplashHold = Duration(milliseconds: 200);

/// The GIF's length (59 frames at 20 ms, then the last held).
const int _kSplashLengthMs = (kSplashFrames - 1) * 20 + 200;
const Duration kSplashLength = Duration(milliseconds: _kSplashLengthMs);

/// The splash ends by now even if the GIF never plays (it failed to load):
/// well past a slow device's load and playback.
const Duration kSplashGiveUp = Duration(seconds: 10);

/// The app fades in over this.
const Duration kSplashFade = Duration(milliseconds: 400);

/// The animation's largest size, as a share of the screen's shorter side.
const double kSplashScreenShare = 0.8;

/// The GIF's own size: never drawn larger.
const double kSplashMaxSize = 512;

/// The animation on the icon's teal, full screen, played from its start;
/// [onDone] when it ends (unless [untilDismissed]), or on a tap or key
/// (skipped: true; it goes at once, no fade).
class SplashAnimation extends ConsumerStatefulWidget {
  final void Function({required bool skipped}) onDone;

  /// Stay on the last frame until a tap or key.
  final bool untilDismissed;

  const SplashAnimation({super.key, required this.onDone, this.untilDismissed = false});

  @override
  ConsumerState<SplashAnimation> createState() => _SplashAnimationState();
}

class _SplashAnimationState extends ConsumerState<SplashAnimation> {
  Timer? _timer;
  final FocusNode _focus = FocusNode(debugLabel: 'splash');
  bool _finished = false;

  /// The GIF's frames as shown (the Image's own stream): counted to its
  /// last.
  ImageStream? _stream;
  late final ImageStreamListener _listener = ImageStreamListener(_onFrame);
  int _shown = 0;

  @override
  void initState() {
    super.initState();
    // The GIF plays once; the image cache would keep the last showing's
    // codec (at its last frame), so start a fresh one.
    const AssetImage(kSplashAsset).evict();
    if (!widget.untilDismissed) _timer = Timer(kSplashGiveUp, _finish);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.untilDismissed || _stream != null) return;
    _stream = const AssetImage(kSplashAsset).resolve(createLocalImageConfiguration(context))..addListener(_listener);
  }

  void _onFrame(ImageInfo image, bool _) {
    image.dispose();
    if (++_shown != kSplashFrames) return;
    _timer?.cancel();
    _timer = Timer(kSplashHold, _finish);
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _timer?.cancel();
    _focus.dispose();
    super.dispose();
  }

  void _finish({bool skipped = false}) {
    _timer?.cancel();
    if (_finished) return;
    _finished = true;
    widget.onDone(skipped: skipped);
  }

  void _skip() => _finish(skipped: true);

  @override
  Widget build(BuildContext context) {
    final teal = ref.watch(themeProvider).colors['splash_bg']!;
    final shortest = MediaQuery.sizeOf(context).shortestSide;
    final size = math.min(kSplashMaxSize, shortest * kSplashScreenShare);
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: (_, __) {
        _skip();
        return KeyEventResult.handled;
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _skip,
        child: ColoredBox(
          color: teal,
          child: Center(
            child: Image.asset(kSplashAsset, width: size, height: size, filterQuality: FilterQuality.medium),
          ),
        ),
      ),
    );
  }
}

/// Plays the animation over the current screen (the About icon), fading
/// in; a tap or key clears it at once.
Future<void> showSplashAnimation(BuildContext context) {
  return Navigator.of(context).push(PageRouteBuilder<void>(
    opaque: false,
    transitionDuration: kSplashFade,
    reverseTransitionDuration: Duration.zero,
    pageBuilder: (context, _, __) =>
        SplashAnimation(untilDismissed: true, onDone: ({required skipped}) => Navigator.of(context).pop()),
    transitionsBuilder: (_, animation, __, child) => FadeTransition(opacity: animation, child: child),
  ));
}

/// The app, after the animation at launch (Touch and TV modes).
class SplashGate extends ConsumerStatefulWidget {
  final Widget child;
  const SplashGate({super.key, required this.child});

  @override
  ConsumerState<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends ConsumerState<SplashGate> {
  late bool _done;

  /// Skipped by a tap or key: the app at once, no fade.
  bool _skipped = false;

  @override
  void initState() {
    super.initState();
    // Decided once, at launch: Settings > Startup Animation.
    _done = !ref.read(settingsProvider).startupAnimation;
  }

  @override
  Widget build(BuildContext context) {
    if (_skipped) return widget.child;
    return AnimatedSwitcher(
      duration: kSplashFade,
      child: _done
          ? widget.child
          : SplashAnimation(
              key: const ValueKey('splash'),
              onDone: ({required skipped}) {
                if (mounted) {
                  setState(() {
                    _done = true;
                    _skipped = skipped;
                  });
                }
              },
            ),
    );
  }
}
