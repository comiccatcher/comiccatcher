// TV mode's interface sounds: a click on each press of the remote (as many
// TV apps do). Played by Android (MainActivity.kt) at the level set; on
// other platforms nothing plays. A click also sends a moment of audio over
// HDMI, which keeps awake a receiver that goes to standby when it hears
// none (the Imperceptible level is for that alone).

import 'dart:io';

import 'package:flutter/services.dart';

import 'television.dart';

/// The levels, by setting value; [volume] from 0 to 1.
enum UiSoundLevel {
  off('off', 0),
  imperceptible('imperceptible', 0.002),
  quiet('quiet', 0.15),
  normal('normal', 0.6);

  final String value;
  final double volume;
  const UiSoundLevel(this.value, this.volume);

  static UiSoundLevel parse(String? value) =>
      values.where((l) => l.value == value).firstOrNull ?? kDefaultUiSoundLevel;
}

const UiSoundLevel kDefaultUiSoundLevel = UiSoundLevel.quiet;

/// Plays the click at [volume] (0: loads it, silently). Android only.
Future<void> playUiClick(double volume) async {
  if (!Platform.isAndroid) return;
  try {
    await kDeviceChannel.invokeMethod<void>('click', {'volume': volume});
  } on PlatformException {
    // No sound is no harm.
  } on MissingPluginException {
    // As above.
  }
}
