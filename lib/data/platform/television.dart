// Whether the app runs on a TV: Android TV, Google TV (the Chromecast with
// Google TV, the Google TV Streamer) and Fire TV report a television UI mode
// or a TV's features (MainActivity.kt). TV mode is then the automatic one.

import 'dart:io';

import 'package:flutter/services.dart';

/// The device channel (MainActivity.kt): TV detection, the interface click.
const MethodChannel kDeviceChannel = MethodChannel('comiccatcher/device');

/// True on an Android TV device; false elsewhere, or if it cannot be told.
Future<bool> isTelevision() async {
  if (!Platform.isAndroid) return false;
  try {
    return await kDeviceChannel.invokeMethod<bool>('isTelevision') ?? false;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}
