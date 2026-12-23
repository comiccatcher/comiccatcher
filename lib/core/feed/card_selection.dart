// Select mode in a card view: on or off, and the cards selected (by
// whatever key the view uses: a card's place, a file's path).
//
// port: ui/views/base_browser.py (toggle_bulk_selection,
//       keyboard_toggle_bulk_item)

class CardSelection<T> {
  bool _on = false;
  final Set<T> _items = {};

  /// Select mode is on.
  bool get on => _on;
  Set<T> get items => Set.unmodifiable(_items);
  int get count => _items.length;
  bool contains(T item) => _items.contains(item);

  /// Turning it off drops the selection.
  void setOn(bool on) {
    _on = on;
    if (!on) _items.clear();
  }

  /// Select mode on, [item] in or out.
  void toggle(T item) {
    _on = true;
    if (!_items.remove(item)) _items.add(item);
  }

  /// Select mode on, with [item].
  void add(T item) {
    _on = true;
    _items.add(item);
  }

  /// The selection dropped; select mode stays as it is.
  void clearItems() => _items.clear();
}
