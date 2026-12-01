/// Exercise 3: the name to show for a user.
///
/// The [nickname] if it is not null and not blank (trimmed); otherwise the trimmed
/// [firstName] and [lastName] that are present and not blank, joined with one space;
/// otherwise `'Anonymous'`.
String displayName(String? nickname, String? firstName, String? lastName) {
  final nick = nickname?.trim() ?? '';
  if (nick.isNotEmpty) return nick;
  final first = firstName?.trim() ?? '';
  final last = lastName?.trim() ?? '';
  if (first.isEmpty && last.isEmpty) return 'Anonymous';
  if (first.isEmpty) return last;
  if (last.isEmpty) return first;
  return '$first $last';
}
