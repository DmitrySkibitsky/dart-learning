// Exercise 1: replace each `throw` with your prediction, then run the tests.

/// The value [lazyCalls] returns. Do not change [lazyCalls].
// map is lazy and does not cache: first calls the lambda once, toList three times, and
// length of a mapped list is the list's length, without calling it.
int get lazyCallsResult => 4;

/// The value of `[1, 2] == [1, 2]`.
// List == compares identity.
bool get listsAreEqual => false;

/// The value of `{[1, 2], [1, 2]}.length`.
// Two distinct list objects: the set keeps both.
int get setOfListsLength => 2;

/// What `print(grid)` prints after
/// `final grid = List.filled(2, <int>[]); grid[0].add(1);`.
// List.filled puts the same list object into every slot.
String get filledGrid => '[[1], [1]]';

/// Is `var x = {};` a `Map` (true) or a `Set` (false)?
bool get emptyBracesIsMap => true;

/// What `print(List.unmodifiable([1, 2]).runtimeType);` prints.
// The parameter is a plain Iterable, so nothing tells the factory the element type.
String get unmodifiableType => 'List<dynamic>';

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
