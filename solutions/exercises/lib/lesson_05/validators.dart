/// A check of one form field: `null` when [value] is valid, otherwise the message to show.
typedef Validator = String? Function(String value);

// Exercise 5: validators built from functions.
//
// Each factory below returns a Validator; `all` combines them. Messages are exactly as
// documented, the tests compare them.

/// Fails with [message] when the value is empty after trimming.
Validator required({String message = 'required'}) =>
    (value) => value.trim().isEmpty ? message : null;

/// Fails with `'at least N characters'` when the trimmed value is shorter than [length]
/// runes.
Validator minLength(int length) =>
    (value) => value.trim().runes.length < length
    ? 'at least $length characters'
    : null;

/// Fails with [message] when [pattern] does not match the whole value.
Validator matchesPattern(RegExp pattern, String message) => (value) {
  final match = pattern.matchAsPrefix(value);
  return match != null && match.end == value.length ? null : message;
};

/// Runs [validators] in order and returns the first message, or `null` when all pass.
/// The validators after the first failing one are not called.
Validator all(List<Validator> validators) {
  final checks = List.of(validators);
  return (value) {
    for (final check in checks) {
      final message = check(value);
      if (message != null) return message;
    }
    return null;
  };
}

/// Makes [validator] accept an empty value: an optional field is checked only when filled
/// in.
Validator optional(Validator validator) =>
    (value) => value.trim().isEmpty ? null : validator(value);
