/// The measurements of one [benchmark] run, in microseconds. [samples] must not be empty
/// (an [ArgumentError]).
class BenchmarkResult {
  BenchmarkResult(this.samples) {
    throw UnimplementedError('lesson 21, exercise 4');
  }

  /// One measurement per measured run, in the order of the runs; unmodifiable.
  final List<int> samples;

  /// The middle measurement; for an even count, the mean of the two middle ones.
  double get median {
    throw UnimplementedError('lesson 21, exercise 4');
  }

  int get min {
    throw UnimplementedError('lesson 21, exercise 4');
  }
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
  throw UnimplementedError('lesson 21, exercise 4');
}
