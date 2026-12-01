// Exercise 1: predict what reified and covariant generics do at runtime.

class Holder<T> {
  String get typeName => '$T';
}

/// The code whose output you predict. Do not change it.
void demo() {
  Object a = <int>[1, 2];
  print(a is List<int>);
  print(a is List<num>);
  print(a is List<String>);

  final b = [1, 2.5];
  print(b.runtimeType);

  final c = <String, int?>{};
  print(c is Map<String, int>);

  List<num> d = <int>[1];
  try {
    d.add(1.5);
    print('added');
  } on TypeError {
    print('TypeError');
  }
  print(d);

  print(Holder<String>().typeName);
  print(Holder().typeName);
}

/// Returns the lines [demo] prints, in order, exactly as `print` writes them.
///
/// Work them out from the lesson first, then run the test.
List<String> expectedOutput() =>
    throw UnimplementedError('lesson 13, exercise 1');
