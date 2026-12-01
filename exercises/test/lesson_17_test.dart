import 'dart:async';

import 'package:dart_course/lesson_17/callbacks.dart';
import 'package:dart_course/lesson_17/concurrent.dart';
import 'package:dart_course/lesson_17/loader.dart';
import 'package:dart_course/lesson_17/predict_errors.dart';
import 'package:test/test.dart';

/// Lets every pending microtask and zero-delay event run.
Future<void> settle() => Future.delayed(const Duration(milliseconds: 5));

/// A [LegacyReader] whose behaviour each test sets with [onRead].
class FakeReader implements LegacyReader {
  FakeReader(this.onRead);

  final void Function(
    String key,
    void Function(String) onSuccess,
    void Function(Object) onError,
  ) onRead;

  @override
  void read(
    String key, {
    required void Function(String value) onSuccess,
    required void Function(Object error) onError,
  }) =>
      onRead(key, onSuccess, onError);
}

void main() {
  group('exercise 1: predict who catches the error', () {
    test('the prediction lists every label once', () async {
      expect(
        predictErrors(),
        unorderedEquals(await scenarioErrors()),
        reason: 'the prediction must contain exactly the labels the scenario logs',
      );
    });

    test('the prediction matches the real order', () async {
      expect(predictErrors(), orderedEquals(await scenarioErrors()));
    });
  });

  group('exercise 2: readAsFuture', () {
    test('a later onSuccess completes the future', () async {
      final reader = FakeReader((key, ok, _) => Timer.run(() => ok('value of $key')));
      expect(await readAsFuture(reader, 'a'), 'value of a');
    });

    test('a synchronous onSuccess works too', () async {
      final reader = FakeReader((key, ok, _) => ok('sync $key'));
      expect(await readAsFuture(reader, 'b'), 'sync b');
    });

    test('onError fails the future with that error', () async {
      final reader = FakeReader((_, _, fail) => Timer.run(() => fail(const FormatException('bad'))));
      await expectLater(readAsFuture(reader, 'a'), throwsFormatException);
    });

    test('an exception thrown by read is a failed future, not a synchronous throw', () async {
      final reader = FakeReader((_, _, _) => throw StateError('broken'));
      late Future<String> future;
      expect(() => future = readAsFuture(reader, 'a'), returnsNormally);
      await expectLater(future, throwsStateError);
    });

    test('a second callback is ignored', () async {
      final reader = FakeReader((_, ok, fail) {
        ok('first');
        ok('second');
        fail(StateError('late error'));
      });
      expect(await readAsFuture(reader, 'a'), 'first');
    });

    test('a reader that never calls back times out', () async {
      final reader = FakeReader((_, _, _) {});
      await expectLater(
        readAsFuture(reader, 'a', timeout: const Duration(milliseconds: 20)),
        throwsA(isA<TimeoutException>()),
      );
    });

    test('a timeout does not affect a reader that answers in time', () async {
      final reader = FakeReader((key, ok, _) => Timer.run(() => ok(key)));
      expect(await readAsFuture(reader, 'k', timeout: const Duration(seconds: 5)), 'k');
    });
  });

  group('exercise 3: mapConcurrent', () {
    /// Tasks the test completes by hand, so nothing depends on timing.
    late List<Completer<int>> completers;
    late List<int> started;
    late int running;
    late int maxRunning;

    Future<int> task(int i) async {
      started.add(i);
      running++;
      if (running > maxRunning) maxRunning = running;
      try {
        return await completers[i].future;
      } finally {
        running--;
      }
    }

    setUp(() {
      completers = List.generate(6, (_) => Completer<int>());
      started = [];
      running = 0;
      maxRunning = 0;
    });

    test('starts no more than concurrency tasks', () async {
      final result = mapConcurrent(List.generate(6, (i) => i), task, concurrency: 2);
      await settle();
      expect(started, [0, 1], reason: 'two slots, so two tasks start');
      for (var i = 0; i < 6; i++) {
        completers[i].complete(i * 10);
      }
      expect(await result, [0, 10, 20, 30, 40, 50]);
      expect(maxRunning, 2);
    });

    test('a free slot is taken at once, not after the whole group', () async {
      final result = mapConcurrent(List.generate(6, (i) => i), task, concurrency: 2);
      await settle();
      completers[1].complete(1);
      await settle();
      expect(
        started,
        [0, 1, 2],
        reason: 'task 1 finished while task 0 still runs: task 2 must start now',
      );
      for (var i = 0; i < 6; i++) {
        if (!completers[i].isCompleted) completers[i].complete(i);
      }
      await result;
    });

    test('results keep the order of the items, not of completion', () async {
      final result = mapConcurrent([0, 1, 2], task, concurrency: 3);
      await settle();
      completers[2].complete(2);
      completers[0].complete(0);
      completers[1].complete(1);
      expect(await result, [0, 1, 2]);
    });

    test('concurrency 1 runs the tasks one after another', () async {
      final result = mapConcurrent([0, 1, 2], task, concurrency: 1);
      for (var i = 0; i < 3; i++) {
        await settle();
        expect(started, List.generate(i + 1, (j) => j));
        completers[i].complete(i);
      }
      expect(await result, [0, 1, 2]);
      expect(maxRunning, 1);
    });

    test('the first error fails the result and stops new tasks', () async {
      final result = mapConcurrent(List.generate(6, (i) => i), task, concurrency: 2);
      final failed = expectLater(result, throwsStateError);
      await settle();
      completers[0].completeError(StateError('task 0'));
      await failed;
      completers[1].complete(1);
      await settle();
      expect(started, [0, 1], reason: 'no task may start after a failure');
    });

    test('an empty input gives an empty list', () async {
      expect(await mapConcurrent(<int>[], task, concurrency: 3), isEmpty);
    });

    test('concurrency below 1 is an ArgumentError', () {
      expect(mapConcurrent([1], task, concurrency: 0), throwsArgumentError);
    });
  });

  group('exercise 4: AsyncLoader', () {
    test('concurrent gets share one load', () async {
      var loads = 0;
      final loader = AsyncLoader<String>(() async {
        loads++;
        await settle();
        return 'data';
      });
      final results = await Future.wait([loader.get(), loader.get(), loader.get()]);
      expect(results, ['data', 'data', 'data']);
      expect(loads, 1);
    });

    test('a loaded value is cached', () async {
      var loads = 0;
      final loader = AsyncLoader<int>(() async => ++loads);
      expect(loader.hasValue, isFalse);
      expect(await loader.get(), 1);
      expect(loader.hasValue, isTrue);
      expect(await loader.get(), 1);
      expect(loads, 1);
    });

    test('an error reaches every waiter and is not cached', () async {
      var loads = 0;
      final loader = AsyncLoader<int>(() async {
        loads++;
        await settle();
        if (loads == 1) throw StateError('first load fails');
        return loads;
      });
      final first = loader.get();
      final second = loader.get();
      await expectLater(first, throwsStateError);
      await expectLater(second, throwsStateError);
      expect(loader.hasValue, isFalse);
      expect(await loader.get(), 2, reason: 'the next get loads again');
    });

    test('invalidate makes the next get load again', () async {
      var loads = 0;
      final loader = AsyncLoader<int>(() async => ++loads);
      await loader.get();
      loader.invalidate();
      expect(loader.hasValue, isFalse);
      expect(await loader.get(), 2);
    });

    test('a load started before invalidate is not cached', () async {
      final pending = <Completer<String>>[];
      final loader = AsyncLoader<String>(() {
        final c = Completer<String>();
        pending.add(c);
        return c.future;
      });
      final old = loader.get();
      loader.invalidate();
      final fresh = loader.get();
      expect(pending, hasLength(2), reason: 'invalidate must not reuse the running load');
      pending[1].complete('new');
      pending[0].complete('old');
      expect(await old, 'old', reason: 'the caller of the old load still gets its result');
      expect(await fresh, 'new');
      expect(await loader.get(), 'new', reason: 'the stale result must not be cached');
      expect(pending, hasLength(2));
    });
  });
}
