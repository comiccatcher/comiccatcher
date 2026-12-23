// A comic's bytes read straight from an open file handle (a descriptor),
// as Android hands out for a document in a granted folder. Its path
// (/proc/self/fd/N) can't be opened: Android checks the real file behind
// it and refuses. Positional reads (pread) on the handle itself work, and
// leave no shared position, so a worker isolate can read concurrently.

import 'dart:ffi';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:koni_archive/koni_archive.dart';

final DynamicLibrary _libc = DynamicLibrary.process();
final int Function(int, Pointer<Uint8>, int, int) _pread = _libc
    .lookupFunction<IntPtr Function(Int32, Pointer<Uint8>, IntPtr, Int64), int Function(int, Pointer<Uint8>, int, int)>(
        'pread64');
final int Function(int, int, int) _lseek =
    _libc.lookupFunction<Int64 Function(Int32, Int64, Int32), int Function(int, int, int)>('lseek64');

/// lseek's whence for "from the end".
const int _kSeekEnd = 2;

/// The handle [fd], read positionally. Closing it only stops reads: the
/// handle is closed by whoever opened it.
final class FdByteSource implements ByteSource {
  FdByteSource(this.fd, {this.name}) : length = _lseek(fd, 0, _kSeekEnd);

  final int fd;
  @override
  final String? name;
  @override
  final int length;
  bool _closed = false;

  @override
  Future<Uint8List> read(int offset, int count) async {
    if (offset < 0 || count < 0) throw ArgumentError('read($offset, $count)');
    if (offset + count > length) throw UnexpectedEofException('read($offset, $count) past $length');
    if (_closed) throw ArchiveClosedException('read($offset, $count) after close()');
    if (count == 0) return Uint8List(0);
    final buf = malloc<Uint8>(count);
    try {
      var done = 0;
      while (done < count) {
        final n = _pread(fd, buf + done, count - done, offset + done);
        if (n <= 0) throw UnexpectedEofException('read($offset, $count): $n at ${offset + done}');
        done += n;
      }
      return Uint8List.fromList(buf.asTypedList(count));
    } finally {
      malloc.free(buf);
    }
  }

  @override
  Future<void> close() async => _closed = true;
}
