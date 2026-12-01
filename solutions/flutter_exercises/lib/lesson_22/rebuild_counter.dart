import 'package:flutter/widgets.dart';

/// Stands for an expensive subtree: counts how often its [build] runs.
///
/// Given code: do not change it.
class ExpensiveBanner extends StatelessWidget {
  const ExpensiveBanner({super.key, this.label = 'banner'});

  final String label;

  /// How many times any [ExpensiveBanner] was built; tests reset it.
  static int builds = 0;

  @override
  Widget build(BuildContext context) {
    builds++;
    return Text(label);
  }
}

/// Exercise 3. A [Column] with an [ExpensiveBanner] (default label) and a
/// `Text('clicks: N')`; a tap on that text increments N. Tapping must not
/// build the banner again.
class ClickCounter extends StatefulWidget {
  const ClickCounter({super.key});

  @override
  State<ClickCounter> createState() => _ClickCounterState();
}

class _ClickCounterState extends State<ClickCounter> {
  int _clicks = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const ExpensiveBanner(),
        GestureDetector(
          onTap: () => setState(() => _clicks++),
          child: Text('clicks: $_clicks'),
        ),
      ],
    );
  }
}

/// Exercise 3. The same counter, but the expensive part comes from the
/// parent as [child] and need not be `const`: a [Column] with [child] and a
/// tappable `Text('clicks: N')`. Tapping must not build [child] again.
class ClickCounterWithChild extends StatefulWidget {
  const ClickCounterWithChild({super.key, required this.child});

  final Widget child;

  @override
  State<ClickCounterWithChild> createState() => _ClickCounterWithChildState();
}

class _ClickCounterWithChildState extends State<ClickCounterWithChild> {
  int _clicks = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        widget.child,
        GestureDetector(
          onTap: () => setState(() => _clicks++),
          child: Text('clicks: $_clicks'),
        ),
      ],
    );
  }
}
