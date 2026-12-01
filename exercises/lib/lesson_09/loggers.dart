/// A concrete class, written with no thought of interfaces. Every class in Dart is also an
/// interface, so the classes below can implement it without inheriting anything.
class Logger {
  void log(String message) => print(message);
}

/// Exercise 4a: keeps every message in [lines] instead of printing it.
class MemoryLogger implements Logger {
  final List<String> lines = [];

  @override
  void log(String message) => throw UnimplementedError('lesson 09, exercise 4');
}

/// Exercise 4b: passes every message to [inner], prefixed with `[<prefix>] `.
///
/// Composition: it holds a [Logger] and adds behaviour around it, so it can wrap any logger,
/// including another [PrefixedLogger].
class PrefixedLogger implements Logger {
  final Logger inner;
  final String prefix;

  PrefixedLogger(this.inner, this.prefix);

  @override
  void log(String message) => throw UnimplementedError('lesson 09, exercise 4');
}

/// Exercise 4c: passes every message to all of [targets], in order.
class TeeLogger implements Logger {
  final List<Logger> targets;

  TeeLogger(this.targets);

  @override
  void log(String message) => throw UnimplementedError('lesson 09, exercise 4');
}
