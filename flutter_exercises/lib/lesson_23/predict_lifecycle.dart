import 'package:flutter/widgets.dart';

/// Every lifecycle call of a [LifecycleProbe], in order; tests clear it.
final lifecycleLog = <String>[];

/// Logs each lifecycle method by name: `createState`, `initState`,
/// `didChangeDependencies`, `didUpdateWidget`, `build`, `activate`,
/// `deactivate`, `dispose`. Its [build] reads [Directionality.of].
///
/// Given code: do not change it.
class LifecycleProbe extends StatefulWidget {
  const LifecycleProbe({super.key, this.label = ''});

  final String label;

  @override
  State<LifecycleProbe> createState() => LifecycleProbeState();
}

class LifecycleProbeState extends State<LifecycleProbe> {
  // createState must only construct the State, so the constructor logs it.
  LifecycleProbeState() {
    lifecycleLog.add('createState');
  }

  /// Calls `setState(() {})`, as an event handler of the probe would.
  void refresh() => setState(() {});

  @override
  void initState() {
    super.initState();
    lifecycleLog.add('initState');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    lifecycleLog.add('didChangeDependencies');
  }

  @override
  void didUpdateWidget(LifecycleProbe oldWidget) {
    super.didUpdateWidget(oldWidget);
    lifecycleLog.add('didUpdateWidget');
  }

  @override
  void activate() {
    super.activate();
    lifecycleLog.add('activate');
  }

  @override
  void deactivate() {
    lifecycleLog.add('deactivate');
    super.deactivate();
  }

  @override
  void dispose() {
    lifecycleLog.add('dispose');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    lifecycleLog.add('build');
    return Text(
      '${widget.label} ${Directionality.of(context).name}',
      textDirection: TextDirection.ltr,
    );
  }
}

// Exercise 1. Write the log entries each step adds, in order. Every step
// starts from the tree the previous step left, and the log is cleared
// between steps.

/// 1. `Directionality(ltr, child: LifecycleProbe(label: 'a'))` is pumped
///    into an empty tree.
List<String> get predictedMount =>
    throw UnimplementedError('lesson 23, exercise 1');

/// 2. The same tree is pumped with `LifecycleProbe(label: 'b')`, a new
///    widget object of the same type and without a key.
List<String> get predictedNewConfiguration =>
    throw UnimplementedError('lesson 23, exercise 1');

/// 3. [LifecycleProbeState.refresh] calls `setState(() {})`, then a frame
///    is pumped.
List<String> get predictedSetState =>
    throw UnimplementedError('lesson 23, exercise 1');

/// 4. Only the [Directionality] above changes to rtl; the probe is the same
///    widget object as before.
List<String> get predictedDependencyChange =>
    throw UnimplementedError('lesson 23, exercise 1');

/// 5. The probe gets `key: ValueKey(1)`; nothing else changes.
List<String> get predictedKeyChange =>
    throw UnimplementedError('lesson 23, exercise 1');

/// 6. The probe has a `GlobalKey` and moves under a new [Center] parent.
List<String> get predictedGlobalKeyMove =>
    throw UnimplementedError('lesson 23, exercise 1');

/// 7. The probe is replaced by a `SizedBox`.
List<String> get predictedRemoval =>
    throw UnimplementedError('lesson 23, exercise 1');
