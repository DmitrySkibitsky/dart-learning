import 'package:flutter/widgets.dart';

/// Exercise 4. Lays out [first] and [second] side by side, each half the
/// width and the full height, when the width it is given is at least
/// [breakpoint]; otherwise one above the other, each the full width and half
/// the height. The decision depends on the space the parent gives, not on
/// the window size.
class AdaptivePair extends StatelessWidget {
  const AdaptivePair({
    super.key,
    required this.first,
    required this.second,
    this.breakpoint = 600,
  });

  final Widget first;
  final Widget second;

  /// In logical pixels.
  final double breakpoint;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final children = [Expanded(child: first), Expanded(child: second)];
        return constraints.maxWidth >= breakpoint
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              );
      },
    );
  }
}
