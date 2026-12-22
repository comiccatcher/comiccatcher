// The interface mode: which set of UIs and behaviours the app uses (bar
// sizes, cursor hiding, keyboard help, and later more). Detected from the
// platform at first, and settable by the user, e.g. desktop behaviour on a
// tablet with a keyboard and mouse.
//
// New in v2 (Python is desktop only). Behaviour choices go through this
// mode; what the platform can or cannot do (window management, system bars,
// file locations) stays a platform check.

/// An interface mode. A mode for TV (remote control, D-pad focus) would
/// join here once something behaves differently in it.
enum AppMode {
  desktop('desktop', 'Desktop'),
  touch('touch', 'Touch');

  /// The saved value.
  final String value;
  final String label;
  const AppMode(this.value, this.label);

  /// The mode saved as [value], or null (automatic, or unknown).
  static AppMode? parse(String? value) {
    for (final m in values) {
      if (m.value == value) return m;
    }
    return null;
  }
}

/// The saved value for "pick the mode from the platform".
const String kAppModeAuto = 'auto';

/// The mode a platform starts in, by Dart's Platform.operatingSystem name
/// ('web' for a browser): phones and tablets are touch, the rest desktop.
AppMode detectAppMode(String operatingSystem) => switch (operatingSystem) {
      'android' || 'ios' || 'fuchsia' => AppMode.touch,
      _ => AppMode.desktop,
    };

/// The mode in effect: the saved choice, or else the platform's.
AppMode resolveAppMode(String? saved, String operatingSystem) =>
    AppMode.parse(saved) ?? detectAppMode(operatingSystem);
