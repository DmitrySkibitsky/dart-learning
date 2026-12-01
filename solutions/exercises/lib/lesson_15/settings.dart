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
  }) : tags = List.unmodifiable(tags);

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
  }) => Settings(
    theme: theme ?? this.theme,
    fontSize: fontSize ?? this.fontSize,
    proxy: proxy != null ? proxy() : this.proxy,
    tags: tags ?? this.tags,
  );

  @override
  bool operator ==(Object other) =>
      other is Settings &&
      other.theme == theme &&
      other.fontSize == fontSize &&
      other.proxy == proxy &&
      _listEquals(other.tags, tags);

  @override
  int get hashCode => Object.hash(theme, fontSize, proxy, Object.hashAll(tags));

  @override
  String toString() =>
      'Settings(theme: $theme, fontSize: $fontSize, proxy: $proxy, tags: $tags)';
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
