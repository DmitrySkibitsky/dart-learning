/// A function from int to int.
typedef IntFn = int Function(int);

/// Exercise 2a: one function that applies [functions] in list order: `compose([f, g])(x)`
/// is `g(f(x))`. An empty list gives the identity function.
IntFn compose(List<IntFn> functions) {
  // A copy: the caller may change its list after composing.
  final steps = List.of(functions);
  return (x) {
    var result = x;
    for (final step in steps) {
      result = step(result);
    }
    return result;
  };
}

/// Exercise 2b: a function that applies [f] [times] times (`times` is zero or more).
IntFn repeat(IntFn f, int times) {
  assert(times >= 0, 'times must not be negative, got $times');
  return compose(List.filled(times, f));
}
