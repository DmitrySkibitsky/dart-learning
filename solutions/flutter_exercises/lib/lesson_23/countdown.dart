import 'dart:async';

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
  Timer? _timer;
  late int _left;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(Countdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.seconds != oldWidget.seconds) _start();
  }

  void _start() {
    _timer?.cancel();
    _left = widget.seconds;
    if (_left <= 0) {
      _timer = null;
      return;
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _left--);
      if (_left == 0) {
        timer.cancel();
        widget.onDone?.call();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Text('$_left');
}
