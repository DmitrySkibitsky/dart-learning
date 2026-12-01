/// The source of the current time, so that tests can control it.
abstract interface class Clock {
  DateTime now();
}

/// The real time.
class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}

/// Exercise 3: allows at most [maxEvents] events in any sliding [window] of time.
///
/// - [tryAcquire] returns true and counts the event when fewer than [maxEvents] events were
///   allowed during the last [window]; otherwise it returns false and counts nothing.
/// - An event allowed at time `t` stops counting at `t + window` (exactly then, not later).
/// - [retryAfter] is how long to wait until [tryAcquire] would succeed: [Duration.zero] when it
///   would succeed now.
/// - The time comes from [clock]. [maxEvents] below 1 or a [window] that is not positive is an
///   [ArgumentError].
class RateLimiter {
  RateLimiter({
    required this.maxEvents,
    required this.window,
    this.clock = const SystemClock(),
  }) {
    throw UnimplementedError('lesson 20, exercise 3');
  }

  final int maxEvents;
  final Duration window;
  final Clock clock;

  bool tryAcquire() {
    throw UnimplementedError('lesson 20, exercise 3');
  }

  Duration get retryAfter {
    throw UnimplementedError('lesson 20, exercise 3');
  }
}
