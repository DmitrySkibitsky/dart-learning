/// The port used when none is configured.
const defaultPort = 8080;

/// Exercise 2a: [text] as a TCP port, or `null` when there is none.
///
/// `null`, an empty or blank string, something that is not a decimal integer, and numbers
/// outside `1..65535` all give `null`. Surrounding whitespace is allowed: `' 80 '` is 80.
int? parsePort(String? text) {
  throw UnimplementedError('lesson 04, exercise 2');
}

/// Exercise 2b: the port from [text], or [defaultPort].
int portOrDefault(String? text) {
  throw UnimplementedError('lesson 04, exercise 2');
}
