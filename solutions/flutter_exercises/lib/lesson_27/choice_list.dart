import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';

/// Exercise 4. A keyboard-driven list of choices.
///
/// - The list takes part in focus traversal as one stop (Tab reaches it, Tab leaves it) and
///   takes the focus on start when [autofocus] is true.
/// - One item is highlighted, the first at start. Arrow Down and Arrow Up move the highlight by
///   one, stopping at the ends; holding the key (repeat events) keeps moving it. Home and End
///   jump to the first and the last item.
/// - Enter calls [onSelected] with the highlighted item.
/// - Tapping an item highlights it, gives the list the focus and calls [onSelected].
/// - Every other key is left to the widgets above: Tab still moves the focus, and an ancestor's
///   `onKeyEvent` sees letters.
/// - Each item is a `Text`; the highlighted one is wrapped in a widget with the key
///   `ValueKey('highlighted')` (a `ColoredBox` is a good choice).
class ChoiceList extends StatefulWidget {
  const ChoiceList({
    super.key,
    required this.items,
    required this.onSelected,
    this.autofocus = false,
  });

  final List<String> items;
  final ValueChanged<String> onSelected;
  final bool autofocus;

  @override
  State<ChoiceList> createState() => _ChoiceListState();
}

class _ChoiceListState extends State<ChoiceList> {
  final _focusNode = FocusNode(debugLabel: 'ChoiceList');
  var _index = 0;

  @override
  void didUpdateWidget(ChoiceList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_index >= widget.items.length) _index = 0;
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _move(int index) {
    final last = widget.items.length - 1;
    setState(() => _index = index.clamp(0, last < 0 ? 0 : last));
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent || widget.items.isEmpty) return KeyEventResult.ignored;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowDown:
        _move(_index + 1);
      case LogicalKeyboardKey.arrowUp:
        _move(_index - 1);
      case LogicalKeyboardKey.home:
        _move(0);
      case LogicalKeyboardKey.end:
        _move(widget.items.length - 1);
      case LogicalKeyboardKey.enter when event is KeyDownEvent:
        widget.onSelected(widget.items[_index]);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _focusNode,
      autofocus: widget.autofocus,
      onKeyEvent: _onKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, item) in widget.items.indexed)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                _move(i);
                _focusNode.requestFocus();
                widget.onSelected(item);
              },
              child: i == _index
                  ? ColoredBox(
                      key: const ValueKey('highlighted'),
                      color: const Color(0x332196F3),
                      child: Text(item),
                    )
                  : Text(item),
            ),
        ],
      ),
    );
  }
}
