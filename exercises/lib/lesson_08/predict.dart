// Exercise 2: predict, then check. Read the classes below without running them, write your
// answers in the three `expected...` functions, and only then run the tests. Do not change
// anything above the line with the answers.

/// Every [_note] call appends here.
final List<String> log = [];

String _note(String message) {
  log.add(message);
  return message;
}

class Vehicle {
  final String wheels = _note('Vehicle field');
  final String id;

  Vehicle(String id) : id = _note('Vehicle list $id') {
    _note('Vehicle body');
  }
}

class Car extends Vehicle {
  final String engine = _note('Car field');
  final String model;

  Car() : model = _note('Car list'), super(_note('42')) {
    _note('Car body');
  }
}

class Lazy {
  late final String value = _note('Lazy value');
  final String eager = _note('Lazy eager');
}

class Pixel {
  final int x;
  const Pixel(this.x);
}

/// What [log] holds after `Car()`.
List<String> actualCarLog() {
  log.clear();
  Car();
  return [...log];
}

/// What [log] holds after this sequence.
List<String> actualLazyLog() {
  log.clear();
  final lazy = Lazy();
  _note('created');
  lazy.value;
  lazy.value;
  return [...log];
}

/// Four comparisons of [Pixel]s.
List<bool> actualIdentity() {
  const a = Pixel(1);
  const b = Pixel(1);
  final c = Pixel(1);
  final d = Pixel(1);
  return [identical(a, b), identical(c, d), identical(a, c), c == d];
}

// ---- your answers ----

/// Exercise 2a: the list [actualCarLog] returns.
List<String> expectedCarLog() {
  throw UnimplementedError('lesson 08, exercise 2');
}

/// Exercise 2b: the list [actualLazyLog] returns.
List<String> expectedLazyLog() {
  throw UnimplementedError('lesson 08, exercise 2');
}

/// Exercise 2c: the list [actualIdentity] returns.
List<bool> expectedIdentity() {
  throw UnimplementedError('lesson 08, exercise 2');
}
