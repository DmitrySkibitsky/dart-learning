/// Exercise 4a: the integers from [start] up to, but not including, [end], [step] apart.
///
/// A negative [step] counts down (`range(5, 0, -2)` is 5, 3, 1). [step] must not be zero.
/// Lazy: `range(0, 1 << 62).take(3)` must not compute the rest.
Iterable<int> range(int start, int end, [int step = 1]) sync* {
  assert(step != 0, 'step must not be zero');
  if (step > 0) {
    for (var i = start; i < end; i += step) {
      yield i;
    }
  } else {
    for (var i = start; i > end; i += step) {
      yield i;
    }
  }
}

/// Exercise 4b: the endless Fibonacci sequence 0, 1, 1, 2, 3, 5, ...
Iterable<int> fibonacci() sync* {
  var current = 0;
  var next = 1;
  while (true) {
    yield current;
    final sum = current + next;
    current = next;
    next = sum;
  }
}

/// Exercise 4c: the Collatz sequence from [n] (positive) down to 1, both included: halve an
/// even number, turn an odd one into `3n + 1`. `collatz(6)` is 6, 3, 10, 5, 16, 8, 4, 2, 1.
Iterable<int> collatz(int n) sync* {
  assert(n > 0, 'n must be positive, got $n');
  // A loop, not `yield* collatz(next)`: every nested generator adds a level that each
  // value has to pass through.
  var current = n;
  yield current;
  while (current != 1) {
    current = current.isEven ? current ~/ 2 : 3 * current + 1;
    yield current;
  }
}
