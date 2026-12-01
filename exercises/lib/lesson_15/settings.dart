// Exercise 3: an immutable class with copyWith.

/// Editor settings, immutable.
///
/// - The constructor copies [tags] into an unmodifiable list, so neither the
///   caller's list nor the settings' list can change the settings later.
/// - Two settings are equal when all fields are equal, tags compared element
///   by element in order; [hashCode] agrees with `==`.
final class Settings {
  Settings({
    this.theme = 'light',
    this.fontSize = 14,
    this.proxy,
    List<String> tags = const [],
  }) : tags = throw UnimplementedError('lesson 15, exercise 3');

  final String theme;
  final double fontSize;

  /// A proxy URL, or null for a direct connection.
  final String? proxy;

  final List<String> tags;

  /// A copy with the given fields replaced.
  ///
  /// [proxy] is a function so that "not passed" (keep the proxy) differs from
  /// "set to null" (`copyWith(proxy: () => null)` removes it).
  Settings copyWith({
    String? theme,
    double? fontSize,
    String? Function()? proxy,
    List<String>? tags,
  }) => throw UnimplementedError('lesson 15, exercise 3');
}
