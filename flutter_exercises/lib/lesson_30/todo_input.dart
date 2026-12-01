import 'package:material_ui/material_ui.dart';

/// The widget exercise 4 checks. Given code: do not change it.
///
/// Behaviour your check must pin down:
/// - one `TextField` and a `TextButton` "Add";
/// - tapping "Add" or submitting the field (Enter, `TextInputAction.done`) adds the trimmed text
///   as a `Text` under the field and clears the field;
/// - blank text (empty or only spaces) adds nothing;
/// - items stay in the order they were added, the oldest first.
class TodoInput extends StatefulWidget {
  const TodoInput({super.key});

  @override
  State<TodoInput> createState() => _TodoInputState();
}

class _TodoInputState extends State<TodoInput> {
  final _controller = TextEditingController();
  final _items = <String>[];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _add() {
    final text = _controller.text.trim();
    _controller.clear();
    if (text.isEmpty) return;
    setState(() => _items.add(text));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TextField(controller: _controller, onSubmitted: (_) => _add()),
        TextButton(onPressed: _add, child: const Text('Add')),
        for (final item in _items) Text(item),
      ],
    );
  }
}
