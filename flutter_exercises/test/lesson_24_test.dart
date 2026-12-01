import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_course/lesson_24/adaptive_pair.dart';
import 'package:flutter_course/lesson_24/headed_list.dart';
import 'package:flutter_course/lesson_24/predict_sizes.dart';
import 'package:flutter_course/lesson_24/toolbar.dart';

const m = Key('m');
const black = Color(0xFF000000);

Widget host(Widget child) =>
    Directionality(textDirection: TextDirection.ltr, child: child);

/// Gives [child] exactly [width] and as much height as it wants, up to 600.
Widget withWidth(double width, Widget child) => host(
  Align(
    alignment: Alignment.topLeft,
    child: SizedBox(width: width, child: child),
  ),
);

/// Pumps [layout] as the whole app in the 800×600 test window and checks
/// that [predicted] is the size of the widget with key [m].
Future<void> checkPrediction(
  WidgetTester tester,
  Widget layout,
  Size Function() predicted,
) async {
  expect(
    tester.view.physicalSize / tester.view.devicePixelRatio,
    const Size(800, 600),
  );
  await tester.pumpWidget(host(layout));
  final actual = tester.getSize(find.byKey(m));
  expect(predicted(), actual, reason: 'the widget is $actual');
}

void main() {
  group('exercise 1: predict the sizes', () {
    testWidgets('A: SizedBox as the root', (tester) async {
      await checkPrediction(
        tester,
        const SizedBox(key: m, width: 100, height: 100),
        () => predictedRootSizedBox,
      );
    });

    testWidgets('B: SizedBox in a Center', (tester) async {
      await checkPrediction(
        tester,
        const Center(child: SizedBox(key: m, width: 100, height: 100)),
        () => predictedCenteredSizedBox,
      );
    });

    testWidgets('C: a too wide SizedBox in a Center', (tester) async {
      await checkPrediction(
        tester,
        const Center(child: SizedBox(key: m, width: 1000, height: 50)),
        () => predictedTooWideSizedBox,
      );
    });

    testWidgets('D: an empty Container in a Center', (tester) async {
      await checkPrediction(
        tester,
        Center(
          child: Container(key: m, color: black),
        ),
        () => predictedEmptyContainer,
      );
    });

    testWidgets('E: an empty ColoredBox in a Center', (tester) async {
      await checkPrediction(
        tester,
        const Center(
          child: ColoredBox(key: m, color: black),
        ),
        () => predictedEmptyColoredBox,
      );
    });

    testWidgets('F: a Row in a Center', (tester) async {
      await checkPrediction(
        tester,
        const Center(
          child: Row(key: m, children: [SizedBox(width: 50, height: 50)]),
        ),
        () => predictedCenteredRow,
      );
    });

    testWidgets('G: a min Row in a Center', (tester) async {
      await checkPrediction(
        tester,
        const Center(
          child: Row(
            key: m,
            mainAxisSize: MainAxisSize.min,
            children: [SizedBox(width: 50, height: 50)],
          ),
        ),
        () => predictedCenteredMinRow,
      );
    });

    testWidgets('H: a SizedBox under a minWidth', (tester) async {
      await checkPrediction(
        tester,
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 200),
            child: const SizedBox(key: m, width: 100, height: 100),
          ),
        ),
        () => predictedMinWidthSizedBox,
      );
    });

    testWidgets('I: a SizedBox in a stretching Column', (tester) async {
      await checkPrediction(
        tester,
        const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [SizedBox(key: m, width: 100, height: 100)],
        ),
        () => predictedStretchedSizedBox,
      );
    });
  });

  group('exercise 2: Toolbar and LabelValue', () {
    testWidgets('the bar is 48 high and as wide as given', (tester) async {
      await tester.pumpWidget(
        withWidth(500, const Toolbar(title: 'Files', actions: 2)),
      );
      expect(tester.getSize(find.byType(Toolbar)), const Size(500, 48));
      expect(
        tester.getRect(find.byKey(Toolbar.leadingKey)),
        const Rect.fromLTWH(0, 0, 48, 48),
      );
    });

    testWidgets('the title takes the width left over', (tester) async {
      for (final (width, actions) in [(500.0, 2), (800.0, 0), (300.0, 3)]) {
        await tester.pumpWidget(
          withWidth(width, Toolbar(title: 'Files', actions: actions)),
        );
        expect(
          tester.getSize(find.byKey(Toolbar.titleKey)).width,
          width - 48 - actions * 48,
          reason: 'width $width with $actions actions',
        );
      }
    });

    testWidgets('actions sit at the right edge, centred', (tester) async {
      await tester.pumpWidget(
        withWidth(500, const Toolbar(title: 'Files', actions: 2)),
      );
      expect(
        tester.getRect(find.byKey(const ValueKey('action 1'))),
        const Rect.fromLTWH(460, 4, 40, 40),
      );
      expect(
        tester.getRect(find.byKey(const ValueKey('action 0'))),
        const Rect.fromLTWH(412, 4, 40, 40),
      );
    });

    testWidgets('a long title does not overflow', (tester) async {
      await tester.pumpWidget(
        withWidth(300, Toolbar(title: 'Long title ' * 20, actions: 2)),
      );
      expect(tester.takeException(), isNull, reason: 'RenderFlex overflowed');
      final title = tester.widget<Text>(find.byKey(Toolbar.titleKey));
      expect(title.maxLines, 1);
      expect(title.overflow, TextOverflow.ellipsis);
    });

    testWidgets('LabelValue: a long value is cut, the label is not', (
      tester,
    ) async {
      await tester.pumpWidget(
        withWidth(300, LabelValue(label: 'Name', value: 'x' * 100)),
      );
      expect(tester.takeException(), isNull, reason: 'RenderFlex overflowed');
      final label = tester.getSize(find.text('Name'));
      // The test font draws every glyph as a square of the font size (14).
      expect(label.width, 4 * 14);
      expect(tester.getSize(find.text('x' * 100)).width, 300 - 56 - 8);
      expect(tester.getTopLeft(find.text('x' * 100)).dx, 56 + 8);
    });

    testWidgets('LabelValue: a short value takes only its width', (
      tester,
    ) async {
      await tester.pumpWidget(
        withWidth(300, const LabelValue(label: 'Name', value: 'Ann')),
      );
      expect(tester.getSize(find.text('Ann')).width, 3 * 14);
    });
  });

  group('exercise 3: HeadedList', () {
    final items = [for (var i = 0; i < 30; i++) 'item $i'];

    testWidgets('lays out without errors and fills the height', (tester) async {
      await tester.pumpWidget(host(HeadedList(items: items)));
      expect(tester.takeException(), isNull);
      expect(find.text('Items (30)'), findsOneWidget);
      expect(
        tester.getRect(find.byType(ListView)),
        const Rect.fromLTWH(0, 40, 800, 560),
      );
    });

    testWidgets('fills the height of a smaller parent', (tester) async {
      await tester.pumpWidget(
        host(
          Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 300,
              height: 200,
              child: HeadedList(items: items),
            ),
          ),
        ),
      );
      expect(
        tester.getRect(find.byType(ListView)),
        const Rect.fromLTWH(0, 40, 300, 160),
      );
    });

    testWidgets('scrolls to the last item', (tester) async {
      await tester.pumpWidget(host(HeadedList(items: items)));
      expect(find.text('item 29'), findsNothing);
      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(find.text('item 29'), findsOneWidget);
      expect(tester.getSize(find.text('item 29')).height, greaterThan(0));
      expect(
        tester.getRect(find.text('Items (30)')).top,
        0,
        reason: 'the header stays in place',
      );
    });

    testWidgets('items are 30 high', (tester) async {
      await tester.pumpWidget(host(HeadedList(items: items)));
      expect(
        tester.getTopLeft(find.text('item 1')).dy -
            tester.getTopLeft(find.text('item 0')).dy,
        30,
      );
    });
  });

  group('exercise 4: AdaptivePair', () {
    const first = ColoredBox(key: Key('first'), color: black);
    const second = ColoredBox(key: Key('second'), color: black);

    testWidgets('side by side when wide enough', (tester) async {
      await tester.pumpWidget(
        host(const AdaptivePair(first: first, second: second)),
      );
      expect(
        tester.getRect(find.byKey(const Key('first'))),
        const Rect.fromLTWH(0, 0, 400, 600),
      );
      expect(
        tester.getRect(find.byKey(const Key('second'))),
        const Rect.fromLTWH(400, 0, 400, 600),
      );
    });

    testWidgets('stacked when the parent is narrow, whatever the window', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          const Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 500,
              height: 400,
              child: AdaptivePair(first: first, second: second),
            ),
          ),
        ),
      );
      expect(
        tester.getRect(find.byKey(const Key('first'))),
        const Rect.fromLTWH(0, 0, 500, 200),
      );
      expect(
        tester.getRect(find.byKey(const Key('second'))),
        const Rect.fromLTWH(0, 200, 500, 200),
      );
    });

    testWidgets('exactly at the breakpoint counts as wide', (tester) async {
      await tester.pumpWidget(
        host(
          const Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 600,
              height: 100,
              child: AdaptivePair(first: first, second: second),
            ),
          ),
        ),
      );
      expect(
        tester.getSize(find.byKey(const Key('first'))),
        const Size(300, 100),
      );
    });

    testWidgets('honours a custom breakpoint', (tester) async {
      await tester.pumpWidget(
        host(const AdaptivePair(first: first, second: second, breakpoint: 900)),
      );
      expect(
        tester.getRect(find.byKey(const Key('second'))),
        const Rect.fromLTWH(0, 300, 800, 300),
      );
    });

    testWidgets('switches when the window is resized', (tester) async {
      tester.view.physicalSize = const Size(1000, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        host(const AdaptivePair(first: first, second: second)),
      );
      expect(
        tester.getSize(find.byKey(const Key('first'))),
        const Size(500, 600),
      );
      tester.view.physicalSize = const Size(400, 600);
      await tester.pump();
      expect(
        tester.getSize(find.byKey(const Key('first'))),
        const Size(400, 300),
      );
    });
  });
}
