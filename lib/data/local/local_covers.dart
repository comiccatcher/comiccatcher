// Where the library keeps a comic's cover thumbnail.

import 'package:path/path.dart' as p;

/// The cover thumbnail of the comic at [filePath], under the app's
/// documents folder [docsDir]: `comiccatcher/covers/<hash>.jpg`. The scanner
/// writes it; the library, detail page and reader read it.
String localCoverPath(String docsDir, String filePath) {
  var hash = 0;
  for (var i = 0; i < filePath.length; i++) {
    hash = 31 * hash + filePath.codeUnitAt(i);
  }
  return p.join(docsDir, 'comiccatcher', 'covers', '${hash.abs()}.jpg');
}
