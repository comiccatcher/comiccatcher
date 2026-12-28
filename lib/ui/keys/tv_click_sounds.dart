// TV mode: a click on each press of the remote's D-pad, Select and Back
// (data/platform/ui_sounds.dart). It only listens: every key still goes
// where it went. A held key clicks once, not on every repeat.

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/platform/ui_sounds.dart';
import '../../data/providers.dart';
import 'tv_focus.dart';

/// The keys that click: the D-pad, Select (Enter) and Back (Esc; the
/// remote's Back comes as a Back key before Android makes it a system
/// back, which Flutter gives to the app's navigator alone, so unheard
/// here).
final Set<LogicalKeyboardKey> kTvClickKeys = {
  LogicalKeyboardKey.arrowUp,
  LogicalKeyboardKey.arrowDown,
  LogicalKeyboardKey.arrowLeft,
  LogicalKeyboardKey.arrowRight,
  ...kTvActivateKeys,
  LogicalKeyboardKey.escape,
  LogicalKeyboardKey.goBack,
};

class TvClickSounds extends ConsumerStatefulWidget {
  final Widget child;
  const TvClickSounds({super.key, required this.child});

  @override
  ConsumerState<TvClickSounds> createState() => _TvClickSoundsState();
}

class _TvClickSoundsState extends ConsumerState<TvClickSounds> {
  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
    // Loads the click (silently), so the first press is heard.
    if (_level != UiSoundLevel.off) ref.read(uiClickProvider)(0);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  UiSoundLevel get _level => ref.read(settingsProvider).uiSounds;

  void _click() {
    final level = _level;
    if (level != UiSoundLevel.off) ref.read(uiClickProvider)(level.volume);
  }

  bool _onKey(KeyEvent e) {
    if (e is KeyDownEvent && kTvClickKeys.contains(e.logicalKey)) _click();
    return false;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
