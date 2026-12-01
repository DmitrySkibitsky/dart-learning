/// Exercise 2: returns one canonical instance for all equal values.
///
/// [intern] returns the first value equal (`==`) to its argument that it has seen, so that
/// `identical(intern(a), intern(b))` whenever `a == b`. [length] is the number of distinct
/// values kept.
class Interner<T extends Object> {
  final _values = <T>{};

  T intern(T value) {
    // lookup returns the element already in the set, not the argument.
    final existing = _values.lookup(value);
    if (existing != null) return existing;
    _values.add(value);
    return value;
  }

  int get length => _values.length;
}
