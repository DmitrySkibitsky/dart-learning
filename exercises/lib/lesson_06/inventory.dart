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
  void add(String item, int count) {
    throw UnimplementedError('lesson 06, exercise 5');
  }

  void take(String item, int count) {
    throw UnimplementedError('lesson 06, exercise 5');
  }

  int countOf(String item) => throw UnimplementedError('lesson 06, exercise 5');

  Map<String, int> get stock =>
      throw UnimplementedError('lesson 06, exercise 5');

  List<String> get itemsByName =>
      throw UnimplementedError('lesson 06, exercise 5');
}
