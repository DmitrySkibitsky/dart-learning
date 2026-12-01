/// Users by id; each user is a map of fields, and a field may be present with a `null` value.
typedef Users = Map<String, Map<String, String?>>;

/// Exercise 3a: the trimmed e-mail of user [id], or `null` when the user is unknown, has no
/// `email` field, the field is `null`, or it is blank.
///
/// The null-aware operators `?[]`, `?.` and `??` are enough: no `!` is needed.
String? emailOf(Users users, String id) {
  final email = users[id]?['email']?.trim();
  return email?.isEmpty ?? true ? null : email;
}

/// Exercise 3b: the e-mails of [ids] that [emailOf] finds, in the order of [ids].
List<String> emailsOf(Users users, List<String> ids) {
  final result = <String>[];
  for (final id in ids) {
    final email = emailOf(users, id);
    if (email != null) result.add(email);
  }
  return result;
}
