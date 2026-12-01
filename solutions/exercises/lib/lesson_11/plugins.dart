// Exercise 3: code in a second library, against plugin_api.dart. Import it, declare the
// classes you need here, and let the class modifiers there decide how.

import 'plugin_api.dart';

// `extends Clock` would not compile: Clock is an interface class.
class _FixedClock implements Clock {
  final DateTime _time;
  _FixedClock(this._time);

  @override
  DateTime now() => _time;
}

// Plugin is base, so a subclass must be base, final or sealed; final also stops anyone
// from extending this one.
final class _Greeter extends Plugin {
  _Greeter(Registry registry) : super('greeter', registry);

  @override
  String handle(Event event) => switch (event) {
    Started(:final at) => 'started at ${_two(at.hour)}:${_two(at.minute)}',
    Message(:final text) => 'echo: $text',
    Stopped() => 'bye',
  };

  static String _two(int n) => n.toString().padLeft(2, '0');
}

final class _Uptime extends Plugin {
  final Clock _clock;
  DateTime? _startedAt;

  _Uptime(Registry registry, this._clock) : super('uptime', registry);

  @override
  String handle(Event event) {
    if (event is Started) {
      _startedAt = event.at;
      return 'up';
    }
    final startedAt = _startedAt;
    if (startedAt == null) return 'down';
    return 'up ${_clock.now().difference(startedAt).inSeconds} s';
  }
}

/// Exercise 3a: a [Clock] whose [Clock.now] always returns [time].
Clock fixedClock(DateTime time) => _FixedClock(time);

/// Exercise 3b: a plugin named `greeter`, registered in [registry], that answers:
///
/// - [Started]: `started at HH:MM` (two digits each, from [Started.at]);
/// - [Message]: `echo: <text>`;
/// - [Stopped]: `bye`.
///
/// Use an exhaustive `switch` over [Event], without `default` or `_`.
Plugin greeter(Registry registry) => _Greeter(registry);

/// Exercise 3c: a plugin named `uptime` that answers [Started] with `up`, and any other
/// event with how long ago the last [Started] was, according to [clock]: `up 90 s`.
/// Before any [Started] it answers `down`.
Plugin uptime(Registry registry, Clock clock) => _Uptime(registry, clock);
