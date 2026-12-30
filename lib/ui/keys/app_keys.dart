// The app-wide keys, above every page (MaterialApp.builder), so they work
// wherever the keyboard focus is, as Python's application event filter.
// A page that handles a key itself (the reader: F, H...) does so first.
//
// port: ui/app_layout.py (eventFilter: Ctrl+F / L / Q, F11 / F, H / Ctrl+H,
//       F5, Esc)

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

import '../../l10n/l10n.dart';
import '../../data/providers.dart';
import '../components/help_popover.dart';
import '../screens/app_shell.dart' show navIndexProvider;
import '../style/theme_manager.dart';
import '../window_title.dart' show kCatalogsSection, kLibrarySection;
import 'typing.dart';
import 'view_help.dart';

class FullscreenIntent extends Intent {
  const FullscreenIntent();
}

class QuitIntent extends Intent {
  const QuitIntent();
}

class SwitchTabIntent extends Intent {
  final int tabIndex;
  const SwitchTabIntent(this.tabIndex);
}

/// F5: the view on screen reloads (ViewHelp.onRefresh).
class RefreshIntent extends Intent {
  const RefreshIntent();
}

/// Esc: the view on screen goes back (ViewHelp.onBack).
class BackIntent extends Intent {
  const BackIntent();
}

class ShowHelpIntent extends Intent {
  const ShowHelpIntent();
}

/// Whether this platform has a desktop window (full screen, quit).
bool get hasDesktopWindow => Platform.isLinux || Platform.isWindows || Platform.isMacOS;

/// Python's global keys. Plain letters (F, H) stand aside while typing.
const Map<ShortcutActivator, Intent> kAppShortcuts = {
  SingleActivator(LogicalKeyboardKey.f11): FullscreenIntent(),
  SingleActivator(LogicalKeyboardKey.keyF): FullscreenIntent(),
  SingleActivator(LogicalKeyboardKey.keyQ, control: true): QuitIntent(),
  SingleActivator(LogicalKeyboardKey.keyL, control: true): SwitchTabIntent(kLibrarySection),
  SingleActivator(LogicalKeyboardKey.keyF, control: true): SwitchTabIntent(kCatalogsSection),
  SingleActivator(LogicalKeyboardKey.f5): RefreshIntent(),
  SingleActivator(LogicalKeyboardKey.escape): BackIntent(),
  SingleActivator(LogicalKeyboardKey.keyH): ShowHelpIntent(),
  SingleActivator(LogicalKeyboardKey.keyH, control: true): ShowHelpIntent(),
};

class AppKeys extends ConsumerStatefulWidget {
  /// The app's navigator: the shell's keys act only while the shell is
  /// its top page (not under the reader or a dialog).
  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  const AppKeys({super.key, required this.navigatorKey, required this.child});

  @override
  ConsumerState<AppKeys> createState() => _AppKeysState();
}

class _AppKeysState extends ConsumerState<AppKeys> {
  bool get _shellOnTop => !(widget.navigatorKey.currentState?.canPop() ?? true);

  /// Python toggle_help_popover: the view on screen's help, then the
  /// common keys, centred over the app; any key or click closes it.
  void _showHelp() {
    final navigator = widget.navigatorKey.currentState;
    if (navigator == null) return;
    final view = ViewHelp.current();
    final colors = ref.read(themeProvider).colors;
    navigator.push(PageRouteBuilder<void>(
      opaque: false,
      // A popover, shown and closed at once (Python), not a page sliding in.
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
      pageBuilder: (context, _, __) => HelpPopover(
        // Python's title when a view names none.
        title: view?.title ?? context.l10n.helpDefaultTitle,
        sections: [...?view?.sections, ...commonHelpSections(context.l10n, windowed: hasDesktopWindow)],
        colors: colors,
        onClose: () => Navigator.of(context).pop(),
      ),
    ));
  }

  void _switchTab(int index) {
    ref.read(navIndexProvider.notifier).state = index;
    ref.read(settingsProvider.notifier).setLastNavIndex(index);
  }

  @override
  Widget build(BuildContext context) {
    return Shortcuts(
      shortcuts: kAppShortcuts,
      child: Actions(
        actions: {
          FullscreenIntent: NotWhileTypingAction<FullscreenIntent>(onInvoke: (_) async {
            if (hasDesktopWindow) await windowManager.setFullScreen(!await windowManager.isFullScreen());
            return null;
          }),
          QuitIntent: CallbackAction<QuitIntent>(onInvoke: (_) => exit(0)),
          SwitchTabIntent: _ShellAction<SwitchTabIntent>(this, (i) => _switchTab(i.tabIndex)),
          RefreshIntent: _ShellAction<RefreshIntent>(this, (_) => ViewHelp.current()?.onRefresh?.call()),
          BackIntent: _BackAction(),
          ShowHelpIntent: _ShellAction<ShowHelpIntent>(this, (_) => _showHelp(), notWhileTyping: true),
        },
        child: widget.child,
      ),
    );
  }
}

/// Esc: the view on screen goes back, a page pushed over the shell too
/// (its ViewHelp). Off where that view has no Back, or none is on screen
/// (a dialog on top: Esc then closes it).
class _BackAction extends Action<BackIntent> {
  @override
  bool isEnabled(BackIntent intent) => ViewHelp.current()?.onBack != null;

  @override
  Object? invoke(BackIntent intent) {
    ViewHelp.current()?.onBack?.call();
    return null;
  }
}

/// An action for the shell's pages: off while another page is on top, and
/// (plain letters) while typing, so the key goes on.
class _ShellAction<T extends Intent> extends CallbackAction<T> {
  final _AppKeysState _keys;
  final bool notWhileTyping;

  _ShellAction(this._keys, void Function(T) onInvoke, {this.notWhileTyping = false})
      : super(onInvoke: (i) {
          onInvoke(i);
          return null;
        });

  @override
  bool isEnabled(T intent) => _keys._shellOnTop && !(notWhileTyping && typingInTextField && !_controlHeld);

  /// Ctrl+H is no typed letter: it works in a text field too (Python).
  static bool get _controlHeld => HardwareKeyboard.instance.isControlPressed;
}
