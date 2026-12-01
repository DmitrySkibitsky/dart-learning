// Exercise 1: replace each `throw` with your prediction, then run the tests.
// Answer without running the expressions first; the tests compute the real values.

/// The value of `7 / 2`.
// `/` always returns a double.
num get sevenSlashTwo => 3.5;

/// The value of `-7 ~/ 2`.
// `~/` truncates toward zero.
int get minusSevenTildeSlashTwo => -3;

/// The value of `-7 % 3`.
// `%` is the Euclidean modulo: never negative for a positive divisor.
int get minusSevenModThree => 2;

/// The value of `(-2.5).round()`.
// Halves round away from zero.
int get roundMinusTwoAndAHalf => -3;

/// What `var list = []; print(list.runtimeType);` prints.
// Nothing to infer the element type from.
String get typeOfEmptyList => 'List<dynamic>';

/// What `var list = [1, 2.5]; print(list.runtimeType);` prints.
// The closest common supertype of int and double.
String get typeOfMixedList => 'List<num>';

/// The value of `'😀'.length`.
// length counts UTF-16 code units; U+1F600 is a surrogate pair.
int get emojiLength => 2;

/// The value of `0.1 + 0.2 == 0.3`.
bool get pointOnePlusPointTwo => false;

/// The value of `identical(const [1, 2], const [1, 2])`.
// Equal constants are canonicalized into one object.
bool get constListsIdentical => true;

/// The value of `9223372036854775807 + 1` on the Dart VM.
// 64-bit two's complement wraps around.
int get maxIntPlusOne => -9223372036854775808;
