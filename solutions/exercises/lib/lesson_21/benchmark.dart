/// The measurements of one [benchmark] run, in microseconds. [samples] must not be empty
/// (an [ArgumentError]).
class BenchmarkResult {
  BenchmarkResult(List<int> samples) : samples = List.unmodifiable(samples) {
    if (samples.isEmpty) throw ArgumentError.value(samples, 'samples', 'must not be empty');
  }

  /// One measurement per measured run, in the order of the runs; unmodifiable.
  final List<int> samples;

  /// The middle measurement; for an even count, the mean of the two middle ones.
  double get median {
    // Sorting a copy keeps [samples] in the order of the runs.
    final sorted = [...samples]..sort();
    final middle = sorted.length ~/ 2;
    return sorted.length.isOdd
        ? sorted[middle].toDouble()
        : (sorted[middle - 1] + sorted[middle]) / 2;
  }

  int get min => samples.reduce((a, b) => a < b ? a : b);
}

/// The current time in microseconds from a monotonic clock.
int systemMicros() => _clock.elapsedMicroseconds;

final _clock = Stopwatch()..start();

/// Exercise 4: measures [body].
///
/// Runs [body] [warmupRuns] times without measuring (JIT warm-up), then [runs] times, measuring
/// each run as the difference of two [nowMicros] readings taken right before and right after it.
/// [runs] must be at least 1 and [warmupRuns] at least 0, otherwise an [ArgumentError].
BenchmarkResult benchmark(
  void Function() body, {
  int warmupRuns = 3,
  int runs = 10,
  int Function() nowMicros = systemMicros,
}) {
  if (runs < 1) throw ArgumentError.value(runs, 'runs', 'must be at least 1');
  if (warmupRuns < 0) throw ArgumentError.value(warmupRuns, 'warmupRuns', 'must not be negative');
  for (var i = 0; i < warmupRuns; i++) {
    body();
  }
  final samples = <int>[];
  for (var i = 0; i < runs; i++) {
    final start = nowMicros();
    body();
    samples.add(nowMicros() - start);
  }
  return BenchmarkResult(samples);
}
