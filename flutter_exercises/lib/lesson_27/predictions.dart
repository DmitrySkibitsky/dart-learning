import 'package:flutter/widgets.dart';

/// Exercise 1, part A. A `GestureDetector` with the given [behavior] wraps a 100×100 `SizedBox`
/// whose only child is a 10×10 `ColoredBox` in a `Center`. The user taps the top-left corner
/// (5, 5), where nothing is painted. Does the detector's `onTap` fire?
bool cornerTapFires(HitTestBehavior behavior) =>
    throw UnimplementedError('lesson 27, exercise 1');

/// Exercise 1, part B. A `Stack` holds two full-size siblings: `bottom` first, `top` second, so
/// `top` is painted over `bottom`. Both are `GestureDetector`s with
/// `behavior: HitTestBehavior.translucent` and an `onTap` that adds their name to a log. After
/// one tap in the middle, what is in the log?
List<String> stackedDetectorsLog() => throw UnimplementedError('lesson 27, exercise 1');

/// Exercise 1, part C. The same `Stack`, but both siblings are `Listener`s with
/// `behavior: HitTestBehavior.translucent` whose `onPointerDown` adds their name to the log.
List<String> stackedListenersLog() => throw UnimplementedError('lesson 27, exercise 1');

/// Exercise 1, part D. Three nested `Focus` widgets: `outer` > `middle` > `inner`, and `inner`
/// has the focus. Each `onKeyEvent` adds its name to the log for a `KeyDownEvent`; `inner`
/// returns `KeyEventResult.ignored`, `middle` returns `KeyEventResult.handled`, `outer` returns
/// `KeyEventResult.handled`. The user presses and releases the A key. What is in the log?
List<String> keyEventLog() => throw UnimplementedError('lesson 27, exercise 1');
