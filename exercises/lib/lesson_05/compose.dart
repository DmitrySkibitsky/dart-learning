/// A function from int to int.
typedef IntFn = int Function(int);

/// Exercise 2a: one function that applies [functions] in list order: `compose([f, g])(x)`
/// is `g(f(x))`. An empty list gives the identity function.
IntFn compose(List<IntFn> functions) {
  throw UnimplementedError('lesson 05, exercise 2');
}

/// Exercise 2b: a function that applies [f] [times] times (`times` is zero or more).
IntFn repeat(IntFn f, int times) {
  throw UnimplementedError('lesson 05, exercise 2');
}
