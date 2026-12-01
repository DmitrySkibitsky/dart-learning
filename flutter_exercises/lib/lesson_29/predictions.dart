/// Exercise 1, part A. A `StatefulWidget` builds
/// `FutureBuilder(future: load(), builder: ...)`, calling `load()` right in `build`. The test
/// pumps it once and then calls `setState` on it three times, pumping after each. How many
/// times has `load` run?
int loadCallsWithFutureInBuild() => throw UnimplementedError('lesson 29, exercise 1');

/// Exercise 1, part B. `FutureBuilder<int>(future: Future.value(42), builder: ...)`: the future
/// is already complete when the widget is built. What does the builder get in the very first
/// frame: `snapshot.connectionState.name` and `snapshot.data`, written as `'<state>:<data>'`
/// (for example `'active:7'` or `'none:null'`)?
String firstFrameOfCompletedFuture() => throw UnimplementedError('lesson 29, exercise 1');

/// Exercise 1, part C. `StreamBuilder<int>(stream: Stream.fromIterable([1, 2, 3]), ...)` is
/// pumped, then one more frame is pumped. List every `'<state>:<data>'` the builder got, in
/// order.
List<String> streamBuilderFrames() => throw UnimplementedError('lesson 29, exercise 1');

/// Exercise 1, part D. A Riverpod `FutureProvider<int>` has loaded the value 1. Then
/// `ref.invalidate` is called on it, and before the new value arrives the widget renders
/// `value.when(data: (d) => 'data:$d', error: (e, s) => 'error', loading: () => 'loading')`.
/// What does it render?
String whenWhileRefreshing() => throw UnimplementedError('lesson 29, exercise 1');

/// Exercise 1, part E. A `FutureProvider` throws `Exception('offline')` on every call; the
/// `ProviderScope` uses Riverpod's default retry. Right after the first failure, what does
/// the same `when` render: `'loading'` or `'error'`?
String whenAfterFirstFailure() => throw UnimplementedError('lesson 29, exercise 1');
