import 'dart:ui';

// Exercise 1. The test window is 800×600 logical pixels. For each layout,
// predict the size of the widget marked `key: m`. Every layout is the whole
// app: its outermost widget gets the window's constraints.

/// A: `SizedBox(key: m, width: 100, height: 100)`.
Size get predictedRootSizedBox =>
    throw UnimplementedError('lesson 24, exercise 1');

/// B: `Center(child: SizedBox(key: m, width: 100, height: 100))`.
Size get predictedCenteredSizedBox =>
    throw UnimplementedError('lesson 24, exercise 1');

/// C: `Center(child: SizedBox(key: m, width: 1000, height: 50))`.
Size get predictedTooWideSizedBox =>
    throw UnimplementedError('lesson 24, exercise 1');

/// D: `Center(child: Container(key: m, color: black))`, no child.
Size get predictedEmptyContainer =>
    throw UnimplementedError('lesson 24, exercise 1');

/// E: `Center(child: ColoredBox(key: m, color: black))`, no child.
Size get predictedEmptyColoredBox =>
    throw UnimplementedError('lesson 24, exercise 1');

/// F: `Center(child: Row(key: m, children: [SizedBox(width: 50, height: 50)]))`.
Size get predictedCenteredRow =>
    throw UnimplementedError('lesson 24, exercise 1');

/// G: the same, but `Row(mainAxisSize: MainAxisSize.min, ...)`.
Size get predictedCenteredMinRow =>
    throw UnimplementedError('lesson 24, exercise 1');

/// H: `Center(child: ConstrainedBox(constraints: BoxConstraints(minWidth: 200),
/// child: SizedBox(key: m, width: 100, height: 100)))`.
Size get predictedMinWidthSizedBox =>
    throw UnimplementedError('lesson 24, exercise 1');

/// I: `Column(crossAxisAlignment: CrossAxisAlignment.stretch,
/// children: [SizedBox(key: m, width: 100, height: 100)])`.
Size get predictedStretchedSizedBox =>
    throw UnimplementedError('lesson 24, exercise 1');
