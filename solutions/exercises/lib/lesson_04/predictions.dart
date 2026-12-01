// Exercise 1: replace each `throw` with your prediction, then run the tests.

/// With `final ages = <String, int>{'ann': 30};`: the static type of `ages['bob']`, as you
/// would write it in code.
// The key may be missing, so `[]` on a Map always returns a nullable value.
String get typeOfMapLookup => 'int?';

/// With `String? s;` (null): the value of `s?.length ?? -1`.
int get nullAwareDefault => -1;

/// Does this method compile? (`name` is a public field `String? name;` of the same class.)
///
/// ```dart
/// int nameLength() {
///   if (name != null) return name.length;
///   return 0;
/// }
/// ```
// A subclass may override the field with a getter, and a setter call between the check and
// the use may change it: public fields never promote.
bool get publicFieldPromotes => false;

/// Does the same method compile when the field is `final String? _name;` and the method
/// uses `_name`? (No other class in the library declares `_name`.)
// Since Dart 3.2 private final fields promote: the whole library is visible to the compiler.
bool get privateFinalFieldPromotes => true;

/// Does this compile?
///
/// ```dart
/// late final int x;
/// x = 1;
/// x = 2;
/// ```
// Flow analysis sees that x is definitely assigned before the second assignment.
bool get lateFinalLocalAssignedTwiceCompiles => false;

/// What `print(e)` prints for the error `e` thrown by `String? s; s!.length;`.
String get bangOnNullMessage => 'Null check operator used on a null value';
