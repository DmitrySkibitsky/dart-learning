// Given code for exercise 5: do not change this file.

/// A multiset of item names.
///
/// Its bulk operations are built on the single-item ones: [addAll] calls [add] and
/// [removeWhere] calls [remove]. That is an implementation detail a subclass cannot see from
/// the signatures, and it may change in the next version.
class Inventory {
  final List<String> _items = [];

  void add(String item) => _items.add(item);

  void addAll(Iterable<String> items) {
    for (final item in items) {
      add(item);
    }
  }

  /// Removes one [item]; false if there was none.
  bool remove(String item) => _items.remove(item);

  /// Removes every item matching [test]; returns how many were removed.
  int removeWhere(bool Function(String item) test) {
    var removed = 0;
    for (final item in _items.where(test).toList()) {
      if (remove(item)) removed++;
    }
    return removed;
  }

  int count(String item) => _items.where((i) => i == item).length;

  int get length => _items.length;

  List<String> get items => List.unmodifiable(_items);
}
