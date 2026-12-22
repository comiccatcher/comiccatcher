// The launch animation: the comic reeled up out of the water (made by
// tool/make_splash_gif.py), played once over the icon's teal before the
// app fades in. A tap or a key skips it. Touch mode only (phones and
// tablets): a desktop app starts straight away.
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

class SplashGate extends ConsumerStatefulWidget {
  final Widget child;
  const SplashGate({super.key, required this.child});

  @override
  ConsumerState<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends ConsumerState<SplashGate> {
  bool _done = false;
  Timer? _timer;
  final FocusNode _focus = FocusNode(debugLabel: 'splash');

  @override
  void initState() {
    super.initState();
    // Decided once, at launch: a later change of mode does not replay it.
    if (ref.read(appModeProvider) != AppMode.touch) {
      _done = true;
      return;
    }
    _timer = Timer(kSplashLength, _finish);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _focus.dispose();
    super.dispose();
  }

  void _finish() {
    _timer?.cancel();
    if (mounted && !_done) setState(() => _done = true);
  }

  @override
  Widget build(BuildContext context) {
    final teal = ref.watch(themeProvider).colors['splash_bg']!;
    final shortest = MediaQuery.sizeOf(context).shortestSide;
    final size = math.min(kSplashMaxSize, shortest * kSplashScreenShare);
    return AnimatedSwitcher(
      duration: kSplashFade,
      child: _done
          ? widget.child
          : Focus(
              key: const ValueKey('splash'),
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
            ),
    );
  }
}
