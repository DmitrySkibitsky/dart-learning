/// Exercise 1: a temperature that can never drop below absolute zero.
///
/// - Store the value once, in a private field of your choice (Celsius is the natural unit).
/// - [Temperature.celsius] and [Temperature.fahrenheit] create it; the Fahrenheit one converts
///   and hands over to the Celsius one instead of repeating its check.
/// - Every way of setting a value (both constructors, both setters) throws an [ArgumentError]
///   for a value below [absoluteZero] °C; [absoluteZero] itself is allowed.
/// - [toString] gives one decimal and the unit: `21.5 °C`.
///
/// °F = °C × 9 / 5 + 32.
class Temperature {
  /// Absolute zero in degrees Celsius.
  static const double absoluteZero = -273.15;

  /// A temperature of [celsius] degrees Celsius.
  Temperature.celsius(double celsius) {
    throw UnimplementedError('lesson 08, exercise 1');
  }

  /// A temperature of [fahrenheit] degrees Fahrenheit.
  Temperature.fahrenheit(double fahrenheit) {
    throw UnimplementedError('lesson 08, exercise 1');
  }

  /// The value in degrees Celsius.
  double get celsius => throw UnimplementedError('lesson 08, exercise 1');
  set celsius(double value) =>
      throw UnimplementedError('lesson 08, exercise 1');

  /// The value in degrees Fahrenheit.
  double get fahrenheit => throw UnimplementedError('lesson 08, exercise 1');
  set fahrenheit(double value) =>
      throw UnimplementedError('lesson 08, exercise 1');

  @override
  String toString() => throw UnimplementedError('lesson 08, exercise 1');
}
