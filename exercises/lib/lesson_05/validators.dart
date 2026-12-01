/// A check of one form field: `null` when [value] is valid, otherwise the message to show.
typedef Validator = String? Function(String value);

// Exercise 5: validators built from functions.
//
// Each factory below returns a Validator; `all` combines them. Messages are exactly as
// documented, the tests compare them.

/// Fails with [message] when the value is empty after trimming.
Validator required({String message = 'required'}) {
  throw UnimplementedError('lesson 05, exercise 5');
}

/// Fails with `'at least N characters'` when the trimmed value is shorter than [length]
/// runes.
Validator minLength(int length) {
  throw UnimplementedError('lesson 05, exercise 5');
}

/// Fails with [message] when [pattern] does not match the whole value.
Validator matchesPattern(RegExp pattern, String message) {
  throw UnimplementedError('lesson 05, exercise 5');
}

/// Runs [validators] in order and returns the first message, or `null` when all pass.
/// The validators after the first failing one are not called.
Validator all(List<Validator> validators) {
  throw UnimplementedError('lesson 05, exercise 5');
}

/// Makes [validator] accept an empty value: an optional field is checked only when filled
/// in.
Validator optional(Validator validator) {
  throw UnimplementedError('lesson 05, exercise 5');
}
