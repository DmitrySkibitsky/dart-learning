// Exercise 1: replace each `throw` with your prediction, then run the tests.
// Answer without running the code first.

/// The value of `-3.7.floor()`.
// Member access binds tighter than unary minus: -(3.7.floor()).
int get minusFloor => -3;

/// With `int? a;` (so `a` is null): the value of `a ?? 1 + 2`.
// `??` has lower precedence than `+`: a ?? (1 + 2).
int get nullAwarePrecedence => 3;

/// With `var i = 5;`: the value of `i++ + ++i`.
// i++ gives 5 and makes i 6; ++i makes it 7 and gives 7.
int get incrementSum => 12;

/// The value of `(StringBuffer()..write('ab')..write('c')).length`.
// A cascade evaluates to its receiver, the buffer holding 'abc'.
int get cascadeLength => 3;

/// The value of `-7.5 % 2`.
// `%` is the Euclidean modulo for doubles too: -7.5 = -4 * 2 + 0.5.
double get negativeDoubleModulo => 0.5;

/// The lines [printSwitch] prints for `printSwitch(1)`, in order.
// An empty case shares the next body; a non-empty case never falls through.
List<String> get switchLines => ['small', 'end'];

/// The lines [printLoops] prints, in order.
// `continue outer` skips to the next i; at i == 2 the j == 0 step breaks out of both.
List<String> get loopLines => ['00', '10', 'done'];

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
