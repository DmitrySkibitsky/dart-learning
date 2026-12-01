import 'package:flutter/widgets.dart';

/// Exercise 2. A bar 48 logical pixels high across the whole width it is
/// given:
///
/// - on the left, a 48×48 box with key [leadingKey];
/// - then the [title] as a one-line `Text` with key [titleKey] that takes
///   all the width left over and ends with `…` when it does not fit;
/// - on the right, [actions] boxes of 40×40, keys `ValueKey('action $i')`,
///   with 8 pixels between the title and the first action and between
///   neighbouring actions, vertically centred.
///
/// Nothing may overflow, however long the title.
class Toolbar extends StatelessWidget {
  const Toolbar({super.key, required this.title, this.actions = 0});

  static const leadingKey = Key('leading');
  static const titleKey = Key('title');

  final String title;
  final int actions;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          const SizedBox(key: leadingKey, width: 48, height: 48),
          Expanded(
            child: Text(
              title,
              key: titleKey,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          for (var i = 0; i < actions; i++) ...[
            const SizedBox(width: 8),
            SizedBox(key: ValueKey('action $i'), width: 40, height: 40),
          ],
        ],
      ),
    );
  }
}

/// Exercise 2. A label and a value side by side: the label keeps its
/// natural width, 8 pixels of gap, then the value, which gets the rest of
/// the width, stays on one line and ends with `…` when it does not fit. A
/// short value takes only the width it needs.
class LabelValue extends StatelessWidget {
  const LabelValue({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label),
        const SizedBox(width: 8),
        Flexible(
          child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }
}
