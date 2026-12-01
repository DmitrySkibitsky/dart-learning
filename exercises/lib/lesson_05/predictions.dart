// Exercise 1: replace each `throw` with your prediction, then run the tests.
// The code each question is about is below; do not change it.

/// The lines [forLoopClosures] prints, in order.
List<String> get forLoopLines =>
    throw UnimplementedError('lesson 05, exercise 1');

/// The lines [whileLoopClosures] prints, in order.
List<String> get whileLoopLines =>
    throw UnimplementedError('lesson 05, exercise 1');

/// The lines [counters] prints, in order.
List<String> get counterLines =>
    throw UnimplementedError('lesson 05, exercise 1');

/// The lines [generator] prints, in order.
List<String> get generatorLines =>
    throw UnimplementedError('lesson 05, exercise 1');

void forLoopClosures(void Function(String) print) {
  final callbacks = <void Function()>[];
  for (var i = 0; i < 3; i++) {
    callbacks.add(() => print('$i'));
  }
  for (final callback in callbacks) {
    callback();
  }
}

void whileLoopClosures(void Function(String) print) {
  final callbacks = <void Function()>[];
  var i = 0;
  while (i < 3) {
    callbacks.add(() => print('$i'));
    i++;
  }
  for (final callback in callbacks) {
    callback();
  }
}

void counters(void Function(String) print) {
  int Function() makeCounter() {
    var count = 0;
    return () => ++count;
  }

  final a = makeCounter();
  final b = makeCounter();
  print('${a()}');
  print('${a()}');
  print('${b()}');
}

void generator(void Function(String) print) {
  Iterable<int> numbers() sync* {
    print('start');
    yield 1;
    print('middle');
    yield 2;
    print('end');
  }

  final it = numbers();
  print('created');
  print('first: ${it.first}');
  print('list: ${it.toList()}');
}
