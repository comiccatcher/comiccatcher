// Whether the app runs on a TV: Android TV, Google TV (the Chromecast with
// Google TV, the Google TV Streamer) and Fire TV report a television UI mode
// or a TV's features (MainActivity.kt). TV mode is then the automatic one.

import 'dart:io';

import 'package:flutter/services.dart';

/// The device channel (MainActivity.kt): TV detection, the interface click.
const MethodChannel kDeviceChannel = MethodChannel('comiccatcher/device');

/// The name this device goes by (Android: its device name, as a Google
/// TV's settings show it, else its model; elsewhere the host name); null
/// if it cannot be told.
Future<String?> deviceName() async {
  try {
    final name = Platform.isAndroid ? await kDeviceChannel.invokeMethod<String>('deviceName') : Platform.localHostname;
    return name == null || name.trim().isEmpty ? null : name.trim();
  } on PlatformException {
    return null;
  } on MissingPluginException {
    return null;
  }
}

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
