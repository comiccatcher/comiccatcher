// Where the library keeps a comic's cover thumbnail.

import 'package:path/path.dart' as p;

import 'app_data.dart';

/// The cover thumbnail of the comic at [filePath], in the app's folder
/// [dataDir] (appDataDir): `covers/<hash>.jpg`. The scanner writes it; the
/// library, detail page and reader read it.
String localCoverPath(String dataDir, String filePath) {
  var hash = 0;
  for (var i = 0; i < filePath.length; i++) {
    hash = 31 * hash + filePath.codeUnitAt(i);
  }
  return p.join(dataDir, kLocalCoversFolder, '${hash.abs()}.jpg');
}
