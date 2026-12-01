/// Exercise 1, part A. A button's `onPressed` awaits `Future.delayed(const Duration(seconds: 1))`
/// and then shows "done". The test taps it, then calls `tester.pump()`,
/// `tester.pump(const Duration(milliseconds: 500))` and once more
/// `tester.pump(const Duration(milliseconds: 500))`, checking after each whether "done" is on
/// screen. What are the three answers?
List<bool> doneVisibleAfterPumps() => throw UnimplementedError('lesson 30, exercise 1');

/// Exercise 1, part B. The screen shows a `CircularProgressIndicator`, which spins forever. Does
/// `await tester.pumpAndSettle()` throw?
bool pumpAndSettleThrowsWithSpinner() => throw UnimplementedError('lesson 30, exercise 1');

/// Exercise 1, part C. `IndexedStack(index: 0, children: [Text('first'), Text('second')])`:
/// how many widgets does `find.text('second')` find?
int hiddenIndexedStackChildrenFound() => throw UnimplementedError('lesson 30, exercise 1');

/// Exercise 1, part D. Without any setup, how large is the test window in logical pixels, as
/// `(width, height)`?
(double, double) testViewLogicalSize() => throw UnimplementedError('lesson 30, exercise 1');
