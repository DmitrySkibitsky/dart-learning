import 'dart:async';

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
  StreamSubscription<int>? _subscription;
  int? _value;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void didUpdateWidget(LiveValue oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.stream != oldWidget.stream) {
      _subscription?.cancel();
      _value = null;
      _subscribe();
    }
  }

  void _subscribe() {
    _subscription = widget.stream.listen((value) {
      setState(() => _value = value);
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final value = _value;
    return Text(value == null ? 'waiting' : 'value: $value');
  }
}
