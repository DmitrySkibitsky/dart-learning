/// Exercise 2: returns one canonical instance for all equal values.
///
/// [intern] returns the first value equal (`==`) to its argument that it has seen, so that
/// `identical(intern(a), intern(b))` whenever `a == b`. [length] is the number of distinct
/// values kept.
class Interner<T extends Object> {
  T intern(T value) {
    throw UnimplementedError('lesson 21, exercise 2');
  }

  int get length {
    throw UnimplementedError('lesson 21, exercise 2');
  }
}
