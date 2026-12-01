import 'dart:async';

import 'package:dart_course/lesson_18/chunked.dart';
import 'package:dart_course/lesson_18/predict_stream.dart';
import 'package:dart_course/lesson_18/store.dart';
import 'package:dart_course/lesson_18/take_until.dart';
import 'package:test/test.dart';

/// Lets every pending microtask and zero-delay event run.
Future<void> settle() => Future.delayed(const Duration(milliseconds: 5));

/// An endless counting stream that records whether it was listened to and cancelled.
class Probe {
  var listened = false;
  var cancelled = false;
  var sent = 0;

  Stream<int> get stream {
    late final StreamController<int> controller;
    Timer? timer;
    controller = StreamController<int>(
      onListen: () {
        listened = true;
        timer = Timer.periodic(Duration.zero, (_) => controller.add(sent++));
      },
      onCancel: () {
        cancelled = true;
        timer?.cancel();
      },
    );
    return controller.stream;
  }
}

void main() {
  group('exercise 1: predict the stream scenario', () {
    test('the prediction lists every label once', () async {
      expect(
        predictStream(),
        unorderedEquals(await scenarioStream()),
        reason: 'the prediction must contain exactly the labels the scenario logs',
      );
    });

    test('the prediction matches the real order', () async {
      expect(predictStream(), orderedEquals(await scenarioStream()));
    });
  });

  group('exercise 2: takeUntil', () {
    test('stops at the first match and includes it', () async {
      final result = await takeUntil(Stream.fromIterable([1, 2, 3, 4, 5]), (v) => v == 3);
      expect(result, [1, 2, 3]);
    });

    test('works on an endless stream and cancels it', () async {
      final probe = Probe();
      final result = await takeUntil(probe.stream, (v) => v >= 4);
      expect(result, [0, 1, 2, 3, 4]);
      expect(probe.cancelled, isTrue, reason: 'the subscription to the source must be cancelled');
    });

    test('returns everything when the stream ends first', () async {
      expect(await takeUntil(Stream.fromIterable(['a', 'b']), (v) => v == 'z'), ['a', 'b']);
    });

    test('an empty stream gives an empty list', () async {
      expect(await takeUntil(const Stream<int>.empty(), (_) => true), isEmpty);
    });

    test('an error event fails the future', () async {
      final source = Stream.fromIterable(['1', 'x', '3']).map(int.parse);
      await expectLater(takeUntil(source, (_) => false), throwsFormatException);
    });
  });

  group('exercise 3: chunked', () {
    test('groups events by size, the last chunk may be shorter', () async {
      final chunks = await chunked(Stream.fromIterable([1, 2, 3, 4, 5, 6, 7]), 3).toList();
      expect(chunks, [
        [1, 2, 3],
        [4, 5, 6],
        [7],
      ]);
    });

    test('no empty chunk when the count divides evenly', () async {
      final chunks = await chunked(Stream.fromIterable([1, 2, 3, 4]), 2).toList();
      expect(chunks, [
        [1, 2],
        [3, 4],
      ]);
    });

    test('an empty source gives no chunks', () async {
      expect(await chunked(const Stream<int>.empty(), 3).toList(), isEmpty);
    });

    test('size 1 wraps every event', () async {
      expect(await chunked(Stream.fromIterable(['a', 'b']), 1).toList(), [
        ['a'],
        ['b'],
      ]);
    });

    test('size below 1 is an ArgumentError', () {
      expect(() => chunked(Stream.fromIterable([1]), 0), throwsArgumentError);
    });

    test('is lazy: nothing is read before listening', () async {
      final probe = Probe();
      final stream = chunked(probe.stream, 2);
      await settle();
      expect(probe.listened, isFalse, reason: 'chunked must not listen to the source by itself');
      await stream.first;
      expect(probe.listened, isTrue);
    });

    test('cancelling the chunks cancels the source', () async {
      final probe = Probe();
      final first = await chunked(probe.stream, 3).first;
      expect(first, [0, 1, 2]);
      await settle();
      expect(probe.cancelled, isTrue, reason: 'first cancels its subscription, and so must chunked');
    });

    test('errors of the source are passed on', () async {
      final source = Stream.fromIterable(['1', '2', 'x']).map(int.parse);
      await expectLater(chunked(source, 5).toList(), throwsFormatException);
    });
  });

  group('exercise 4: Store', () {
    test('a listener gets the current value first, then changes', () async {
      final store = Store<int>(1);
      final seen = <int>[];
      final sub = store.changes.listen(seen.add);
      await settle();
      store.value = 2;
      store.value = 3;
      await settle();
      expect(seen, [1, 2, 3]);
      expect(store.value, 3);
      await sub.cancel();
    });

    test('a late listener starts from the value current when it listens', () async {
      final store = Store<String>('a')..value = 'b';
      final seen = <String>[];
      final sub = store.changes.listen(seen.add);
      await settle();
      store.value = 'c';
      await settle();
      expect(seen, ['b', 'c']);
      await sub.cancel();
    });

    test('several listeners each get every change', () async {
      final store = Store<int>(0);
      final first = <int>[];
      final second = <int>[];
      final a = store.changes.listen(first.add);
      final b = store.changes.listen(second.add);
      await settle();
      store.value = 1;
      await settle();
      expect(first, [0, 1]);
      expect(second, [0, 1]);
      await a.cancel();
      await b.cancel();
    });

    test('setting an equal value sends nothing', () async {
      final store = Store<int>(5);
      final seen = <int>[];
      final sub = store.changes.listen(seen.add);
      await settle();
      store.value = 5;
      store.value = 6;
      store.value = 6;
      await settle();
      expect(seen, [5, 6]);
      await sub.cancel();
    });

    test('a cancelled listener stops getting values, the others go on', () async {
      final store = Store<int>(0);
      final first = <int>[];
      final second = <int>[];
      final a = store.changes.listen(first.add);
      final b = store.changes.listen(second.add);
      await settle();
      await a.cancel();
      store.value = 1;
      await settle();
      expect(first, [0]);
      expect(second, [0, 1]);
      expect(store.hasListeners, isTrue);
      await b.cancel();
      expect(store.hasListeners, isFalse, reason: 'cancelled listeners must be forgotten');
    });

    test('close sends done and forbids changes', () async {
      final store = Store<int>(0);
      final done = Completer<void>();
      store.changes.listen((_) {}, onDone: done.complete);
      await settle();
      await store.close();
      await done.future.timeout(const Duration(seconds: 1));
      expect(() => store.value = 1, throwsStateError);
      expect(store.value, 0);
    });

    test('a listener after close gets the value and done', () async {
      final store = Store<int>(7);
      await store.close();
      expect(await store.changes.toList(), [7]);
    });
  });
}
