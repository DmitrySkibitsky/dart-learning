import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Exercise 3. Paints [values] as vertical bars of [color].
///
/// - The bars split the width equally, in order, without gaps: bar `i` spans
///   `[i * w, (i + 1) * w]` horizontally, where `w = size.width / values.length`.
/// - Each bar stands on the bottom edge; its height is `size.height * value / max`, where `max`
///   is the largest value. Each bar is one `drawRect` with a fill paint of [color].
/// - Nothing is painted for an empty list or when `max <= 0`; negative values get no bar.
/// - [shouldRepaint] is true only when the colour or the values differ.
class BarChartPainter extends CustomPainter {
  BarChartPainter({required this.values, required this.color});

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final max = values.reduce((a, b) => a > b ? a : b);
    if (max <= 0) return;
    final width = size.width / values.length;
    final paint = Paint()..color = color;
    for (final (i, value) in values.indexed) {
      if (value <= 0) continue;
      final top = size.height * (1 - value / max);
      canvas.drawRect(Rect.fromLTRB(i * width, top, (i + 1) * width, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(BarChartPainter oldDelegate) =>
      oldDelegate.color != color || !listEquals(oldDelegate.values, values);
}

/// Exercise 3. A chart of [values], [size] logical pixels large, painted by [BarChartPainter].
class BarChart extends StatelessWidget {
  const BarChart({
    super.key,
    required this.values,
    this.color = const Color(0xFF3F51B5),
    this.size = const Size(200, 100),
  });

  final List<double> values;
  final Color color;
  final Size size;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: size,
        painter: BarChartPainter(values: values, color: color),
      ),
    );
  }
}
