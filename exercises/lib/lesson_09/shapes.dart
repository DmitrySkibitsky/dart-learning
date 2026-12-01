// Circle needs pi: import 'dart:math' as math; and use math.pi.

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
  String describe() => throw UnimplementedError('lesson 09, exercise 1');

  /// The sum of the areas of [shapes].
  static double totalArea(Iterable<Shape> shapes) =>
      throw UnimplementedError('lesson 09, exercise 1');
}

/// A circle; its name is `circle`.
class Circle extends Shape {
  final double radius;
  Circle(this.radius);

  @override
  String get name => throw UnimplementedError('lesson 09, exercise 1');

  @override
  double get area => throw UnimplementedError('lesson 09, exercise 1');

  @override
  double get perimeter => throw UnimplementedError('lesson 09, exercise 1');
}

/// A rectangle; its name is `rectangle`.
class Rectangle extends Shape {
  final double width;
  final double height;
  Rectangle(this.width, this.height);

  @override
  String get name => throw UnimplementedError('lesson 09, exercise 1');

  @override
  double get area => throw UnimplementedError('lesson 09, exercise 1');

  @override
  double get perimeter => throw UnimplementedError('lesson 09, exercise 1');
}

/// A square is a rectangle with equal sides; its name is `square`. Override only what
/// differs from [Rectangle].
class Square extends Rectangle {
  Square(double side) : super(side, side);

  @override
  String get name => throw UnimplementedError('lesson 09, exercise 1');
}
