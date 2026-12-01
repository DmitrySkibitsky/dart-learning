/// Exercise 4a: whether `assert` statements are evaluated in the running program.
///
/// Must not depend on a flag you pass in: find out from inside the program.
bool assertsEnabled() {
  var enabled = false;
  // The expression of a disabled assert is never evaluated, so the assignment only runs
  // when asserts are on.
  assert(() {
    enabled = true;
    return true;
  }());
  return enabled;
}

/// Exercise 4b: the percentage [part] makes of [whole], rounded down (`1, 3` gives 33).
///
/// A caller passing `whole <= 0` or a [part] outside `0..whole` has a bug: catch it with
/// asserts during development (message containing `whole`), and add no checks that cost
/// anything in a release build.
int percentOf(int part, int whole) {
  assert(whole > 0, 'whole must be positive, got $whole');
  assert(
    part >= 0 && part <= whole,
    'part must be within 0..whole, got $part of $whole',
  );
  return part * 100 ~/ whole;
}
