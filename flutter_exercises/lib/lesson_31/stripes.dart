import 'package:flutter/widgets.dart';

/// Exercise 4. Paints [count] horizontal stripes of [stripeHeight] logical pixels, alternating
/// [even] (the first) and [odd] colours.
///
/// Its render object, [RenderStripes]:
/// - wants the full available width (or 100 when the width is unbounded) and
///   `count * stripeHeight` of height, constrained to the incoming constraints;
/// - paints one rectangle per stripe, clipped to its size, from the top;
/// - when [count] or [stripeHeight] changes, needs a new layout; when only a colour changes,
///   needs only a repaint; setting the same value again needs neither;
/// - counts as hit everywhere inside its size.
class Stripes extends LeafRenderObjectWidget {
  const Stripes({
    super.key,
    required this.count,
    this.stripeHeight = 10,
    this.even = const Color(0xFFEEEEEE),
    this.odd = const Color(0xFFBDBDBD),
  });

  final int count;
  final double stripeHeight;
  final Color even;
  final Color odd;

  @override
  RenderStripes createRenderObject(BuildContext context) => throw UnimplementedError('lesson 31, exercise 4');

  @override
  void updateRenderObject(BuildContext context, RenderStripes renderObject) => throw UnimplementedError('lesson 31, exercise 4');
}

/// Exercise 4. Design its fields, setters, layout, painting and hit testing.
class RenderStripes extends RenderBox {
  Color get even => throw UnimplementedError('lesson 31, exercise 4');
  set even(Color value) => throw UnimplementedError('lesson 31, exercise 4');

  Color get odd => throw UnimplementedError('lesson 31, exercise 4');
  set odd(Color value) => throw UnimplementedError('lesson 31, exercise 4');

  int get count => throw UnimplementedError('lesson 31, exercise 4');
  set count(int value) => throw UnimplementedError('lesson 31, exercise 4');

  double get stripeHeight => throw UnimplementedError('lesson 31, exercise 4');
  set stripeHeight(double value) => throw UnimplementedError('lesson 31, exercise 4');
}
