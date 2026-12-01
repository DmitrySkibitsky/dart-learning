import 'package:flutter/widgets.dart';

/// Exercise 2. Provides a counter to the subtree below it.
///
/// - [of] returns the nearest [CounterScope] above `context` and makes
///   `context` rebuild when [count] changes; it throws a [FlutterError]
///   whose message names `CounterScope` when there is none.
/// - [maybeOf] does the same but returns `null` when there is none.
/// - Dependents are notified only when [count] changes, not when only
///   [increment] is a new closure.
class CounterScope extends InheritedWidget {
  const CounterScope({
    super.key,
    required this.count,
    required this.increment,
    required super.child,
  });

  final int count;
  final VoidCallback increment;

  static CounterScope? maybeOf(BuildContext context) {
    throw UnimplementedError('lesson 25, exercise 2');
  }

  static CounterScope of(BuildContext context) {
    throw UnimplementedError('lesson 25, exercise 2');
  }

  @override
  bool updateShouldNotify(CounterScope oldWidget) {
    throw UnimplementedError('lesson 25, exercise 2');
  }
}

/// Exercise 2. Owns the count (starting at [initial]) and provides it with a
/// [CounterScope] above [child]; `increment` adds one.
class CounterHost extends StatefulWidget {
  const CounterHost({super.key, this.initial = 0, required this.child});

  final int initial;
  final Widget child;

  @override
  State<CounterHost> createState() => _CounterHostState();
}

class _CounterHostState extends State<CounterHost> {
  @override
  Widget build(BuildContext context) {
    throw UnimplementedError('lesson 25, exercise 2');
  }
}

/// Exercise 3. A whole counter in one widget: a [CounterHost] starting at
/// [initial], and under it a `Text('count: N')` that increments the counter
/// when tapped. Read the count with [CounterScope.of].
class SelfContainedCounter extends StatelessWidget {
  const SelfContainedCounter({super.key, this.initial = 0});

  final int initial;

  @override
  Widget build(BuildContext context) {
    throw UnimplementedError('lesson 25, exercise 3');
  }
}
