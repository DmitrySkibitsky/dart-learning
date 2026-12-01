import 'package:material_ui/material_ui.dart';

/// Exercise 2. Asks the user to confirm deleting [name].
///
/// Shows an `AlertDialog` with the title `Delete <name>?` and two `TextButton`s, "Cancel" and
/// "Delete". Completes with true only when the user taps "Delete"; "Cancel", a tap on the
/// barrier and the Escape key all complete it with false.
Future<bool> confirmDelete(BuildContext context, String name) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Delete $name?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
      ],
    ),
  );
  return result ?? false;
}
