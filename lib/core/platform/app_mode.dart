// The interface mode: which set of UIs and behaviours the app uses (bar
// sizes, cursor hiding, keyboard help, and later more). Detected from the
// platform at first, and settable by the user, e.g. desktop behaviour on a
// tablet with a keyboard and mouse.
//
// New in v2 (Python is desktop only). Behaviour choices go through this
// mode; what the platform can or cannot do (window management, system bars,
// file locations) stays a platform check.

/// An interface mode. TV is read from the sofa with a remote (D-pad,
/// Select, Back) or a game controller mapped to the arrows, Enter and Esc:
/// otherwise like Desktop (no pull to refresh, the side rail), with Touch's
/// larger reader bars, the launch animation, and the path bar off (Back
/// goes back).
enum AppMode {
  desktop('desktop', 'Desktop'),
  touch('touch', 'Touch'),
  tv('tv', 'TV');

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
/// ('web' for a browser): a TV (Android TV, Google TV, Fire TV) is TV,
/// phones and tablets touch, the rest desktop.
AppMode detectAppMode(String operatingSystem, {bool television = false}) => switch (operatingSystem) {
      _ when television => AppMode.tv,
      'android' || 'ios' || 'fuchsia' => AppMode.touch,
      _ => AppMode.desktop,
    };

/// The mode in effect: one given at launch, else the saved choice, else
/// the platform's.
AppMode resolveAppMode(String? saved, String operatingSystem, {AppMode? launch, bool television = false}) =>
    launch ?? AppMode.parse(saved) ?? detectAppMode(operatingSystem, television: television);

/// The command-line option that sets the mode for one launch (not saved),
/// e.g. TV for an app started from Steam on a TV: --mode=tv.
const String kModeOption = '--mode=';

/// The mode [args] ask for, or null (none, or not a mode).
AppMode? appModeFromArgs(List<String> args) {
  for (final arg in args) {
    if (arg.startsWith(kModeOption)) return AppMode.parse(arg.substring(kModeOption.length));
  }
  return null;
}
