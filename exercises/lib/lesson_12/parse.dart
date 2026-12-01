// Exercise 2: read enum values back from stored strings.

enum OrderStatus { pending, paid, shipped, delivered, cancelled }

/// Parses a status stored by its [Enum.name].
///
/// Surrounding whitespace and letter case are ignored: `' Paid '` gives
/// [OrderStatus.paid]. Returns null for null, empty or unknown input; never
/// throws.
OrderStatus? tryParseStatus(String? raw) =>
    throw UnimplementedError('lesson 12, exercise 2');

/// Parses statuses stored as comma-separated names, such as `'paid, shipped'`.
///
/// Whitespace around each name is ignored, names are case-sensitive here. An
/// empty or blank [raw] gives an empty list. An unknown name throws a
/// [FormatException] whose message contains that name.
List<OrderStatus> parseStatusList(String raw) =>
    throw UnimplementedError('lesson 12, exercise 2');
