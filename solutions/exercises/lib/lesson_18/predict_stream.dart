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
List<String> predictStream() => const [
  // The generator is lazy: creating the stream runs nothing.
  'stream created',
  // 'lost' had no listener; 'kept' is delivered by a microtask, after the synchronous code.
  'after add',
  'broadcast kept',
  // The generator body starts when `await for` listens, and alternates with the loop.
  'generator start',
  'generator yield 1',
  'loop 1',
  'generator yield 2',
  'loop 2',
  // break cancels the subscription: the generator leaves at its yield and runs finally.
  'generator finally',
  'after loop',
  // 'after cancel' had no listener either.
  'closed',
];
