import 'dart:collection';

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
    if (maxEvents < 1) throw ArgumentError.value(maxEvents, 'maxEvents', 'must be at least 1');
    if (window <= Duration.zero) throw ArgumentError.value(window, 'window', 'must be positive');
  }

  final int maxEvents;
  final Duration window;
  final Clock clock;

  /// The times of the allowed events still inside the window, oldest first.
  final _allowed = Queue<DateTime>();

  bool tryAcquire() {
    final now = clock.now();
    _forgetExpired(now);
    if (_allowed.length >= maxEvents) return false;
    _allowed.addLast(now);
    return true;
  }

  Duration get retryAfter {
    final now = clock.now();
    _forgetExpired(now);
    if (_allowed.length < maxEvents) return Duration.zero;
    return _allowed.first.add(window).difference(now);
  }

  void _forgetExpired(DateTime now) {
    while (_allowed.isNotEmpty && !_allowed.first.add(window).isAfter(now)) {
      _allowed.removeFirst();
    }
  }
}
