import 'dart:collection';

/// Exercise 5: a stock of items whose state only its own methods can change.
///
/// - [add] puts [count] (positive: a caller bug otherwise) more of [item] into stock;
/// - [take] removes [count] of [item]; an item whose count reaches 0 disappears from the
///   stock; taking more than there is throws a [StateError] with the message
///   `'not enough <item>: have <n>, need <count>'` and changes nothing;
/// - [countOf] is 0 for an unknown item;
/// - [stock] is a read-only live view: it shows later changes, and writing to it throws
///   an [UnsupportedError];
/// - [itemsByName] is a new list of the item names, sorted, on every call: the caller may
///   change it freely.
class Inventory {
  final _stock = <String, int>{};

  // A view, not a copy: it reads `_stock` on every access, so it shows later changes.
  Map<String, int> get stock => UnmodifiableMapView(_stock);

  void add(String item, int count) {
    assert(count > 0, 'count must be positive, got $count');
    _stock.update(item, (n) => n + count, ifAbsent: () => count);
  }

  void take(String item, int count) {
    assert(count > 0, 'count must be positive, got $count');
    final have = countOf(item);
    if (have < count) {
      throw StateError('not enough $item: have $have, need $count');
    }
    if (have == count) {
      _stock.remove(item);
    } else {
      _stock[item] = have - count;
    }
  }

  int countOf(String item) => _stock[item] ?? 0;

  List<String> get itemsByName => _stock.keys.toList()..sort();
}
