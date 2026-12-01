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

  const Rgb(this.red, this.green, this.blue)
    : assert(red >= 0 && red <= 255, 'red out of range: $red'),
      assert(green >= 0 && green <= 255, 'green out of range: $green'),
      assert(blue >= 0 && blue <= 255, 'blue out of range: $blue');

  static const Rgb black = Rgb(0, 0, 0);
  static const Rgb white = Rgb(255, 255, 255);

  static final Map<String, Rgb> _cache = {};
  static final RegExp _hexPattern = RegExp(r'^#[0-9a-f]{6}$');

  /// The colour written as `#rrggbb`.
  factory Rgb.hex(String hex) {
    final key = hex.toLowerCase();
    if (!_hexPattern.hasMatch(key)) {
      throw FormatException('expected #rrggbb', hex);
    }
    return _cache.putIfAbsent(key, () {
      int component(int start) =>
          int.parse(key.substring(start, start + 2), radix: 16);
      return Rgb(component(1), component(3), component(5));
    });
  }

  /// How many different colours [Rgb.hex] has created so far.
  static int get cachedCount => _cache.length;

  /// This colour as `#rrggbb`, lower case.
  String toHex() =>
      '#${[red, green, blue].map((c) => c.toRadixString(16).padLeft(2, '0')).join()}';

  @override
  String toString() => 'Rgb($red, $green, $blue)';
}
