/// A valid sign-up.
class Signup {
  const Signup(this.email, this.age);

  final String email;
  final int age;
}

/// Thrown by [parseSignup] for input that is not a valid sign-up.
class SignupException implements Exception {
  SignupException(this.problems);

  /// What is wrong, as [signupProblems] lists it; never empty.
  final List<String> problems;

  @override
  String toString() => 'SignupException: ${problems.join('; ')}';
}

/// Exercise 4a: every problem with the input, in this order; empty when it is valid.
///
/// The inputs are trimmed first.
/// - email: `'email: required'` when empty, otherwise `'email: invalid'` unless it has
///   exactly one `@` with something before and after it;
/// - age: `'age: required'` when empty, `'age: not a number'` when it is not an integer,
///   `'age: must be at least 13'`, `'age: must be at most 150'`.
///
/// Invalid input is expected here: report it, do not throw.
List<String> signupProblems(String email, String age) {
  final mail = email.trim();
  final ageText = age.trim();
  final years = int.tryParse(ageText);
  final parts = mail.split('@');
  return [
    if (mail.isEmpty)
      'email: required'
    else if (parts.length != 2 || parts[0].isEmpty || parts[1].isEmpty)
      'email: invalid',
    if (ageText.isEmpty)
      'age: required'
    else if (years == null)
      'age: not a number'
    else if (years < 13)
      'age: must be at least 13'
    else if (years > 150)
      'age: must be at most 150',
  ];
}

/// Exercise 4b: the [Signup], or a [SignupException] with the problems.
Signup parseSignup(String email, String age) {
  final problems = signupProblems(email, age);
  if (problems.isNotEmpty) throw SignupException(problems);
  // signupProblems has checked that the age parses.
  return Signup(email.trim(), int.parse(age.trim()));
}

/// Exercise 4c: the [Signup], or `null` when the input is not valid.
Signup? tryParseSignup(String email, String age) =>
    signupProblems(email, age).isEmpty ? parseSignup(email, age) : null;
