// Exercise 1: predict identity, equality and unmodifiable collections.

import 'dart:collection';

class Point {
  const Point(this.x);
  final int x;
}

/// The code whose output you predict. Do not change it.
void demo() {
  print(identical(const Point(1), const Point(1)));
  print(identical(Point(1), Point(1)));
  print(Point(1) == Point(1));

  const a = [1, 2];
  const b = [1, 2];
  print(identical(a, b));
  print([1, 2] == [1, 2]);
  print((1, 2) == (1, 2));

  final source = [1];
  final copy = List<int>.unmodifiable(source);
  final view = UnmodifiableListView(source);
  source.add(2);
  print('${copy.length} ${view.length}');

  try {
    view.add(3);
    print('added');
  } on UnsupportedError {
    print('unsupported');
  }

  final points = [const Point(1)];
  points.add(const Point(2));
  print(points.length);
}

/// Returns the lines [demo] prints, in order, exactly as `print` writes them.
///
/// Work them out from the lesson first, then run the test.
List<String> expectedOutput() => [
  // Equal const expressions are canonicalized into one object.
  'true',
  'false',
  // Point does not override ==, so == is identity.
  'false',
  'true',
  // List == is identity too.
  'false',
  // Records compare field by field.
  'true',
  // unmodifiable copies; UnmodifiableListView wraps and sees later changes.
  '1 2',
  'unsupported',
  // The list is final, not const: the variable is fixed, the list is not.
  '2',
];
