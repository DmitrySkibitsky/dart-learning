// Exercise 3: an enhanced enum that carries data and behaviour.

/// Binary units of data size.
///
/// Turn the getters below into final fields set through a const constructor,
/// so that each value declares its data in one place:
///
/// | value      | bytes  | symbol |
/// |------------|--------|--------|
/// | `byte`     | 1      | `B`    |
/// | `kibibyte` | 1024   | `KiB`  |
/// | `mebibyte` | 1024²  | `MiB`  |
/// | `gibibyte` | 1024³  | `GiB`  |
enum DataSize {
  byte,
  kibibyte,
  mebibyte,
  gibibyte;

  /// The size of one unit, in bytes.
  int get bytes => throw UnimplementedError('lesson 12, exercise 3');

  /// The unit's symbol, as in the table above.
  String get symbol => throw UnimplementedError('lesson 12, exercise 3');

  /// [amount] units of this size in bytes, rounded to the nearest byte:
  /// `DataSize.kibibyte.toBytes(1.5) == 1536`.
  int toBytes(num amount) => throw UnimplementedError('lesson 12, exercise 3');

  /// Formats [bytes] in the largest unit in which the value is at least 1.
  ///
  /// Bytes are written as an integer (`'512 B'`), larger units with one
  /// decimal (`'1.5 KiB'`, `'3.0 GiB'`); `0` is `'0 B'`. Values above a
  /// gibibyte stay in GiB (`'2048.0 GiB'`). A negative [bytes] throws an
  /// [ArgumentError].
  static String format(int bytes) =>
      throw UnimplementedError('lesson 12, exercise 3');
}
