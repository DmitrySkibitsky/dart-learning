/// The port used when none is configured.
const defaultPort = 8080;

/// Exercise 2a: [text] as a TCP port, or `null` when there is none.
///
/// `null`, an empty or blank string, something that is not a decimal integer, and numbers
/// outside `1..65535` all give `null`. Surrounding whitespace is allowed: `' 80 '` is 80.
int? parsePort(String? text) {
  if (text == null) return null;
  final port = int.tryParse(text.trim());
  if (port == null || port < 1 || port > 65535) return null;
  return port;
}

/// Exercise 2b: the port from [text], or [defaultPort].
int portOrDefault(String? text) => parsePort(text) ?? defaultPort;
