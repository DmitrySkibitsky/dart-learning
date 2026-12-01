/// Exercise 3a: a counter as a closure.
///
/// The first call returns [start], each next call [step] more. Counters made by separate
/// calls of [makeCounter] are independent.
int Function() makeCounter({int start = 0, int step = 1}) {
  var next = start;
  return () {
    final current = next;
    next += step;
    return current;
  };
}

/// Exercise 3b: a function that returns what [f] returns, but calls [f] at most once per
/// argument and answers repeated arguments from a cache.
int Function(int) memoize(int Function(int) f) {
  final cache = <int, int>{};
  return (x) => cache.putIfAbsent(x, () => f(x));
}
