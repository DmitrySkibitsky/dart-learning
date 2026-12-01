/// A version `major.minor.patch`; pre-release and build suffixes are not supported.
final class Version implements Comparable<Version> {
  const Version(this.major, this.minor, this.patch);

  /// Parses `1.2.3`. Throws a [FormatException] for anything else.
  factory Version.parse(String text) {
    final match = RegExp(r'^(\d+)\.(\d+)\.(\d+)$').firstMatch(text);
    if (match == null) throw FormatException('Not a version', text);
    return Version(int.parse(match[1]!), int.parse(match[2]!), int.parse(match[3]!));
  }

  final int major;
  final int minor;
  final int patch;

  @override
  int compareTo(Version other) => switch ((major - other.major, minor - other.minor)) {
    (0, 0) => patch.compareTo(other.patch),
    (0, final minorDiff) => minorDiff.sign,
    (final majorDiff, _) => majorDiff.sign,
  };

  bool operator <(Version other) => compareTo(other) < 0;
  bool operator <=(Version other) => compareTo(other) <= 0;
  bool operator >(Version other) => compareTo(other) > 0;
  bool operator >=(Version other) => compareTo(other) >= 0;

  @override
  bool operator ==(Object other) => other is Version && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(major, minor, patch);

  @override
  String toString() => '$major.$minor.$patch';
}

/// Exercise 2: a version constraint as written in `pubspec.yaml`.
///
/// Supported forms: `any`; an exact version `1.2.3`; a caret `^1.2.3`; comparisons `>=1.2.3`,
/// `>1.2.3`, `<=1.2.3`, `<1.2.3`, and several comparisons separated by spaces, all of which must
/// hold (`>=1.0.0 <2.0.0`). Anything else is a [FormatException].
final class VersionConstraint {
  const VersionConstraint._(this._bounds);

  factory VersionConstraint.parse(String text) {
    final trimmed = text.trim();
    if (trimmed == 'any') return const VersionConstraint._([]);
    if (trimmed.startsWith('^')) {
      final min = Version.parse(trimmed.substring(1));
      // Before 1.0.0 a minor release may break the API, so the caret stops at the next minor.
      final max = min.major == 0
          ? Version(0, min.minor + 1, 0)
          : Version(min.major + 1, 0, 0);
      return VersionConstraint._([(_Op.atLeast, min), (_Op.below, max)]);
    }
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1 && RegExp(r'^\d').hasMatch(parts.single)) {
      return VersionConstraint._([(_Op.exactly, Version.parse(parts.single))]);
    }
    return VersionConstraint._([for (final part in parts) _parseComparison(part, text)]);
  }

  final List<(_Op, Version)> _bounds;

  bool allows(Version version) => _bounds.every((bound) => bound.$1.holds(version, bound.$2));

  static (_Op, Version) _parseComparison(String part, String text) {
    for (final op in _Op.comparisons) {
      if (part.startsWith(op.symbol)) {
        return (op, Version.parse(part.substring(op.symbol.length)));
      }
    }
    throw FormatException('Not a version constraint', text);
  }
}

enum _Op {
  // Two-character operators come first, so that `>=` is not read as `>`.
  atLeast('>='),
  atMost('<='),
  above('>'),
  below('<'),
  exactly('');

  const _Op(this.symbol);

  final String symbol;

  static const comparisons = [atLeast, atMost, above, below];

  bool holds(Version version, Version bound) => switch (this) {
    atLeast => version >= bound,
    atMost => version <= bound,
    above => version > bound,
    below => version < bound,
    exactly => version == bound,
  };
}
