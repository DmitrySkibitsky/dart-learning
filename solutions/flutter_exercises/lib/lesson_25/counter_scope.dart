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

  static CounterScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CounterScope>();

  static CounterScope of(BuildContext context) {
    final scope = maybeOf(context);
    if (scope == null) {
      throw FlutterError(
        'CounterScope.of() was called with a context that has no '
        'CounterScope above it.',
      );
    }
    return scope;
  }

  @override
  bool updateShouldNotify(CounterScope oldWidget) => count != oldWidget.count;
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
  late int _count = widget.initial;

  @override
  Widget build(BuildContext context) {
    return CounterScope(
      count: _count,
      increment: () => setState(() => _count++),
      child: widget.child,
    );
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
    return CounterHost(
      initial: initial,
      child: Builder(
        builder: (context) {
          final scope = CounterScope.of(context);
          return GestureDetector(
            onTap: scope.increment,
            child: Text('count: ${scope.count}'),
          );
        },
      ),
    );
  }
}
