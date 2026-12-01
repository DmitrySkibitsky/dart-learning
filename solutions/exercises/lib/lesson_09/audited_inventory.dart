import 'inventory.dart';

/// Exercise 5: an [Inventory] that records what happens to it.
///
/// Design it by composition: it wraps any [Inventory] (including a subclass whose bulk
/// operations work differently) and can be passed wherever an [Inventory] is expected.
///
/// - [history] has one entry per item actually added (`+apple`) or removed (`-apple`), in
///   order, whichever method did it; a [remove] that finds nothing records nothing.
/// - Every other answer ([count], [length], [items]) is the wrapped inventory's.
///
/// Before writing it, think about what `class AuditedInventory extends Inventory` with
/// overridden [add] and [addAll] would record for `addAll(['a', 'b'])`.
class AuditedInventory implements Inventory {
  final Inventory _inner;
  final List<String> _history = [];

  AuditedInventory(this._inner);

  /// What happened, oldest first.
  List<String> get history => List.unmodifiable(_history);

  @override
  void add(String item) {
    _inner.add(item);
    _history.add('+$item');
  }

  // Each bulk operation goes through this class's own single-item methods, so the record does
  // not depend on how the wrapped inventory implements its bulk operations.
  @override
  void addAll(Iterable<String> items) {
    for (final item in items) {
      add(item);
    }
  }

  @override
  bool remove(String item) {
    final removed = _inner.remove(item);
    if (removed) _history.add('-$item');
    return removed;
  }

  @override
  int removeWhere(bool Function(String item) test) {
    var removed = 0;
    for (final item in _inner.items.where(test)) {
      if (remove(item)) removed++;
    }
    return removed;
  }

  @override
  int count(String item) => _inner.count(item);

  @override
  int get length => _inner.length;

  @override
  List<String> get items => _inner.items;
}
