import 'package:flutter/widgets.dart';

/// Exercise 3. A header `Text('Items (N)')` in a box 40 logical pixels high,
/// and under it a scrollable [ListView] of [items] (one `Text` each,
/// 30 pixels high) that fills all the height left over.
class HeadedList extends StatelessWidget {
  const HeadedList({super.key, required this.items});

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: 40, child: Text('Items (${items.length})')),
        Expanded(
          child: ListView(
            children: [
              for (final item in items) SizedBox(height: 30, child: Text(item)),
            ],
          ),
        ),
      ],
    );
  }
}
