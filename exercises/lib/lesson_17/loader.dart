/// Exercise 4: loads a value once, on first demand, and shares it.
///
/// - Calls of [get] while a load is running share that load; [load] is not called again.
/// - After a successful load, [get] returns the value without loading.
/// - A failed load is not cached: everyone waiting on it gets the error, and the next [get]
///   loads again.
/// - [invalidate] drops the cached value; the next [get] loads again. Callers already waiting on
///   a load started before [invalidate] still get its result, but it is not cached.
class AsyncLoader<T> {
  AsyncLoader(this.load);

  final Future<T> Function() load;

  /// Whether a value is cached, so that [get] would not load.
  bool get hasValue {
    throw UnimplementedError('lesson 17, exercise 4');
  }

  Future<T> get() {
    throw UnimplementedError('lesson 17, exercise 4');
  }

  void invalidate() {
    throw UnimplementedError('lesson 17, exercise 4');
  }
}
