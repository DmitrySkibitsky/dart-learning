import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// An expensive subtree. Given code: do not change it.
class HeavyPanel extends StatelessWidget {
  const HeavyPanel({super.key, required this.title, required this.onBuild});

  final String title;
  final VoidCallback onBuild;

  @override
  Widget build(BuildContext context) {
    onBuild();
    return Column(children: [Text(title), for (var i = 0; i < 100; i++) Text('row $i')]);
  }
}

/// Exercise 2. A page with a ticking counter and an expensive panel.
///
/// - Shows `Text('Elapsed: <n>s')`, starting at 0 and growing by one every second.
/// - Shows `HeavyPanel(title: title, onBuild: onHeavyBuild)`, which must build once and again
///   only when [title] changes, not on every tick.
/// - Leaves no running timer behind when it leaves the tree.
class TickerPage extends StatelessWidget {
  const TickerPage({super.key, required this.title, required this.onHeavyBuild});

  final String title;
  final VoidCallback onHeavyBuild;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        children: [
          const _Elapsed(),
          HeavyPanel(title: title, onBuild: onHeavyBuild),
        ],
      ),
    );
  }
}

/// Owns the timer, so that only this small widget rebuilds on a tick.
class _Elapsed extends StatefulWidget {
  const _Elapsed();

  @override
  State<_Elapsed> createState() => _ElapsedState();
}

class _ElapsedState extends State<_Elapsed> {
  late final Timer _timer;
  var _seconds = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _seconds++));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Text('Elapsed: ${_seconds}s');
}
