// A library comic's row as the metadata dict Python's views pass around
// (the library database's columns, by Python's names).
//
// port: ui/views/local_library.py (_on_item_context_menu: meta from the
//       database row), ui/views/local_reader.py

import 'database.dart';

/// [comic]'s fields under Python's keys, for formatLibraryMetadata.
Map<String, dynamic> libraryMetaOf(Comic comic) => {
      'title': comic.title,
      'series': comic.series,
      'issue': comic.issue,
      'writer': comic.writer,
      'penciller': comic.penciller,
      'inker': comic.inker,
      'colorist': comic.colorist,
      'letterer': comic.letterer,
      'editor': comic.editor,
      'publisher': comic.publisher,
      'month': comic.month,
      'year': comic.year,
      'summary': comic.summary,
      'web': comic.web,
      'manga': comic.manga,
      'notes': comic.notes,
      'imprint': comic.imprint,
      'genre': comic.genre,
      'page_count': comic.pageCount,
    };
