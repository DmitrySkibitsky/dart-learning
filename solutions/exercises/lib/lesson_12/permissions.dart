// Exercise 5: design enums that are stored and compared.

/// What a user may do.
///
/// The bit is a field, not `1 << index`: a stored mask must keep its meaning
/// when someone reorders or inserts values.
enum Permission {
  read(1),
  write(2),
  delete(4),
  manageUsers(8);

  const Permission(this.bit);

  /// The bit of this permission in a stored mask.
  final int bit;
}

/// Packs [permissions] into an integer mask for storage.
int encodePermissions(Set<Permission> permissions) =>
    permissions.fold(0, (mask, p) => mask | p.bit);

/// Unpacks a mask written by [encodePermissions].
///
/// A negative mask, or one with a bit no permission owns, throws a
/// [FormatException].
Set<Permission> decodePermissions(int mask) {
  final known = encodePermissions(Permission.values.toSet());
  if (mask < 0 || mask & ~known != 0) {
    throw FormatException('Unknown permission bits in mask $mask');
  }
  return {
    for (final p in Permission.values)
      if (mask & p.bit != 0) p,
  };
}

/// A user's role, from the weakest to the strongest.
enum Role implements Comparable<Role> {
  viewer({Permission.read}),
  editor({Permission.read, Permission.write, Permission.delete}),
  owner({...Permission.values});

  const Role(this.permissions);

  /// The permissions this role grants.
  final Set<Permission> permissions;

  /// Whether this role grants [permission].
  bool can(Permission permission) => permissions.contains(permission);

  // Declaration order is the strength. Comparing in memory may rely on index;
  // only stored data must not.
  @override
  int compareTo(Role other) => index - other.index;

  /// The weakest role that grants every permission in [needed].
  static Role minimalFor(Set<Permission> needed) =>
      values.firstWhere((r) => r.permissions.containsAll(needed));
}
