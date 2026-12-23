// Expected URLs computed with Python's own _execute_search code.

import 'package:comiccatcher_flutter/core/feed/search_url.dart';
import 'package:comiccatcher_flutter/core/util/url.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const cases = [
    ('http://h/opds/v2.0/search{?query}', 'batman', 'http://h/opds/v2.0/search?query=batman'),
    ('http://h/search{?query,page}', 'swamp thing #57', 'http://h/search?query=swamp%20thing%20%2357'),
    ('http://h/os?q={searchTerms}&p={startPage?}', 'Ä/b c', 'http://h/os?q=%C3%84/b%20c&p={startPage?}'),
    ('http://h/s/{query}/x', 'a+b&c=d', 'http://h/s/a%2Bb%26c%3Dd/x'),
    ('http://h/s{?term}', 'x y', 'http://h/s?query=x%20y'),
    ('http://h/s?x=1{&page}', 'x', 'http://h/s?x=1&query=x'),
    ('http://h/plain', '~tilde_ok.-', 'http://h/plain?query=~tilde_ok.-'),
    ('http://h/s?q={searchTerms}', '日本', 'http://h/s?q=%E6%97%A5%E6%9C%AC'),
  ];
  for (final (template, query, expected) in cases) {
    test('searchUrl($template, $query) as Python', () => expect(searchUrl(template, query), expected));
  }

  test('pyQuote keeps letters, digits, _.-~ and /', () {
    expect(pyQuote('aZ09_.-~/'), 'aZ09_.-~/');
    expect(pyQuote(' %?'), '%20%25%3F');
  });

  test('history: a search moves to the front; the oldest past the limit drop', () {
    expect(withSearch(['a', 'b', 'c'], 'b'), ['b', 'a', 'c']);
    expect(withSearch(['a'], 'z'), ['z', 'a']);
    final full = [for (var i = 0; i < kSearchHistoryMax; i++) 'q$i'];
    final next = withSearch(full, 'new');
    expect(next.length, kSearchHistoryMax);
    expect(next.first, 'new');
    expect(next.last, 'q${kSearchHistoryMax - 2}');
  });

  test('pins toggle; new ones last', () {
    expect(withPinToggled(['a'], 'b'), ['a', 'b']);
    expect(withPinToggled(['a', 'b'], 'a'), ['b']);
  });

  test('the results title', () => expect(searchTitle('batman'), "Search: 'batman'"));
}
