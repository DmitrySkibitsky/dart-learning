// Exercise 1: predict what an enum prints before running it.

enum Size { small, medium, large }

/// The code whose output you predict. Do not change it.
void demo() {
  print(Size.values.length);
  print(Size.large.index);
  print(Size.medium);
  print(Size.medium.name);
  print(Size.values.byName('small') == Size.small);
  print(Size.values.asNameMap()['Large']);
  print(identical(Size.values.first, Size.small));
}

/// Returns the lines [demo] prints, in order, exactly as `print` writes them.
///
/// Work them out from the lesson first, then run the test.
List<String> expectedOutput() =>
    throw UnimplementedError('lesson 12, exercise 1');
