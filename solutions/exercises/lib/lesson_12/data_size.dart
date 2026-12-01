// Exercise 3: an enhanced enum that carries data and behaviour.

/// Binary units of data size.
enum DataSize {
  byte(1, 'B'),
  kibibyte(1024, 'KiB'),
  mebibyte(1024 * 1024, 'MiB'),
  gibibyte(1024 * 1024 * 1024, 'GiB');

  const DataSize(this.bytes, this.symbol);

  /// The size of one unit, in bytes.
  final int bytes;

  /// The unit's symbol.
  final String symbol;

  /// [amount] units of this size in bytes, rounded to the nearest byte:
  /// `DataSize.kibibyte.toBytes(1.5) == 1536`.
  int toBytes(num amount) => (amount * bytes).round();

  /// Formats [bytes] in the largest unit in which the value is at least 1.
  ///
  /// Bytes are written as an integer (`'512 B'`), larger units with one
  /// decimal (`'1.5 KiB'`, `'3.0 GiB'`); `0` is `'0 B'`. Values above a
  /// gibibyte stay in GiB (`'2048.0 GiB'`). A negative [bytes] throws an
  /// [ArgumentError].
  static String format(int bytes) {
    if (bytes < 0)
      throw ArgumentError.value(bytes, 'bytes', 'must not be negative');
    final unit = values.lastWhere((u) => bytes >= u.bytes, orElse: () => byte);
    if (unit == byte) return '$bytes ${unit.symbol}';
    return '${(bytes / unit.bytes).toStringAsFixed(1)} ${unit.symbol}';
  }
}
