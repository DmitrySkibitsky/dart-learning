import 'package:flutter/widgets.dart';

/// Exercise 3. Shows `Text('waiting')` until [stream] emits, then
/// `Text('value: N')` with the latest value. When the parent passes another
/// stream, stops listening to the old one and shows `waiting` until the new
/// one emits. Stops listening when removed from the tree.
class LiveValue extends StatefulWidget {
  const LiveValue({super.key, required this.stream});

  final Stream<int> stream;

  @override
  State<LiveValue> createState() => _LiveValueState();
}

class _LiveValueState extends State<LiveValue> {
  @override
  Widget build(BuildContext context) {
    throw UnimplementedError('lesson 23, exercise 3');
  }
}
