/// A problem in a configuration file.
class ConfigException implements Exception {
  ConfigException(this.message, {this.line, this.cause});

  final String message;

  /// The 1-based line the problem is on, when it belongs to one line.
  final int? line;

  /// The lower-level exception that led to this one, if any.
  final Object? cause;

  @override
  String toString() =>
      'ConfigException${line == null ? '' : ' at line $line'}: $message';
}

/// Exercise 2a: parses `key = value` lines into a map, keys in file order.
///
/// Lines are trimmed; empty lines and lines starting with `#` are skipped. A line is split
/// at its first `=`; key and value are trimmed, and the value may be empty or contain more
/// `=`. Throws a [ConfigException] with the line number and the message:
/// - `'expected key = value'` when there is no `=`;
/// - `'invalid key "<key>"'` when the key does not match `[a-z_][a-z0-9_]*`;
/// - `'duplicate key "<key>"'` when the key was already set.
Map<String, String> parseConfig(String text) {
  throw UnimplementedError('lesson 07, exercise 2');
}

/// Exercise 2b: the `port` setting of [config].
///
/// Throws a [ConfigException] without a line: `'missing port'`; `'port is not a number'`
/// with the [FormatException] of the parse as its [ConfigException.cause]; or
/// `'port out of range: <n>'` outside `1..65535`.
int readPort(Map<String, String> config) {
  throw UnimplementedError('lesson 07, exercise 2');
}
