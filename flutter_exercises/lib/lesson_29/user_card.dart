import 'package:material_ui/material_ui.dart';

/// Exercise 2. Shows the name of the user [userId], loaded with [loadUser].
///
/// - `loadUser` runs once when the card appears, once more when [userId] changes, and once
///   per tap on "Retry"; rebuilding the card for any other reason does not run it.
/// - While loading: `Text('loading')`. On error: `Text('Error: <error>')` and a `TextButton`
///   "Retry". On success: `Text(name)`.
/// - A result for an old [userId] that arrives after the id changed is never shown.
class UserCard extends StatefulWidget {
  const UserCard({super.key, required this.userId, required this.loadUser});

  final int userId;
  final Future<String> Function(int id) loadUser;

  @override
  State<UserCard> createState() => _UserCardState();
}

class _UserCardState extends State<UserCard> {
  @override
  Widget build(BuildContext context) => throw UnimplementedError('lesson 29, exercise 2');
}
