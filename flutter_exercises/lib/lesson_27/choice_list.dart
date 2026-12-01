import 'package:flutter/widgets.dart';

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
  @override
  Widget build(BuildContext context) => throw UnimplementedError('lesson 27, exercise 4');
}
