import 'dart:async';

/// The scenario of exercise 1. Do not change it: predict what it logs.
Future<List<String>> scenarioBasics() async {
  final log = <String>[];
  log.add('sync 1');
  Timer.run(() => log.add('Timer.run'));
  Future(() => log.add('Future()'));
  scheduleMicrotask(() => log.add('scheduleMicrotask'));
  Future.value('value').then((_) => log.add('Future.value.then'));
  Future.microtask(() => log.add('Future.microtask'));
  Future.sync(() => log.add('Future.sync'));
  Future.delayed(Duration.zero, () => log.add('Future.delayed(zero)'));
  log.add('sync 2');
  await Future.delayed(const Duration(milliseconds: 20));
  return log;
}

/// The scenario of exercise 2. Do not change it: predict what it logs.
Future<List<String>> scenarioNested() async {
  final log = <String>[];

  Future<void> worker() async {
    log.add('worker start');
    await null;
    log.add('worker after await null');
    await Future(() {});
    log.add('worker after await Future()');
  }

  Future(() {
    log.add('event 1');
    scheduleMicrotask(() => log.add('micro from event 1'));
  });
  scheduleMicrotask(() {
    log.add('micro 1');
    scheduleMicrotask(() => log.add('micro from micro 1'));
    Future(() => log.add('event from micro 1'));
  });
  unawaited(worker());
  Future(() => log.add('event 2'));
  log.add('sync end');
  await Future.delayed(const Duration(milliseconds: 20));
  return log;
}

/// Exercise 1: every label [scenarioBasics] logs, in the order you expect.
List<String> predictBasics() => const [
  // Synchronous code, including the body of Future.sync.
  'sync 1',
  'Future.sync',
  'sync 2',
  // The microtask queue, in the order of scheduling.
  'scheduleMicrotask',
  'Future.value.then',
  'Future.microtask',
  // The event queue: Future() and zero delays are timers too.
  'Timer.run',
  'Future()',
  'Future.delayed(zero)',
];

/// Exercise 2: every label [scenarioNested] logs, in the order you expect.
List<String> predictNested() => const [
  'worker start',
  'sync end',
  // Microtasks: 'micro 1' was scheduled before worker() reached `await null`.
  'micro 1',
  'worker after await null',
  'micro from micro 1',
  // Events, each followed by the microtasks it scheduled.
  'event 1',
  'micro from event 1',
  'event 2',
  'event from micro 1',
  // The worker's Future() was queued last, from a microtask.
  'worker after await Future()',
];
