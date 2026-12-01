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
  void paint(Canvas canvas, Size size) => throw UnimplementedError('lesson 31, exercise 3');

  @override
  bool shouldRepaint(BarChartPainter oldDelegate) => throw UnimplementedError('lesson 31, exercise 3');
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
  Widget build(BuildContext context) => throw UnimplementedError('lesson 31, exercise 3');
}
