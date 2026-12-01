import 'package:flutter/widgets.dart';

/// Exercise 4. A tappable `Text`: `save`, while [onSave] runs `saving…`,
/// then `saved`, or `failed` if [onSave] threw. Taps while saving are
/// ignored. Removing the button while [onSave] runs must not cause an error
/// when it completes.
class SaveButton extends StatefulWidget {
  const SaveButton({super.key, required this.onSave});

  final Future<void> Function() onSave;

  @override
  State<SaveButton> createState() => _SaveButtonState();
}

class _SaveButtonState extends State<SaveButton> {
  @override
  Widget build(BuildContext context) {
    throw UnimplementedError('lesson 23, exercise 4');
  }
}
