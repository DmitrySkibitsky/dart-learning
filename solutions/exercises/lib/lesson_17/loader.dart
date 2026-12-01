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

  Future<T>? _inFlight;
  late T _value;
  bool _hasValue = false;

  /// Increased by [invalidate]; a load that finishes under an older generation is stale.
  int _generation = 0;

  /// Whether a value is cached, so that [get] would not load.
  bool get hasValue => _hasValue;

  Future<T> get() {
    if (_hasValue) return Future.value(_value);
    return _inFlight ??= _load();
  }

  void invalidate() {
    _generation++;
    _hasValue = false;
    _inFlight = null;
  }

  Future<T> _load() async {
    final generation = _generation;
    try {
      final value = await load();
      if (generation == _generation) {
        _value = value;
        _hasValue = true;
      }
      return value;
    } finally {
      if (generation == _generation) _inFlight = null;
    }
  }
}
