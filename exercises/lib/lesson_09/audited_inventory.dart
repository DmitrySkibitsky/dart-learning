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
  AuditedInventory(Inventory inner) {
    throw UnimplementedError('lesson 09, exercise 5');
  }

  /// What happened, oldest first.
  List<String> get history => throw UnimplementedError('lesson 09, exercise 5');

  @override
  void add(String item) => throw UnimplementedError('lesson 09, exercise 5');

  @override
  void addAll(Iterable<String> items) =>
      throw UnimplementedError('lesson 09, exercise 5');

  @override
  bool remove(String item) => throw UnimplementedError('lesson 09, exercise 5');

  @override
  int removeWhere(bool Function(String item) test) =>
      throw UnimplementedError('lesson 09, exercise 5');

  @override
  int count(String item) => throw UnimplementedError('lesson 09, exercise 5');

  @override
  int get length => throw UnimplementedError('lesson 09, exercise 5');

  @override
  List<String> get items => throw UnimplementedError('lesson 09, exercise 5');
}
