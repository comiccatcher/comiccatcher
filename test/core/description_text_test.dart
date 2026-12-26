// Descriptions: HTML converted to styled runs, plain text kept, and
// Python's cut at 400 characters.

import 'package:comiccatcher_flutter/core/metadata/description_text.dart';
import 'package:flutter_test/flutter_test.dart';

String plain(List<DescriptionRun> runs) => runs.map((r) => r.text).join();

void main() {
  test('plain text: one run, line breaks kept (Python <br> for newlines)', () {
    expect(descriptionRuns('  One.\nTwo.  '), [const DescriptionRun('One.\nTwo.')]);
    expect(descriptionRuns('   '), isEmpty);
    expect(looksLikeHtml('a < b'), isFalse);
  });

  test('a comic server summary: <br/> breaks, entities decoded', () {
    final runs = descriptionRuns('cbz - 184.2 MiB<br/><br/>Cold &amp; grim.<br/>It&#8217;s here!');
    expect(plain(runs), 'cbz - 184.2 MiB\n\nCold & grim.\nIt\u2019s here!');
  });

  test('Readino manifest: heading bold, paragraphs one blank line apart', () {
    final runs = descriptionRuns('<h4>Review</h4>\n<p>The reader can hope.</p>\n<p>The political  book\n of the year.</p>');
    expect(plain(runs), 'Review\n\nThe reader can hope.\n\nThe political book of the year.');
    expect(runs.first.bold, isTrue);
    expect(runs.first.text.trim(), 'Review');
    expect(runs[1].bold, isFalse);
  });

  test('bold, italic and web links; other links plain; images and scripts dropped', () {
    final runs = descriptionRuns(
        'A <b>bold</b> and <em>new</em> <a href="https://x.org/a">site</a> <a href="javascript:x()">no</a>'
        '<img src="i.png" alt="pic"><script>evil()</script>.');
    expect(runs, [
      const DescriptionRun('A '),
      const DescriptionRun('bold', bold: true),
      const DescriptionRun(' and '),
      const DescriptionRun('new', italic: true),
      const DescriptionRun(' '),
      const DescriptionRun('site', link: 'https://x.org/a'),
      const DescriptionRun(' no.'),
    ]);
  });

  test("relative links resolve against the page (Gutenberg's other editions); without one, plain text", () {
    const html = '<p>Also as eBook <a href="/ebooks/42671.bibrec.mobile">#42671</a>.</p>';
    expect(descriptionRuns(html, baseUrl: 'https://www.gutenberg.org/ebooks/1342.opds'), [
      const DescriptionRun('Also as eBook '),
      const DescriptionRun('#42671', link: 'https://www.gutenberg.org/ebooks/42671.bibrec.mobile'),
      const DescriptionRun('.'),
    ]);
    expect(descriptionRuns(html), [const DescriptionRun('Also as eBook #42671.')]);
    // Not a web link even with a base.
    expect(descriptionRuns('<a href="mailto:a@b.c">mail</a>', baseUrl: 'https://x.org/'), [const DescriptionRun('mail')]);
  });

  test('lists: an item a line, with a bullet', () {
    expect(plain(descriptionRuns('<p>Contents:</p><ul><li>One</li><li>Two</li></ul><p>End</p>')),
        'Contents:\n\n$kListBullet' 'One\n${kListBullet}Two\n\nEnd');
  });

  test("Python's cut: 400 characters back to a space, then ...; short text as it is", () {
    final word = 'word ' * 100; // 500 characters
    final cut = truncateRuns(descriptionRuns(word));
    expect(plain(cut).endsWith('word$kDescriptionEllipsis'), isTrue);
    expect(plain(cut).length, lessThanOrEqualTo(kDescriptionTruncLimit + kDescriptionEllipsis.length));
    final short = descriptionRuns('Short.');
    expect(truncateRuns(short), same(short));
  });

  test('the cut keeps each run its style', () {
    final runs = [DescriptionRun('${'a' * 300} '), DescriptionRun('${'b ' * 100}', bold: true)];
    final cut = truncateRuns(runs);
    expect(cut.first.bold, isFalse);
    expect(cut.last.bold, isTrue);
    expect(cut.last.text.endsWith(kDescriptionEllipsis), isTrue);
  });
}
