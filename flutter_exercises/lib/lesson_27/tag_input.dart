import 'package:material_ui/material_ui.dart';

/// Exercise 2. A field that turns what the user types into tags.
///
/// - One `TextField`. Submitting it (Enter, `TextInputAction.done`) adds the trimmed text as a
///   tag, unless it is empty or already a tag; the field is cleared either way and keeps the
///   focus, so the user can type the next tag at once.
/// - Backspace in an empty field removes the last tag. In a non-empty field it edits the text
///   as usual.
/// - Each tag is shown as a `Text` with its name; tapping it removes the tag and puts the focus
///   back into the field.
/// - [onChanged] gets the new list after every change.
/// - [initialTags] is read once, when the state is created.
class TagInput extends StatefulWidget {
  const TagInput({super.key, this.initialTags = const [], this.onChanged});

  final List<String> initialTags;
  final ValueChanged<List<String>>? onChanged;

  @override
  State<TagInput> createState() => _TagInputState();
}

class _TagInputState extends State<TagInput> {
  @override
  Widget build(BuildContext context) => throw UnimplementedError('lesson 27, exercise 2');
}
