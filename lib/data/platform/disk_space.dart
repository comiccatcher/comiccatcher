// A partition's free and total space, for Settings > Maintenance: df on
// Linux and macOS, the system's own call on Windows, the device channel on
// Android and iOS (MainActivity.kt, AppDelegate.swift).

import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:flutter/services.dart';

import 'television.dart' show kDeviceChannel;

/// A partition's space, in bytes. Two paths on one partition give equal
/// figures, which is how they are told apart (no volume ids everywhere).
/// A partition's space is low below this share of its total free, but
/// never below [kLowSpaceMinBytes] (small disks) nor above
/// [kLowSpaceMaxBytes] (a big drive's 5% isn't low).
const double kLowSpaceFraction = 0.05;
const int kLowSpaceMinBytes = 1 << 30;
const int kLowSpaceMaxBytes = 10 << 30;

/// The app's own use, as a share of a low partition's free space, from
/// which it is worth a warning (half: clearing would gain at least half
/// again).
const double kAppShareOfFree = 0.5;

class DiskSpace {
  final int free;
  final int total;
  const DiskSpace({required this.free, required this.total});

  /// Less than [kLowSpaceFraction] of it free, held to between
  /// [kLowSpaceMinBytes] and [kLowSpaceMaxBytes].
  bool get low => free < (total * kLowSpaceFraction).clamp(kLowSpaceMinBytes, kLowSpaceMaxBytes);

  /// Low, and [used] (the app's own, on it) at least [kAppShareOfFree] of
  /// what is free: clearing it would make a real difference.
  bool lowFor(int used) => low && used >= free * kAppShareOfFree;

  @override
  bool operator ==(Object other) => other is DiskSpace && other.free == free && other.total == total;

  @override
  int get hashCode => Object.hash(free, total);

  @override
  String toString() => 'DiskSpace($free of $total)';
}

/// The space of the partition holding [path]; null if it can't be told
/// (a path that isn't a file system's, as an Android granted folder).
Future<DiskSpace?> diskSpaceOf(String path) async {
  try {
    if (Platform.isLinux || Platform.isMacOS) {
      final df = await Process.run('df', ['-Pk', path]);
      return df.exitCode == 0 ? parseDf(df.stdout as String) : null;
    }
    if (Platform.isWindows) return _windowsSpace(path);
    if (Platform.isAndroid || Platform.isIOS) {
      final space = await kDeviceChannel.invokeMapMethod<String, int>('diskSpace', {'path': path});
      final free = space?['free'], total = space?['total'];
      return free == null || total == null ? null : DiskSpace(free: free, total: total);
    }
  } on ProcessException {
    return null;
  } on PlatformException {
    return null;
  } on MissingPluginException {
    return null;
  }
  return null;
}

/// `df -Pk`'s answer: a header, then the partition's line (POSIX: name,
/// 1024-blocks, used, available, capacity, mounted on).
DiskSpace? parseDf(String output) {
  final lines = output.trim().split('\n');
  if (lines.length < 2) return null;
  final fields = lines.last.trim().split(RegExp(r'\s+'));
  if (fields.length < 6) return null;
  final total = int.tryParse(fields[1]), free = int.tryParse(fields[3]);
  return total == null || free == null ? null : DiskSpace(free: free * 1024, total: total * 1024);
}

typedef _GetDiskFreeSpaceExNative = Int32 Function(Pointer<Utf16>, Pointer<Uint64>, Pointer<Uint64>, Pointer<Uint64>);
typedef _GetDiskFreeSpaceEx = int Function(Pointer<Utf16>, Pointer<Uint64>, Pointer<Uint64>, Pointer<Uint64>);

/// GetDiskFreeSpaceExW: the space free to this user, and the total.
DiskSpace? _windowsSpace(String path) {
  final call = DynamicLibrary.open('kernel32.dll')
      .lookupFunction<_GetDiskFreeSpaceExNative, _GetDiskFreeSpaceEx>('GetDiskFreeSpaceExW');
  final name = path.toNativeUtf16();
  final free = calloc<Uint64>(), total = calloc<Uint64>();
  try {
    return call(name, free, total, nullptr) == 0 ? null : DiskSpace(free: free.value, total: total.value);
  } finally {
    calloc.free(name);
    calloc.free(free);
    calloc.free(total);
  }
}
