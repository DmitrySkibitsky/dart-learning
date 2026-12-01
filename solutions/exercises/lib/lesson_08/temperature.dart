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

  double _celsius;

  /// A temperature of [celsius] degrees Celsius.
  Temperature.celsius(double celsius) : _celsius = _checked(celsius);

  /// A temperature of [fahrenheit] degrees Fahrenheit.
  Temperature.fahrenheit(double fahrenheit)
    : this.celsius(_toCelsius(fahrenheit));

  // Static: an initializer list cannot call instance methods, `this` does not exist yet.
  static double _checked(double celsius) {
    if (celsius < absoluteZero) {
      throw ArgumentError.value(celsius, 'celsius', 'below absolute zero');
    }
    return celsius;
  }

  static double _toCelsius(double fahrenheit) => (fahrenheit - 32) * 5 / 9;

  /// The value in degrees Celsius.
  double get celsius => _celsius;
  set celsius(double value) => _celsius = _checked(value);

  /// The value in degrees Fahrenheit.
  double get fahrenheit => _celsius * 9 / 5 + 32;
  set fahrenheit(double value) => celsius = _toCelsius(value);

  @override
  String toString() => '${_celsius.toStringAsFixed(1)} °C';
}
