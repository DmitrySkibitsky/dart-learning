/// Exercise 1, part A. A `StatefulWidget` calls `setState` three times (with a frame after each).
/// Its `build` returns `Column(children: [const Expensive(), Expensive()])`, where `Expensive`
/// is a `StatelessWidget` with a `const` constructor that counts its builds. How many times did
/// each of the two `Expensive` widgets build, counting the first frame? Answer as
/// `(constOne, nonConstOne)`.
(int, int) rebuildsWithAndWithoutConst() => throw UnimplementedError('lesson 31, exercise 1');

/// Exercise 1, part B. A `ValueListenableBuilder` listens to `counter`, gets `Expensive()` as its
/// `child` and builds `Row(children: [Text('$value'), child!])`. `counter.value` changes three
/// times (with a frame after each). How many times did the `builder` run, and how
/// many times did `Expensive` build? Answer as `(builderRuns, expensiveBuilds)`.
(int, int) valueListenableBuilderRuns() => throw UnimplementedError('lesson 31, exercise 1');

/// Exercise 1, part C. In the 800×600 test window,
/// `ListView.builder(itemCount: 100000, itemExtent: 50, itemBuilder: ...)` fills the screen.
/// How many items did `itemBuilder` build for the first frame?
int lazyListItemsBuilt() => throw UnimplementedError('lesson 31, exercise 1');

/// Exercise 1, part D. A `CustomPaint` gets a new painter object on every rebuild, with a
/// different colour each time, but the painter's `shouldRepaint` always returns false. The
/// parent rebuilds; the size stays the same. Does `paint` run again?
bool repaintsWhenShouldRepaintIsFalse() => throw UnimplementedError('lesson 31, exercise 1');
