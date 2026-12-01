import 'package:flutter/widgets.dart';

/// Exercise 3. A header `Text('Items (N)')` in a box 40 logical pixels high,
/// and under it a scrollable [ListView] of [items] (one `Text` each,
/// 30 pixels high) that fills all the height left over.
class HeadedList extends StatelessWidget {
  const HeadedList({super.key, required this.items});

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    throw UnimplementedError('lesson 24, exercise 3');
  }
}
