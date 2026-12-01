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
  late Future<String> _user;

  @override
  void initState() {
    super.initState();
    _user = widget.loadUser(widget.userId);
  }

  @override
  void didUpdateWidget(UserCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId) _user = widget.loadUser(widget.userId);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _user,
      builder: (context, snapshot) => switch (snapshot) {
        AsyncSnapshot(connectionState: ConnectionState.waiting) => const Text('loading'),
        AsyncSnapshot(:final error?) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Error: $error'),
            TextButton(
              // A block body: an arrow would return the Future to setState, which asserts.
              onPressed: () => setState(() {
                _user = widget.loadUser(widget.userId);
              }),
              child: const Text('Retry'),
            ),
          ],
        ),
        AsyncSnapshot(:final data) => Text(data ?? ''),
      },
    );
  }
}
