// Exercise 1: replace each `throw` with your prediction, then run the tests.

/// With `final ages = <String, int>{'ann': 30};`: the static type of `ages['bob']`, as you
/// would write it in code.
String get typeOfMapLookup => throw UnimplementedError('lesson 04, exercise 1');

/// With `String? s;` (null): the value of `s?.length ?? -1`.
int get nullAwareDefault => throw UnimplementedError('lesson 04, exercise 1');

/// Does this method compile? (`name` is a public field `String? name;` of the same class.)
///
/// ```dart
/// int nameLength() {
///   if (name != null) return name.length;
///   return 0;
/// }
/// ```
bool get publicFieldPromotes =>
    throw UnimplementedError('lesson 04, exercise 1');

/// Does the same method compile when the field is `final String? _name;` and the method
/// uses `_name`? (No other class in the library declares `_name`.)
bool get privateFinalFieldPromotes =>
    throw UnimplementedError('lesson 04, exercise 1');

/// Does this compile?
///
/// ```dart
/// late final int x;
/// x = 1;
/// x = 2;
/// ```
bool get lateFinalLocalAssignedTwiceCompiles =>
    throw UnimplementedError('lesson 04, exercise 1');

/// What `print(e)` prints for the error `e` thrown by `String? s; s!.length;`.
String get bangOnNullMessage =>
    throw UnimplementedError('lesson 04, exercise 1');
