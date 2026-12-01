// Exercise 1: replace each `throw` with your prediction, then run the tests.
// Answer without running the code first.

/// The value of `-3.7.floor()`.
int get minusFloor => throw UnimplementedError('lesson 03, exercise 1');

/// With `int? a;` (so `a` is null): the value of `a ?? 1 + 2`.
int get nullAwarePrecedence =>
    throw UnimplementedError('lesson 03, exercise 1');

/// With `var i = 5;`: the value of `i++ + ++i`.
int get incrementSum => throw UnimplementedError('lesson 03, exercise 1');

/// The value of `(StringBuffer()..write('ab')..write('c')).length`.
int get cascadeLength => throw UnimplementedError('lesson 03, exercise 1');

/// The value of `-7.5 % 2`.
double get negativeDoubleModulo =>
    throw UnimplementedError('lesson 03, exercise 1');

/// The lines [printSwitch] prints for `printSwitch(1)`, in order.
List<String> get switchLines =>
    throw UnimplementedError('lesson 03, exercise 1');

/// The lines [printLoops] prints, in order.
List<String> get loopLines => throw UnimplementedError('lesson 03, exercise 1');

/// The code [switchLines] is about. Do not change it.
void printSwitch(int n, void Function(String) print) {
  switch (n) {
    case 0:
    case 1:
      print('small');
    case 2:
      print('two');
    default:
      print('other');
  }
  print('end');
}

/// The code [loopLines] is about. Do not change it.
void printLoops(void Function(String) print) {
  outer:
  for (var i = 0; i < 3; i++) {
    for (var j = 0; j < 3; j++) {
      if (j == 1) continue outer;
      if (i == 2) break outer;
      print('$i$j');
    }
  }
  print('done');
}
