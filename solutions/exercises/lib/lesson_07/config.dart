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

final _key = RegExp(r'^[a-z_][a-z0-9_]*$');

/// Exercise 2a: parses `key = value` lines into a map, keys in file order.
///
/// Lines are trimmed; empty lines and lines starting with `#` are skipped. A line is split
/// at its first `=`; key and value are trimmed, and the value may be empty or contain more
/// `=`. Throws a [ConfigException] with the line number and the message:
/// - `'expected key = value'` when there is no `=`;
/// - `'invalid key "<key>"'` when the key does not match `[a-z_][a-z0-9_]*`;
/// - `'duplicate key "<key>"'` when the key was already set.
Map<String, String> parseConfig(String text) {
  final config = <String, String>{};
  final lines = text.split('\n');
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i].trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    final lineNumber = i + 1;
    final equals = line.indexOf('=');
    if (equals < 0) {
      throw ConfigException('expected key = value', line: lineNumber);
    }
    final key = line.substring(0, equals).trim();
    final value = line.substring(equals + 1).trim();
    if (!_key.hasMatch(key)) {
      throw ConfigException('invalid key "$key"', line: lineNumber);
    }
    if (config.containsKey(key)) {
      throw ConfigException('duplicate key "$key"', line: lineNumber);
    }
    config[key] = value;
  }
  return config;
}

/// Exercise 2b: the `port` setting of [config].
///
/// Throws a [ConfigException] without a line: `'missing port'`; `'port is not a number'`
/// with the [FormatException] of the parse as its [ConfigException.cause]; or
/// `'port out of range: <n>'` outside `1..65535`.
int readPort(Map<String, String> config) {
  final text = config['port'];
  if (text == null) throw ConfigException('missing port');
  final int port;
  try {
    port = int.parse(text);
  } on FormatException catch (e, stackTrace) {
    // Keep the original stack trace: it points at the parse, not at this line.
    Error.throwWithStackTrace(
      ConfigException('port is not a number', cause: e),
      stackTrace,
    );
  }
  if (port < 1 || port > 65535) {
    throw ConfigException('port out of range: $port');
  }
  return port;
}
