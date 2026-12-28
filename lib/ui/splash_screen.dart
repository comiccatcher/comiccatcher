// The launch animation: the comic reeled up out of the water (made by
// tool/make_splash_gif.py), played once over the icon's teal before the
// app fades in (a tap or a key skips it); and on a tap of the About icon,
// staying until a tap or key clears it. At launch, Touch and TV modes only (phones, tablets,
// TVs): a desktop app starts straight away.
//
// A trial: the animation is a GIF for now.

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/platform/app_mode.dart';
import '../data/providers.dart';
import 'style/theme_manager.dart';

const String kSplashAsset = 'assets/splash.gif';

/// The GIF's length (tool/make_splash_gif.py: 59 frames at 50 ms, then
/// the last held 1.2 s).
const Duration kSplashLength = Duration(milliseconds: 59 * 50 + 1200);

/// The app fades in over this.
const Duration kSplashFade = Duration(milliseconds: 400);

/// The animation's largest size, as a share of the screen's shorter side.
const double kSplashScreenShare = 0.8;

/// The GIF's own size: never drawn larger.
const double kSplashMaxSize = 512;

/// The animation on the icon's teal, full screen, played from its start;
/// [onDone] when it ends (unless [untilDismissed]) or on a tap or key.
class SplashAnimation extends ConsumerStatefulWidget {
  final VoidCallback onDone;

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

  @override
  void initState() {
    super.initState();
    // The GIF plays once; the image cache would keep the last showing's
    // codec (at its last frame), so start a fresh one.
    const AssetImage(kSplashAsset).evict();
    if (!widget.untilDismissed) _timer = Timer(kSplashLength, _finish);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _focus.dispose();
    super.dispose();
  }

  void _finish() {
    _timer?.cancel();
    if (_finished) return;
    _finished = true;
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final teal = ref.watch(themeProvider).colors['splash_bg']!;
    final shortest = MediaQuery.sizeOf(context).shortestSide;
    final size = math.min(kSplashMaxSize, shortest * kSplashScreenShare);
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: (_, __) {
        _finish();
        return KeyEventResult.handled;
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _finish,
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
/// in, and out when a tap or key clears it.
Future<void> showSplashAnimation(BuildContext context) {
  return Navigator.of(context).push(PageRouteBuilder<void>(
    opaque: false,
    transitionDuration: kSplashFade,
    reverseTransitionDuration: kSplashFade,
    pageBuilder: (context, _, __) => SplashAnimation(untilDismissed: true, onDone: () => Navigator.of(context).pop()),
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

  @override
  void initState() {
    super.initState();
    // Decided once, at launch: a later change of mode does not replay it.
    _done = ref.read(appModeProvider) == AppMode.desktop;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: kSplashFade,
      child: _done
          ? widget.child
          : SplashAnimation(
              key: const ValueKey('splash'),
              onDone: () {
                if (mounted) setState(() => _done = true);
              },
            ),
    );
  }
}
