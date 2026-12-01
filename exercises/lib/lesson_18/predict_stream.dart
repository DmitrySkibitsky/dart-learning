import 'dart:async';

/// The scenario of exercise 1. Do not change it: predict what it logs.
Future<List<String>> scenarioStream() async {
  final log = <String>[];

  Stream<int> numbers() async* {
    log.add('generator start');
    try {
      for (var i = 1; i <= 3; i++) {
        log.add('generator yield $i');
        yield i;
      }
      log.add('generator end');
    } finally {
      log.add('generator finally');
    }
  }

  final stream = numbers();
  log.add('stream created');

  final events = StreamController<String>.broadcast();
  events.add('lost');
  final subscription = events.stream.listen((e) => log.add('broadcast $e'));
  events.add('kept');
  log.add('after add');

  await for (final n in stream) {
    log.add('loop $n');
    if (n == 2) break;
  }
  log.add('after loop');

  await subscription.cancel();
  events.add('after cancel');
  await events.close();
  log.add('closed');
  return log;
}

/// Exercise 1: every label [scenarioStream] logs, in the order you expect.
List<String> predictStream() {
  throw UnimplementedError('lesson 18, exercise 1');
}
