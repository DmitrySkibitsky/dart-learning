// Exercise 2: read enum values back from stored strings.

enum OrderStatus { pending, paid, shipped, delivered, cancelled }

final _byName = OrderStatus.values.asNameMap();

/// Parses a status stored by its [Enum.name].
///
/// Surrounding whitespace and letter case are ignored: `' Paid '` gives
/// [OrderStatus.paid]. Returns null for null, empty or unknown input; never
/// throws.
OrderStatus? tryParseStatus(String? raw) {
  if (raw == null) return null;
  // All names are lower case, so lowering the input is enough.
  return _byName[raw.trim().toLowerCase()];
}

/// Parses statuses stored as comma-separated names, such as `'paid, shipped'`.
///
/// Whitespace around each name is ignored, names are case-sensitive here. An
/// empty or blank [raw] gives an empty list. An unknown name throws a
/// [FormatException] whose message contains that name.
List<OrderStatus> parseStatusList(String raw) {
  if (raw.trim().isEmpty) return [];
  return [
    for (final part in raw.split(','))
      _byName[part.trim()] ??
          (throw FormatException('Unknown order status "${part.trim()}"', raw)),
  ];
}
