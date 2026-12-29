// An image on the clipboard (the reader's clips): Linux only, by the app's
// own call into GTK (linux/runner/my_application.cc); Flutter's clipboard
// holds text alone, and share_plus doesn't share files on Linux.

import 'dart:io';
import 'dart:typed_data';

import 'television.dart' show kDeviceChannel;

/// Whether [copyImage] works here.
bool get canCopyImage => Platform.isLinux;

/// Puts [png] on the clipboard as an image; false when it couldn't.
Future<bool> copyImage(Uint8List png) async {
  if (!canCopyImage) return false;
  return await kDeviceChannel.invokeMethod<bool>('copyImage', png) ?? false;
}
