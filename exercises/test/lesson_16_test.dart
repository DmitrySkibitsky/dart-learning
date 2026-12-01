import 'dart:async';

import 'package:dart_course/lesson_16/batcher.dart';
import 'package:dart_course/lesson_16/chunks.dart';
import 'package:dart_course/lesson_16/predict_order.dart';
import 'package:test/test.dart';

/// Lets every pending microtask and zero-delay event run.
Future<void> settle() => Future.delayed(const Duration(milliseconds: 5));

void main() {
  group('exercise 1: predict the basic queues', () {
    test('the prediction lists every label once', () async {
      final actual = await scenarioBasics();
      expect(
        predictBasics(),
        unorderedEquals(actual),
        reason: 'the prediction must contain exactly the labels the scenario logs',
      );
    });

    test('the prediction matches the real order', () async {
      final actual = await scenarioBasics();
      expect(
        predictBasics(),
        orderedEquals(actual),
        reason: 'synchronous code first, then microtasks, then events',
      );
    });
  });

  group('exercise 2: predict nested queues and await', () {
    test('the prediction lists every label once', () async {
      final actual = await scenarioNested();
      expect(
        predictNested(),
        unorderedEquals(actual),
        reason: 'the prediction must contain exactly the labels the scenario logs',
      );
    });

    test('the prediction matches the real order', () async {
      final actual = await scenarioNested();
      expect(
        predictNested(),
        orderedEquals(actual),
        reason: 'the microtask queue is emptied before every event',
      );
    });
  });

  group('exercise 3: mapInChunks', () {
    test('converts every item in order', () async {
      final result = await mapInChunks(List.generate(10, (i) => i), (i) => 'n$i', chunkSize: 3);
      expect(result, [for (var i = 0; i < 10; i++) 'n$i']);
    });

    test('an empty list gives an empty list', () async {
      expect(await mapInChunks(<int>[], (i) => i * 2), isEmpty);
    });

    test('a chunk larger than the list works', () async {
      expect(await mapInChunks([1, 2, 3], (i) => i * 2, chunkSize: 100), [2, 4, 6]);
    });

    test('chunkSize below 1 is an ArgumentError', () {
      expect(mapInChunks([1], (i) => i, chunkSize: 0), throwsArgumentError);
    });

    test('a timer queued before the call runs before the work ends', () async {
      final log = <String>[];
      Timer.run(() => log.add('timer'));
      await mapInChunks(List.generate(10, (i) => i), (i) {
        log.add('item $i');
        return i;
      }, chunkSize: 3);
      expect(log, contains('timer'));
      expect(
        log.indexOf('timer'),
        lessThanOrEqualTo(log.indexOf('item 3')),
        reason: 'events must run between chunks; `await null` lets only microtasks through. '
            'Log: $log',
      );
    });

    test('events get a turn between every two chunks', () async {
      var done = false;
      var ticks = 0;
      void tick() {
        if (done) return;
        ticks++;
        Timer.run(tick);
      }

      Timer.run(tick);
      await mapInChunks(List.generate(10, (i) => i), (i) => i, chunkSize: 3);
      done = true;
      expect(
        ticks,
        greaterThanOrEqualTo(3),
        reason: '10 items in chunks of 3 make 4 chunks, so 3 gaps for events',
      );
    });

    test('the conversion of the first chunk does not wait for queued events', () async {
      final log = <String>[];
      Timer.run(() => log.add('timer'));
      await mapInChunks([1, 2], (i) {
        log.add('item $i');
        return i;
      }, chunkSize: 5);
      await settle();
      expect(log, ['item 1', 'item 2', 'timer'], reason: 'one chunk needs no yielding');
    });
  });

  group('exercise 4: Batcher', () {
    test('add does not flush synchronously', () {
      var calls = 0;
      final batcher = Batcher<int>((_) => calls++);
      batcher.add(1);
      expect(calls, 0, reason: 'onFlush must never run inside add');
      expect(batcher.pending, 1);
    });

    test('several adds in one run make one batch', () async {
      final batches = <List<int>>[];
      final batcher = Batcher<int>(batches.add)
        ..add(1)
        ..add(2)
        ..add(3);
      await batcher.flushed;
      expect(batches, [
        [1, 2, 3],
      ]);
      expect(batcher.pending, 0);
    });

    test('the batch is flushed before an already queued timer', () async {
      final log = <String>[];
      Timer.run(() => log.add('timer'));
      Batcher<String>((batch) => log.add('flush $batch')).add('a');
      await settle();
      expect(log, ['flush [a]', 'timer'], reason: 'the flush belongs in the microtask queue');
    });

    test('adds in different events make different batches', () async {
      final batches = <List<int>>[];
      final batcher = Batcher<int>(batches.add)..add(1);
      await Future(() {});
      batcher.add(2);
      await settle();
      expect(batches, [
        [1],
        [2],
      ]);
    });

    test('items added inside onFlush go into the next batch', () async {
      final batches = <List<int>>[];
      late final Batcher<int> batcher;
      batcher = Batcher<int>((batch) {
        batches.add(batch);
        if (batch.first == 1) batcher.add(99);
      });
      batcher.add(1);
      await settle();
      expect(batches, [
        [1],
        [99],
      ]);
    });

    test('a handed-out batch never changes', () async {
      final batches = <List<int>>[];
      final batcher = Batcher<int>(batches.add)..add(1);
      await batcher.flushed;
      batcher.add(2);
      await batcher.flushed;
      expect(batches.first, [1]);
      expect(() => batches.first.add(5), throwsUnsupportedError);
    });

    test('flushed completes after onFlush and at once when nothing is pending', () async {
      var flushedItems = 0;
      final batcher = Batcher<int>((batch) => flushedItems += batch.length);
      await batcher.flushed;
      batcher
        ..add(1)
        ..add(2);
      final flushed = batcher.flushed;
      expect(flushedItems, 0);
      await flushed;
      expect(flushedItems, 2);
    });
  });
}
