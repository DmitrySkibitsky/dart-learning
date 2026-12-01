import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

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
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  late List<String> _tags = [...widget.initialTags];

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _setTags(List<String> tags) {
    setState(() => _tags = tags);
    widget.onChanged?.call(List.unmodifiable(tags));
  }

  void _submit(String text) {
    final tag = text.trim();
    _controller.clear();
    if (tag.isEmpty || _tags.contains(tag)) return;
    _setTags([..._tags, tag]);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.backspace &&
        _controller.text.isEmpty &&
        _tags.isNotEmpty) {
      _setTags(_tags.sublist(0, _tags.length - 1));
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (final tag in _tags)
              GestureDetector(
                key: ValueKey('tag-$tag'),
                onTap: () {
                  _setTags([..._tags]..remove(tag));
                  _focusNode.requestFocus();
                },
                child: Text(tag),
              ),
          ],
        ),
        Focus(
          onKeyEvent: _onKey,
          child: TextField(
            controller: _controller,
            focusNode: _focusNode,
            textInputAction: TextInputAction.done,
            onSubmitted: _submit,
            // Without it, the done action would take the focus away from the field.
            onEditingComplete: () {},
          ),
        ),
      ],
    );
  }
}
