/// Exercise 1: every label the `scenario` group of `test/lesson_20_test.dart` logs, in the
/// order you expect.
List<String> predictLifecycle() => const [
  'setUpAll',
  // Test a: set-ups from the outside in, tear-downs from the inside out, addTearDown first and
  // in reverse order.
  'setUp outer',
  'setUp inner',
  'test a',
  'addTearDown a2',
  'addTearDown a1',
  'tearDown inner',
  'tearDown outer',
  // Test b is outside the inner group: only the outer hooks run.
  'setUp outer',
  'test b',
  'tearDown outer',
  'tearDownAll',
];
