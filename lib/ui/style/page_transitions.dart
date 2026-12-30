// Page transitions: Flutter's own, except that on Android the predictive
// back transition (the page before peeks in under the back gesture) is
// kept for pages on the app's top-level navigator: the reader, mainly.
//
// A page with that transition takes Android's back gesture whenever it is
// the top page of its own navigator, covered or not: the page under the
// reader, and the hidden tab's page, are the top pages of their tabs'
// navigators, so one gesture closed them all. Pages inside the tabs get
// the transition Android shows otherwise; the gesture then comes as an
// ordinary back, which the tabs' handler (components/tab_navigator.dart)
// sends to the page shown.

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageTransitionsBuilder;
import 'package:material_ui/material_ui.dart';

class TopLevelPredictiveBack extends PageTransitionsBuilder {
  const TopLevelPredictiveBack();

  static const _predictive = PredictiveBackPageTransitionsBuilder();

  /// What the predictive transition looks like when no gesture moves it.
  static const _plain = FadeForwardsPageTransitionsBuilder();

  @override
  Duration get transitionDuration => _predictive.transitionDuration;

  @override
  Duration get reverseTransitionDuration => _predictive.reverseTransitionDuration;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final topLevel = route.navigator == Navigator.maybeOf(context, rootNavigator: true);
    return (topLevel ? _predictive : _plain).buildTransitions(route, context, animation, secondaryAnimation, child);
  }
}

/// Flutter's defaults, Android's replaced.
const PageTransitionsTheme kPageTransitionsTheme = PageTransitionsTheme(
  builders: {
    TargetPlatform.android: TopLevelPredictiveBack(),
    TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
    TargetPlatform.windows: ZoomPageTransitionsBuilder(),
    TargetPlatform.linux: ZoomPageTransitionsBuilder(),
  },
);
