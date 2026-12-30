// An image on the clipboard (the reader's clips), by the app's own calls:
// Linux through GTK (linux/runner/my_application.cc), Windows through its
// clipboard (windows/runner/flutter_window.cpp: as a bitmap and as PNG).
// Flutter's clipboard holds text alone, and share_plus shares no files on
// Linux (nor, in practice, on Windows 10).

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'television.dart' show kDeviceChannel;

/// Whether [copyImage] works here.
bool get canCopyImage => Platform.isLinux || Platform.isWindows;

/// Puts [encoded] (a JPEG or PNG) on the clipboard as an image; false when
/// it couldn't.
Future<bool> copyImage(Uint8List encoded) async {
  // GTK reads either.
  if (Platform.isLinux) return await kDeviceChannel.invokeMethod<bool>('copyImage', encoded) ?? false;
  if (!Platform.isWindows) return false;
  // Windows' bitmap formats want the pixels, its PNG format a PNG: both
  // made here.
  final codec = await ui.instantiateImageCodec(encoded);
  final image = (await codec.getNextFrame()).image;
  codec.dispose();
  try {
    final rgba = await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    if (rgba == null || png == null) return false;
    return await kDeviceChannel.invokeMethod<bool>('copyImage', {
          'png': png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
          'width': image.width,
          'height': image.height,
          'rgba': rgba.buffer.asUint8List(rgba.offsetInBytes, rgba.lengthInBytes),
        }) ??
        false;
  } finally {
    image.dispose();
  }
}
