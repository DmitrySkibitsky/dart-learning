// Exercise 3: code in a second library, against plugin_api.dart. Import it, declare the
// classes you need here, and let the class modifiers there decide how.

import 'plugin_api.dart';

/// Exercise 3a: a [Clock] whose [Clock.now] always returns [time].
Clock fixedClock(DateTime time) {
  throw UnimplementedError('lesson 11, exercise 3');
}

/// Exercise 3b: a plugin named `greeter`, registered in [registry], that answers:
///
/// - [Started]: `started at HH:MM` (two digits each, from [Started.at]);
/// - [Message]: `echo: <text>`;
/// - [Stopped]: `bye`.
///
/// Use an exhaustive `switch` over [Event], without `default` or `_`.
Plugin greeter(Registry registry) {
  throw UnimplementedError('lesson 11, exercise 3');
}

/// Exercise 3c: a plugin named `uptime` that answers [Started] with `up`, and any other
/// event with how long ago the last [Started] was, according to [clock]: `up 90 s`.
/// Before any [Started] it answers `down`.
Plugin uptime(Registry registry, Clock clock) {
  throw UnimplementedError('lesson 11, exercise 3');
}
