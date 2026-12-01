// Exercise 1: predict which case of a switch matches.

String kind(Object? value) => switch (value) {
  int n when n > 10 => 'big',
  int() => 'int',
  [_, _] => 'pair list',
  [_, ...] => 'non-empty list',
  {'id': _} => 'has id',
  (int a, int b) when a == b => 'twins',
  (_, _) => 'record',
  String(length: 0) => 'empty string',
  _ => 'other',
};

/// The code whose output you predict. Do not change it.
void demo() {
  print(kind(42));
  print(kind(7));
  print(kind([1, 2, 3]));
  print(kind([]));
  print(kind({'id': null, 'name': 'Ann'}));
  print(kind((3, 3)));
  print(kind((3, 4)));
  print(kind(''));
  print((1, [2]) == (1, [2]));
  print((x: 1, y: 2) == (y: 2, x: 1));
  var a = 1, b = 2;
  (a, b) = (b, a + b);
  print('$a $b');
}

/// Returns the lines [demo] prints, in order, exactly as `print` writes them.
///
/// Work them out from the lesson first, then run the test.
List<String> expectedOutput() => [
  'big',
  // The guard fails for 7, so the next case is tried.
  'int',
  // [_, _] needs exactly two elements; the rest pattern allows more.
  'non-empty list',
  // [] has no first element and matches no list case.
  'other',
  // A map pattern ignores other keys and accepts a present null value.
  'has id',
  'twins',
  'record',
  'empty string',
  // Records compare fields with ==, and two list literals are not equal.
  'false',
  // Named fields have no order.
  'true',
  // The right side is evaluated before anything is assigned.
  '2 3',
];
