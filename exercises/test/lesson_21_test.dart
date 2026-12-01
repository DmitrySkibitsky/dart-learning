import 'dart:typed_data';

import 'package:dart_course/lesson_21/benchmark.dart';
import 'package:dart_course/lesson_21/interner.dart';
import 'package:dart_course/lesson_21/moving_average.dart';
import 'package:dart_course/lesson_21/predict_identical.dart';
import 'package:test/test.dart';

/// A value with == by content, so that equal values can be different objects.
class Key {
  Key(this.id);
  final int id;

  @override
  bool operator ==(Object other) => other is Key && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Naive O(n * window) moving average to compare with.
List<double> naiveAverage(List<double> data, int window) => [
  for (var i = 0; i + window <= data.length; i++)
    data.sublist(i, i + window).reduce((a, b) => a + b) / window,
];

void main() {
  group('exercise 1: predict identical', () {
    test('the prediction matches the scenario', () {
      final actual = scenarioIdentical();
      final predicted = predictIdentical();
      expect(predicted, hasLength(actual.length), reason: 'one bool per line of the scenario');
      for (var i = 0; i < actual.length; i++) {
        expect(predicted[i], actual[i], reason: 'line ${i + 1} of the scenario');
      }
    });
  });

  group('exercise 2: Interner', () {
    test('equal strings built at run time become one object', () {
      final interner = Interner<String>();
      final parts = ['ab', 'c'];
      final a = interner.intern('${parts[0]}${parts[1]}');
      final b = interner.intern(parts.join());
      expect(a, 'abc');
      expect(identical(a, b), isTrue, reason: 'intern must return the first equal value');
    });

    test('returns the first value it saw', () {
      final interner = Interner<Key>();
      final first = Key(1);
      expect(identical(interner.intern(first), first), isTrue);
      expect(identical(interner.intern(Key(1)), first), isTrue);
    });

    test('different values stay different', () {
      final interner = Interner<Key>();
      final one = interner.intern(Key(1));
      final two = interner.intern(Key(2));
      expect(identical(one, two), isFalse);
      expect(interner.length, 2);
    });

    test('length counts distinct values', () {
      final interner = Interner<Key>();
      for (var i = 0; i < 100; i++) {
        interner.intern(Key(i % 10));
      }
      expect(interner.length, 10);
    });
  });

  group('exercise 3: movingAverage', () {
    test('averages every window', () {
      final result = movingAverage(Float64List.fromList([1, 2, 3, 4, 5]), 2);
      expect(result, [1.5, 2.5, 3.5, 4.5]);
    });

    test('returns a Float64List', () {
      expect(movingAverage(Float64List.fromList([1, 2]), 1), isA<Float64List>());
    });

    test('a window of 1 copies the data', () {
      expect(movingAverage(Float64List.fromList([3, 1, 4]), 1), [3, 1, 4]);
    });

    test('a window of the whole list gives one average', () {
      expect(movingAverage(Float64List.fromList([2, 4, 6, 8]), 4), [5]);
    });

    test('matches the naive computation on a long input', () {
      final data = Float64List.fromList([for (var i = 0; i < 2000; i++) (i * 37 % 101) / 7]);
      final expected = naiveAverage(data, 50);
      final result = movingAverage(data, 50);
      expect(result, hasLength(expected.length));
      for (var i = 0; i < expected.length; i++) {
        // Rounding errors accumulate in a running sum, so equality would be too strict.
        expect(result[i], closeTo(expected[i], 1e-9), reason: 'element $i');
      }
    });

    test('a bad window is an ArgumentError', () {
      final data = Float64List.fromList([1, 2, 3]);
      expect(() => movingAverage(data, 0), throwsArgumentError);
      expect(() => movingAverage(data, 4), throwsArgumentError);
    });
  });

  group('exercise 4: benchmark', () {
    /// A fake clock: each run of the body moves it by the next duration in [durations].
    late int now;
    late List<int> durations;
    late int calls;

    void body() {
      now += durations[calls % durations.length];
      calls++;
    }

    setUp(() {
      now = 1000;
      calls = 0;
    });

    test('warm-up runs are executed but not measured', () {
      durations = [500, 500, 10, 20, 30];
      final result = benchmark(body, warmupRuns: 2, runs: 3, nowMicros: () => now);
      expect(calls, 5);
      expect(result.samples, [10, 20, 30], reason: 'the two slow warm-up runs must be skipped');
    });

    test('samples keep the order of the runs and cannot be changed', () {
      durations = [30, 10, 20];
      final result = benchmark(body, warmupRuns: 0, runs: 3, nowMicros: () => now);
      expect(result.samples, [30, 10, 20]);
      expect(result.median, 20);
      expect(result.samples, [30, 10, 20], reason: 'computing the median must not sort samples');
      expect(() => result.samples.add(1), throwsUnsupportedError);
    });

    test('median of an odd count is the middle sample', () {
      expect(BenchmarkResult([5, 1, 9, 3, 7]).median, 5);
    });

    test('median of an even count is the mean of the middle two', () {
      expect(BenchmarkResult([4, 1, 3, 2]).median, 2.5);
    });

    test('min is the smallest sample', () {
      expect(BenchmarkResult([7, 3, 9]).min, 3);
    });

    test('the median is robust to one outlier, unlike the mean', () {
      durations = [100, 100, 100, 100, 100000];
      final result = benchmark(body, warmupRuns: 0, runs: 5, nowMicros: () => now);
      expect(result.median, 100);
    });

    test('defaults: 3 warm-up runs and 10 measured runs', () {
      durations = [1];
      final result = benchmark(body, nowMicros: () => now);
      expect(calls, 13);
      expect(result.samples, hasLength(10));
    });

    test('the real clock gives non-negative samples', () {
      final result = benchmark(() {}, warmupRuns: 1, runs: 3);
      expect(result.samples, everyElement(greaterThanOrEqualTo(0)));
    });

    test('bad arguments are ArgumentErrors', () {
      expect(() => benchmark(() {}, runs: 0), throwsArgumentError);
      expect(() => benchmark(() {}, warmupRuns: -1), throwsArgumentError);
      expect(() => BenchmarkResult([]), throwsArgumentError);
    });
  });
}
