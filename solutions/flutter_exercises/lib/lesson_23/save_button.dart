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

enum _SaveStatus {
  idle('save'),
  saving('saving…'),
  saved('saved'),
  failed('failed');

  const _SaveStatus(this.label);

  final String label;
}

class _SaveButtonState extends State<SaveButton> {
  var _status = _SaveStatus.idle;

  Future<void> _save() async {
    if (_status == _SaveStatus.saving) return;
    setState(() => _status = _SaveStatus.saving);
    _SaveStatus result;
    try {
      await widget.onSave();
      result = _SaveStatus.saved;
    } catch (_) {
      result = _SaveStatus.failed;
    }
    if (!mounted) return;
    setState(() => _status = result);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(onTap: _save, child: Text(_status.label));
  }
}
