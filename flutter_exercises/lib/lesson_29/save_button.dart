import 'package:material_ui/material_ui.dart';

/// Exercise 5. A button that runs [save] and shows how it went.
///
/// - Idle: a `TextButton` "Save".
/// - While [save] runs: `Text('Saving…')`, and the button is disabled, so [save] never runs
///   twice at once.
/// - Then `Text('Saved')` with the "Save" button enabled again, or `Text('Failed: <error>')`.
/// - If the widget leaves the tree while [save] runs, nothing breaks when it completes.
class SaveButton extends StatefulWidget {
  const SaveButton({super.key, required this.save});

  final Future<void> Function() save;

  @override
  State<SaveButton> createState() => _SaveButtonState();
}

class _SaveButtonState extends State<SaveButton> {
  @override
  Widget build(BuildContext context) => throw UnimplementedError('lesson 29, exercise 5');
}
