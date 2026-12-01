import 'dart:ui';

// Exercise 1. The test window is 800×600 logical pixels. For each layout,
// predict the size of the widget marked `key: m`. Every layout is the whole
// app: its outermost widget gets the window's constraints.

/// A: `SizedBox(key: m, width: 100, height: 100)`.
Size get predictedRootSizedBox => const Size(800, 600);

/// B: `Center(child: SizedBox(key: m, width: 100, height: 100))`.
Size get predictedCenteredSizedBox => const Size(100, 100);

/// C: `Center(child: SizedBox(key: m, width: 1000, height: 50))`.
Size get predictedTooWideSizedBox => const Size(800, 50);

/// D: `Center(child: Container(key: m, color: black))`, no child.
Size get predictedEmptyContainer => const Size(800, 600);

/// E: `Center(child: ColoredBox(key: m, color: black))`, no child.
Size get predictedEmptyColoredBox => Size.zero;

/// F: `Center(child: Row(key: m, children: [SizedBox(width: 50, height: 50)]))`.
Size get predictedCenteredRow => const Size(800, 50);

/// G: the same, but `Row(mainAxisSize: MainAxisSize.min, ...)`.
Size get predictedCenteredMinRow => const Size(50, 50);

/// H: `Center(child: ConstrainedBox(constraints: BoxConstraints(minWidth: 200),
/// child: SizedBox(key: m, width: 100, height: 100)))`.
Size get predictedMinWidthSizedBox => const Size(200, 100);

/// I: `Column(crossAxisAlignment: CrossAxisAlignment.stretch,
/// children: [SizedBox(key: m, width: 100, height: 100)])`.
Size get predictedStretchedSizedBox => const Size(800, 100);
