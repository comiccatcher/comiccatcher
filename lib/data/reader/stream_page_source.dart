// Pages of a streamed OPDS book (an OPDS 2 / DiViNa reading order, or one
// synthesised from OPDS-PSE), fetched over the feed's HTTP client.
//
// port: ui/views/feed_reader.py (_load_page_pixmap, _do_prefetch)

import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'page_source.dart';

class StreamPageSource extends CachedPageSource {
  final Dio dio;

  /// Absolute page URLs, in reading order.
  final List<String> urls;

  StreamPageSource(this.dio, this.urls, {required super.title, super.cacheBytes});

  @override
  int get pageCount => urls.length;

  // Read-ahead is only kPrefetchAhead + kPrefetchBehind pages, so requests
  // run side by side; there is no queue to promote a page in.
  @override
  Future<Uint8List> fetchBytes(int index, {required bool prefetch}) async {
    final r = await dio.get<List<int>>(urls[index], options: Options(responseType: ResponseType.bytes));
    final data = r.data;
    if (data == null) throw StateError('Empty response for page ${index + 1}');
    return data is Uint8List ? data : Uint8List.fromList(data);
  }

  // The client belongs to the book (see StreamReaderBook), which closes it.
  @override
  Future<void> close() async {}
}
