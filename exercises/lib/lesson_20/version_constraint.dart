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
  factory VersionConstraint.parse(String text) {
    throw UnimplementedError('lesson 20, exercise 2');
  }

  bool allows(Version version) {
    throw UnimplementedError('lesson 20, exercise 2');
  }
}
