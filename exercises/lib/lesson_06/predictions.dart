// Exercise 1: replace each `throw` with your prediction, then run the tests.

/// The value [lazyCalls] returns. Do not change [lazyCalls].
int get lazyCallsResult => throw UnimplementedError('lesson 06, exercise 1');

/// The value of `[1, 2] == [1, 2]`.
bool get listsAreEqual => throw UnimplementedError('lesson 06, exercise 1');

/// The value of `{[1, 2], [1, 2]}.length`.
int get setOfListsLength => throw UnimplementedError('lesson 06, exercise 1');

/// What `print(grid)` prints after
/// `final grid = List.filled(2, <int>[]); grid[0].add(1);`.
String get filledGrid => throw UnimplementedError('lesson 06, exercise 1');

/// Is `var x = {};` a `Map` (true) or a `Set` (false)?
bool get emptyBracesIsMap => throw UnimplementedError('lesson 06, exercise 1');

/// What `print(List.unmodifiable([1, 2]).runtimeType);` prints.
String get unmodifiableType =>
    throw UnimplementedError('lesson 06, exercise 1');

int lazyCalls() {
  var calls = 0;
  final doubled = [1, 2, 3].map((n) {
    calls++;
    return n * 2;
  });
  doubled.first;
  doubled.toList();
  doubled.length;
  return calls;
}
