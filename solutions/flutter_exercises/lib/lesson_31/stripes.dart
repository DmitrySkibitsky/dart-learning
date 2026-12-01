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
  RenderStripes createRenderObject(BuildContext context) =>
      RenderStripes(count: count, stripeHeight: stripeHeight, even: even, odd: odd);

  @override
  void updateRenderObject(BuildContext context, RenderStripes renderObject) {
    renderObject
      ..count = count
      ..stripeHeight = stripeHeight
      ..even = even
      ..odd = odd;
  }
}

class RenderStripes extends RenderBox {
  RenderStripes({
    required this._count,
    required this._stripeHeight,
    required this._even,
    required this._odd,
  });

  int get count => _count;
  int _count;
  set count(int value) {
    if (value == _count) return;
    _count = value;
    markNeedsLayout();
  }

  double get stripeHeight => _stripeHeight;
  double _stripeHeight;
  set stripeHeight(double value) {
    if (value == _stripeHeight) return;
    _stripeHeight = value;
    markNeedsLayout();
  }

  Color get even => _even;
  Color _even;
  set even(Color value) {
    if (value == _even) return;
    _even = value;
    markNeedsPaint();
  }

  Color get odd => _odd;
  Color _odd;
  set odd(Color value) {
    if (value == _odd) return;
    _odd = value;
    markNeedsPaint();
  }

  @override
  void performLayout() {
    final width = constraints.hasBoundedWidth ? constraints.maxWidth : 100.0;
    size = constraints.constrain(Size(width, count * stripeHeight));
  }

  @override
  bool hitTestSelf(Offset position) => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    final canvas = context.canvas;
    canvas.save();
    canvas.clipRect(offset & size);
    final even = Paint()..color = _even;
    final odd = Paint()..color = _odd;
    for (var i = 0; i < count; i++) {
      final top = offset.dy + i * stripeHeight;
      if (top >= offset.dy + size.height) break;
      canvas.drawRect(
        Rect.fromLTWH(offset.dx, top, size.width, stripeHeight),
        i.isEven ? even : odd,
      );
    }
    canvas.restore();
  }
}
