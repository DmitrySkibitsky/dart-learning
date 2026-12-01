// Exercise 5: design enums that are stored and compared.

/// What a user may do.
///
/// Each value carries the bit it occupies in a stored mask as an explicit
/// final field: read 1, write 2, delete 4, manageUsers 8. Do not derive the
/// bit from [index]; the lesson explains why.
enum Permission {
  read,
  write,
  delete,
  manageUsers;

  /// The bit of this permission in a stored mask.
  int get bit => throw UnimplementedError('lesson 12, exercise 5');
}

/// Packs [permissions] into an integer mask for storage.
int encodePermissions(Set<Permission> permissions) =>
    throw UnimplementedError('lesson 12, exercise 5');

/// Unpacks a mask written by [encodePermissions].
///
/// A negative mask, or one with a bit no permission owns, throws a
/// [FormatException].
Set<Permission> decodePermissions(int mask) =>
    throw UnimplementedError('lesson 12, exercise 5');

/// A user's role, from the weakest to the strongest.
///
/// Each value carries its permissions as a field:
///
/// - viewer: read;
/// - editor: read, write, delete;
/// - owner: every permission.
///
/// Roles compare by strength: `Role.viewer < Role.owner` in sorting.
enum Role implements Comparable<Role> {
  viewer,
  editor,
  owner;

  /// The permissions this role grants.
  Set<Permission> get permissions =>
      throw UnimplementedError('lesson 12, exercise 5');

  /// Whether this role grants [permission].
  bool can(Permission permission) =>
      throw UnimplementedError('lesson 12, exercise 5');

  @override
  int compareTo(Role other) =>
      throw UnimplementedError('lesson 12, exercise 5');

  /// The weakest role that grants every permission in [needed].
  static Role minimalFor(Set<Permission> needed) =>
      throw UnimplementedError('lesson 12, exercise 5');
}
