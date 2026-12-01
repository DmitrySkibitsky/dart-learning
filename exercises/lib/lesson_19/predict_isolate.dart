import 'dart:isolate';

var counter = 0;
final shared = <int>[1, 2, 3];

/// The scenario of exercise 1. Do not change it: predict what it returns.
Future<List<String>> scenarioIsolate() async {
  final log = <String>[];
  counter = 5;
  shared
    ..clear()
    ..addAll([1, 2, 3, 99]);
  final local = [7];

  final returned = await Isolate.run(() {
    counter += 10;
    shared.add(4);
    local.add(8);
    return (counter, shared, local);
  });
  log.add('worker counter: ${returned.$1}');
  log.add('main counter: $counter');
  log.add('worker shared: ${returned.$2}');
  log.add('main shared: $shared');
  log.add('worker local: ${returned.$3}');
  log.add('main local: $local');
  log.add('identical: ${identical(local, returned.$3)}');

  try {
    await Isolate.run(() => int.parse('x'));
  } on FormatException {
    log.add('caught FormatException');
  } on RemoteError {
    log.add('caught RemoteError');
  }
  return log;
}

/// Exercise 1: the list [scenarioIsolate] returns.
List<String> predictIsolate() {
  throw UnimplementedError('lesson 19, exercise 1');
}
