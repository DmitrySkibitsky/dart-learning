import 'package:flutter/widgets.dart';

/// Exercise 2. Shows the seconds left as `Text('N')`, starting from
/// [seconds] and going down by one every second to `0`, where it stops and
/// calls [onDone] once. When the parent passes a different [seconds], the
/// countdown starts again from the new value. No timer may outlive the
/// widget.
class Countdown extends StatefulWidget {
  const Countdown({super.key, required this.seconds, this.onDone});

  final int seconds;
  final VoidCallback? onDone;

  @override
  State<Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<Countdown> {
  @override
  Widget build(BuildContext context) {
    throw UnimplementedError('lesson 23, exercise 2');
  }
}
