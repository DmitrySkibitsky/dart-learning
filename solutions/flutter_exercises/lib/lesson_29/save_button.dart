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

enum _Status { idle, saving, saved, failed }

class _SaveButtonState extends State<SaveButton> {
  var _status = _Status.idle;
  Object? _error;

  Future<void> _run() async {
    setState(() => _status = _Status.saving);
    try {
      await widget.save();
      if (!mounted) return;
      setState(() => _status = _Status.saved);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _status = _Status.failed;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextButton(
          onPressed: _status == _Status.saving ? null : _run,
          child: const Text('Save'),
        ),
        switch (_status) {
          _Status.idle => const SizedBox.shrink(),
          _Status.saving => const Text('Saving…'),
          _Status.saved => const Text('Saved'),
          _Status.failed => Text('Failed: $_error'),
        },
      ],
    );
  }
}
