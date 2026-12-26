import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:comiccatcher_flutter/data/local/comicbox.dart';
import 'library_scanner_test.dart' show createMockCbz, kMockComicInfo;

void main() {
  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('comicbox_test');
  });

  tearDown(() {
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  group('Comicbox Unit Tests', () {
    test('toDict() correctly parses ComicInfo.xml and structures credits', () async {
      final cbzPath = p.join(tempDir.path, 'Swamp Thing #57.cbz');
      createMockCbz(cbzPath, xmlContent: kMockComicInfo);

      final cb = Comicbox(cbzPath);
      final rawMeta = await cb.toDict();

      expect(rawMeta['_comicbox_status'], equals(kComicboxStatusOk));
      expect(rawMeta['page_count'], equals(2));

      final inner = rawMeta['comicbox'] as Map<String, dynamic>;
      expect(inner['title'], equals('Swamp Thing #57'));
      expect(inner['series']['name'], equals('Swamp Thing'));
      expect(inner['issue']['number'], equals('57'));
      expect(inner['volume'], equals('2'));
      expect(inner['date']['year'], equals('1987'));
      expect(inner['date']['month'], equals('2'));
      expect(inner['publisher']['name'], equals('DC Comics'));

      final credits = inner['credits'] as Map<String, dynamic>;
      expect(credits['Alan Moore']['roles']['Writer'], isNotNull);
      expect(credits['Rick Veitch']['roles']['Penciller'], isNotNull);
      expect(credits['Rick Veitch']['roles']['CoverArtist'], isNotNull);
      expect(credits['Alfredo Alcala']['roles']['Inker'], isNotNull);
    });

    test('toDict() fallback filename parsing works', () async {
      final cbzPath = p.join(tempDir.path, 'Swamp Thing #57 (1987).cbz');
      createMockCbz(cbzPath); // No XML

      final cb = Comicbox(cbzPath);
      final rawMeta = await cb.toDict();

      expect(rawMeta['_comicbox_status'], equals(kComicboxStatusOk));
      final inner = rawMeta['comicbox'] as Map<String, dynamic>;
      expect(inner['title'], equals('Swamp Thing #57 (1987)'));
      expect(inner['series']['name'], equals('Swamp Thing'));
      expect(inner['issue']['number'], equals('57'));
      expect(inner['date']['year'], equals('1987'));
    });

    test("a PDF's info: title, writers, genres and tags; the file name fills the rest", () {
      final meta = Comicbox('Traveling to Mars #005 (2023).pdf').dictFrom(const ComicReadout(
        pageCount: 36,
        pdfInfo: {'Title': 'Traveling to Mars #5', 'Author': 'Mark Russell; Roberto Meli', 'Subject': 'One, Two', 'Keywords': 'a,b'},
      ));
      final inner = meta['comicbox'] as Map<String, dynamic>;
      expect(inner['title'], 'Traveling to Mars #5');
      expect((inner['credits'] as Map).keys, ['Mark Russell', 'Roberto Meli']);
      expect(inner['credits']['Roberto Meli']['roles'], contains(kRoleWriter));
      expect(inner['genres'], ['One', 'Two']);
      expect(inner['tags'], ['a', 'b']);
      expect(inner['series'], {'name': 'Traveling to Mars'}, reason: 'from the file name');
      expect(inner['issue'], {'number': '005'});
      expect(inner['date'], {'year': '2023'});
    });

    test('ComicInfo.xml wins over the PDF info; credits from both', () {
      final meta = Comicbox('x.pdf').dictFrom(ComicReadout(
        pageCount: 1,
        comicInfoXml: kMockComicInfo,
        pdfInfo: const {'Title': 'PDF title', 'Author': 'Someone Else', 'Subject': 'PDF genre'},
      ));
      final inner = meta['comicbox'] as Map<String, dynamic>;
      expect(inner['title'], 'Swamp Thing #57');
      expect((inner['credits'] as Map).keys, containsAll(['Alan Moore', 'Someone Else']));
    });

    test('the file name fills only what ComicInfo lacks', () {
      const xml = '<ComicInfo><Series>Tagged Series</Series></ComicInfo>';
      final meta = Comicbox('Other Name #12 (1999).cbz').dictFrom(const ComicReadout(pageCount: 1, comicInfoXml: xml));
      final inner = meta['comicbox'] as Map<String, dynamic>;
      expect(inner['series'], {'name': 'Tagged Series'});
      expect(inner['issue'], {'number': '12'});
      expect(inner['date'], {'year': '1999'});
      expect(inner['title'], isNull, reason: 'a series is a name: no title from the file');
    });

    // The fields we show, as comicbox reads them (checked with comicbox 4.8.7).
    const metronXml = '''<?xml version="1.0" encoding="UTF-8"?>
<MetronInfo>
  <Publisher id="1"><Name>Marvel</Name><Imprint id="2">Marvel Knights</Imprint></Publisher>
  <Series id="3" lang="en"><Name>Daredevil</Name><Volume>2</Volume><StartYear>1998</StartYear></Series>
  <Number>1</Number>
  <Stories><Story>Guardian Devil, Part 1</Story><Story>Backup Tale</Story></Stories>
  <Summary>Matt Murdock finds a baby.</Summary>
  <Notes>Scanned for test</Notes>
  <CoverDate>1998-11-01</CoverDate>
  <StoreDate>1998-09-16</StoreDate>
  <Genres><Genre>Superhero</Genre><Genre>Crime</Genre></Genres>
  <Tags><Tag>Baby</Tag></Tags>
  <URLs><URL primary="true">https://example.org/dd1</URL></URLs>
  <Credits>
    <Credit><Creator>Kevin Smith</Creator><Roles><Role>Writer</Role></Roles></Credit>
    <Credit><Creator>Joe Quesada</Creator><Roles><Role>Penciller</Role><Role>Cover</Role></Roles></Credit>
  </Credits>
</MetronInfo>''';

    test('MetronInfo.xml: its fields as comicbox maps them', () {
      final meta = Comicbox('m.cbz').dictFrom(const ComicReadout(pageCount: 1, metronInfoXml: metronXml));
      final inner = meta['comicbox'] as Map<String, dynamic>;
      expect(inner['publisher'], {'name': 'Marvel'});
      expect(inner['imprint'], {'name': 'Marvel Knights'});
      expect(inner['series'], {'name': 'Daredevil'});
      expect(inner['volume'], '2');
      expect(inner['issue'], {'number': '1'});
      expect(inner['title'], 'Guardian Devil, Part 1; Backup Tale');
      expect(inner['summary'], 'Matt Murdock finds a baby.');
      expect(inner['notes'], 'Scanned for test');
      expect(inner['date'], {'year': '1998', 'month': '11'}, reason: 'the cover date, not the store date');
      expect(inner['genres'], ['Superhero', 'Crime']);
      expect(inner['tags'], ['Baby']);
      expect(inner['web'], ['https://example.org/dd1']);
      expect(inner['credits']['Kevin Smith']['roles'].keys, [kRoleWriter]);
      expect(inner['credits']['Joe Quesada']['roles'].keys, [kRolePenciller, kRoleCoverArtist]);
      final flat = Comicbox.flatten(meta);
      expect(flat['cover_artist'], 'Joe Quesada');
      expect(flat['year'], '1998');
    });

    test('MetronInfo.xml wins over ComicInfo.xml; lists and credits merge', () {
      const comicInfo = '<ComicInfo><Title>CI Title</Title><Series>CI Series</Series><Number>9</Number>'
          '<Year>2001</Year><Month>3</Month><Writer>CI Writer</Writer><Genre>Horror</Genre>'
          '<Web>https://example.org/ci</Web><Manga>Yes</Manga></ComicInfo>';
      final meta = Comicbox('both.cbz')
          .dictFrom(const ComicReadout(pageCount: 1, comicInfoXml: comicInfo, metronInfoXml: metronXml));
      final inner = meta['comicbox'] as Map<String, dynamic>;
      expect(inner['title'], 'Guardian Devil, Part 1; Backup Tale');
      expect(inner['series'], {'name': 'Daredevil'});
      expect(inner['issue'], {'number': '1'});
      expect(inner['date'], {'year': '1998', 'month': '11'});
      expect(inner['manga'], 'Yes', reason: "ComicInfo's, MetronInfo has none");
      expect(inner['genres'], unorderedEquals(['Horror', 'Superhero', 'Crime']));
      expect(inner['web'], ['https://example.org/ci', 'https://example.org/dd1']);
      expect((inner['credits'] as Map).keys, containsAll(['CI Writer', 'Kevin Smith', 'Joe Quesada']));
    });

    test('flatten() normalizes nested attributes and role names correctly', () async {
      final nested = {
        'page_count': 32,
        'comicbox': {
          'title': 'The Killing Joke',
          'series': {'name': 'Batman'},
          'issue': {'number': '1'},
          'volume': '1',
          'date': {'year': '1988'},
          'publisher': {'name': 'DC Comics'},
          'summary': 'The origin of Joker.',
          'genres': ['Superhero', 'Crime'],
          'web': 'https://example.com/killing-joke',
          'credits': {
            'Alan Moore': {
              'roles': {'Writer': {}}
            },
            'Brian Bolland': {
              'roles': {'Penciller': {}, 'CoverArtist': {}}
            },
            'John Higgins': {
              'roles': {'Colorist': {}}
            }
          }
        }
      };

      final flat = Comicbox.flatten(nested);

      // Like Python's flatten_comicbox, a successful flatten carries no status.
      expect(flat.containsKey('_comicbox_status'), isFalse);
      expect(flat['title'], equals('The Killing Joke'));
      expect(flat['series'], equals('Batman'));
      expect(flat['issue'], equals('1'));
      expect(flat['volume'], equals('1'));
      expect(flat['year'], equals('1988'));
      expect(flat['publisher'], equals('DC Comics'));
      expect(flat['summary'], equals('The origin of Joker.'));
      expect(flat['genre'], equals('Superhero, Crime'));
      expect(flat['web'], equals('https://example.com/killing-joke'));
      
      expect(flat['writer'], equals('Alan Moore'));
      expect(flat['penciller'], equals('Brian Bolland'));
      expect(flat['cover_artist'], equals('Brian Bolland'));
      expect(flat['colorist'], equals('John Higgins'));
    });

    test('subtitleFromFlat() formatting matches Python output', () {
      final flat1 = {'series': 'Swamp Thing', 'issue': '57', 'year': '1987'};
      expect(Comicbox.subtitleFromFlat(flat1), equals('Swamp Thing #57 (1987)'));

      final flat2 = {'series': 'Swamp Thing', 'year': '1987'};
      expect(Comicbox.subtitleFromFlat(flat2), equals('Swamp Thing (1987)'));

      final flat3 = {'series': 'Swamp Thing', 'issue': '57'};
      expect(Comicbox.subtitleFromFlat(flat3), equals('Swamp Thing #57'));
    });

    test('generateComicLabels() preference routing works correctly', () {
      final meta = {
        'title': 'The Anatomy Lesson',
        'series': 'Swamp Thing',
        'issue': '21',
        'volume': '2',
        'year': '1984'
      };

      // Series focus
      final labelsSeries = Comicbox.generateComicLabels(meta, 'series');
      expect(labelsSeries['primary'], equals('Swamp Thing v2 #21'));
      expect(labelsSeries['secondary'], equals('The Anatomy Lesson'));

      // Title focus
      final labelsTitle = Comicbox.generateComicLabels(meta, 'title');
      expect(labelsTitle['primary'], equals('The Anatomy Lesson'));
      expect(labelsTitle['secondary'], equals('Swamp Thing v2 #21'));
    });
  });
}
