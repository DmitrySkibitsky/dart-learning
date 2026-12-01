import 'dart:math' as math;

/// Exercise 1: a small shape hierarchy.
///
/// [Shape] is abstract: it declares what every shape has and implements [describe] once, on
/// top of the abstract members. Fill in [describe], [totalArea] and the members marked in the
/// subclasses.
abstract class Shape {
  String get name;
  double get area;
  double get perimeter;

  /// `<name>: area <area>, perimeter <perimeter>`, numbers with two decimals:
  /// `square: area 4.00, perimeter 8.00`.
  String describe() =>
      '$name: area ${area.toStringAsFixed(2)}, '
      'perimeter ${perimeter.toStringAsFixed(2)}';

  /// The sum of the areas of [shapes].
  static double totalArea(Iterable<Shape> shapes) =>
      shapes.fold(0.0, (sum, shape) => sum + shape.area);
}

/// A circle; its name is `circle`.
class Circle extends Shape {
  final double radius;
  Circle(this.radius);

  @override
  String get name => 'circle';

  @override
  double get area => math.pi * radius * radius;

  @override
  double get perimeter => 2 * math.pi * radius;
}

/// A rectangle; its name is `rectangle`.
class Rectangle extends Shape {
  final double width;
  final double height;
  Rectangle(this.width, this.height);

  @override
  String get name => 'rectangle';

  @override
  double get area => width * height;

  @override
  double get perimeter => 2 * (width + height);
}

/// A square is a rectangle with equal sides; its name is `square`. Override only what
/// differs from [Rectangle].
class Square extends Rectangle {
  Square(double side) : super(side, side);

  @override
  String get name => 'square';
}
