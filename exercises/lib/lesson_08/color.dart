/// Exercise 3: an immutable RGB colour.
///
/// - The const constructor checks with `assert` that every component is in `0..255`
///   (checked in debug and tests, free in a release build, and still usable in `const`).
/// - [Rgb.hex] parses `#rrggbb` (either case). It returns the *same instance* for the same
///   colour, however it was spelled: keep a private cache. Anything else throws a
///   [FormatException].
/// - [cachedCount] is how many different colours the cache holds.
/// - [toHex] gives `#rrggbb` in lower case, [toString] gives `Rgb(255, 136, 0)`.
class Rgb {
  final int red;
  final int green;
  final int blue;

  const Rgb(this.red, this.green, this.blue);

  static const Rgb black = Rgb(0, 0, 0);
  static const Rgb white = Rgb(255, 255, 255);

  /// The colour written as `#rrggbb`.
  factory Rgb.hex(String hex) {
    throw UnimplementedError('lesson 08, exercise 3');
  }

  /// How many different colours [Rgb.hex] has created so far.
  static int get cachedCount =>
      throw UnimplementedError('lesson 08, exercise 3');

  /// This colour as `#rrggbb`, lower case.
  String toHex() => throw UnimplementedError('lesson 08, exercise 3');

  @override
  String toString() => throw UnimplementedError('lesson 08, exercise 3');
}
