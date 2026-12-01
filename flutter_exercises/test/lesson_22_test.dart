import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_course/lesson_22/predict_keys.dart';
import 'package:flutter_course/lesson_22/rebuild_counter.dart';
import 'package:flutter_course/lesson_22/todo_list.dart';
import 'package:flutter_course/lesson_22/tree_stats.dart';

/// Wraps [child] in what a bare widget test needs to lay out text.
Widget host(Widget child) =>
    Directionality(textDirection: TextDirection.ltr, child: child);

/// The texts of all [Text] widgets, in tree order (top to bottom in a Column).
List<String> texts(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .map((text) => text.data!)
    .toList();

String shown(WidgetTester tester) =>
    'your prediction (first) differs from what the tiles show: ${texts(tester)}';

/// Taps [times] times the [Text] whose data starts with [prefix].
Future<void> tapTimes(WidgetTester tester, String prefix, int times) async {
  final finder = find.byWidgetPredicate(
    (widget) => widget is Text && widget.data!.startsWith(prefix),
  );
  for (var i = 0; i < times; i++) {
    await tester.tap(finder);
    await tester.pump();
  }
}

void main() {
  group('exercise 1: predict what keys do', () {
    testWidgets('A: swap without keys', (tester) async {
      await tester.pumpWidget(
        host(
          Column(
            children: const [
              Tile(label: 'a'),
              Tile(label: 'b'),
            ],
          ),
        ),
      );
      await tapTimes(tester, 'a:', 2);
      await tester.pumpWidget(
        host(
          Column(
            children: const [
              Tile(label: 'b'),
              Tile(label: 'a'),
            ],
          ),
        ),
      );
      expect(predictedSwapWithoutKeys, texts(tester), reason: shown(tester));
    });

    testWidgets('B: swap with ValueKeys', (tester) async {
      await tester.pumpWidget(
        host(
          Column(
            children: const [
              Tile(key: ValueKey('a'), label: 'a'),
              Tile(key: ValueKey('b'), label: 'b'),
            ],
          ),
        ),
      );
      await tapTimes(tester, 'a:', 2);
      await tester.pumpWidget(
        host(
          Column(
            children: const [
              Tile(key: ValueKey('b'), label: 'b'),
              Tile(key: ValueKey('a'), label: 'a'),
            ],
          ),
        ),
      );
      expect(predictedSwapWithValueKeys, texts(tester), reason: shown(tester));
    });

    testWidgets('C: wrap in Padding without a key', (tester) async {
      await tester.pumpWidget(
        host(
          Column(
            children: const [
              Tile(label: 'a'),
              Tile(label: 'b'),
            ],
          ),
        ),
      );
      await tapTimes(tester, 'a:', 2);
      await tester.pumpWidget(
        host(
          Column(
            children: const [
              Padding(
                padding: EdgeInsets.all(1),
                child: Tile(label: 'a'),
              ),
              Tile(label: 'b'),
            ],
          ),
        ),
      );
      expect(predictedWrapWithoutKey, texts(tester), reason: shown(tester));
    });

    testWidgets('D: wrap in Padding with a GlobalKey', (tester) async {
      final key = GlobalKey();
      await tester.pumpWidget(
        host(
          Column(
            children: [
              Tile(key: key, label: 'a'),
              const Tile(label: 'b'),
            ],
          ),
        ),
      );
      await tapTimes(tester, 'a:', 2);
      await tester.pumpWidget(
        host(
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(1),
                child: Tile(key: key, label: 'a'),
              ),
              const Tile(label: 'b'),
            ],
          ),
        ),
      );
      expect(predictedWrapWithGlobalKey, texts(tester), reason: shown(tester));
    });

    testWidgets('E: remove the first tile without keys', (tester) async {
      await tester.pumpWidget(
        host(
          Column(
            children: const [
              Tile(label: 'a'),
              Tile(label: 'b'),
            ],
          ),
        ),
      );
      await tapTimes(tester, 'b:', 1);
      await tester.pumpWidget(host(Column(children: const [Tile(label: 'b')])));
      expect(
        predictedRemoveFirstWithoutKeys,
        texts(tester),
        reason: shown(tester),
      );
    });
  });

  group('exercise 2: TodoListView keeps marks with their items', () {
    const milk = Todo(1, 'milk');
    const bread = Todo(2, 'bread');
    const eggs = Todo(3, 'eggs');

    testWidgets('a tap toggles the mark', (tester) async {
      await tester.pumpWidget(host(const TodoListView(todos: [milk, bread])));
      expect(texts(tester), ['[ ] milk', '[ ] bread']);
      await tester.tap(find.text('[ ] bread'));
      await tester.pump();
      expect(texts(tester), ['[ ] milk', '[x] bread']);
      await tester.tap(find.text('[x] bread'));
      await tester.pump();
      expect(texts(tester), ['[ ] milk', '[ ] bread']);
    });

    testWidgets('removing an item above keeps the mark below', (tester) async {
      await tester.pumpWidget(
        host(const TodoListView(todos: [milk, bread, eggs])),
      );
      await tester.tap(find.text('[ ] bread'));
      await tester.pump();
      await tester.pumpWidget(host(const TodoListView(todos: [bread, eggs])));
      expect(texts(tester), [
        '[x] bread',
        '[ ] eggs',
      ], reason: 'the mark must follow bread, not stay in the second row');
    });

    testWidgets('reordering moves the marks', (tester) async {
      await tester.pumpWidget(
        host(const TodoListView(todos: [milk, bread, eggs])),
      );
      await tester.tap(find.text('[ ] milk'));
      await tester.pump();
      await tester.pumpWidget(
        host(const TodoListView(todos: [eggs, bread, milk])),
      );
      expect(texts(tester), ['[ ] eggs', '[ ] bread', '[x] milk']);
    });

    testWidgets('inserting at the top keeps the marks', (tester) async {
      await tester.pumpWidget(host(const TodoListView(todos: [bread])));
      await tester.tap(find.text('[ ] bread'));
      await tester.pump();
      await tester.pumpWidget(host(const TodoListView(todos: [milk, bread])));
      expect(texts(tester), ['[ ] milk', '[x] bread']);
    });

    testWidgets('items with the same title are told apart by id', (
      tester,
    ) async {
      const first = Todo(10, 'call');
      const second = Todo(11, 'call');
      await tester.pumpWidget(host(const TodoListView(todos: [first, second])));
      await tester.tap(find.text('[ ] call').last);
      await tester.pump();
      await tester.pumpWidget(host(const TodoListView(todos: [second])));
      expect(tester.takeException(), isNull);
      expect(texts(tester), ['[x] call']);
    });
  });

  group('exercise 3: rebuilding without rebuilding everything', () {
    setUp(() => ExpensiveBanner.builds = 0);

    testWidgets('ClickCounter counts taps', (tester) async {
      await tester.pumpWidget(host(const ClickCounter()));
      expect(find.text('banner'), findsOneWidget);
      await tapTimes(tester, 'clicks: ', 3);
      expect(find.text('clicks: 3'), findsOneWidget);
    });

    testWidgets('ClickCounter builds the banner once', (tester) async {
      await tester.pumpWidget(host(const ClickCounter()));
      await tapTimes(tester, 'clicks: ', 3);
      expect(
        ExpensiveBanner.builds,
        1,
        reason: 'setState in ClickCounter must not build the banner again',
      );
    });

    testWidgets('ClickCounterWithChild builds a non-const child once', (
      tester,
    ) async {
      final label = 'from ${'parent'}';
      await tester.pumpWidget(
        host(ClickCounterWithChild(child: ExpensiveBanner(label: label))),
      );
      expect(find.text('from parent'), findsOneWidget);
      await tapTimes(tester, 'clicks: ', 3);
      expect(find.text('clicks: 3'), findsOneWidget);
      expect(ExpensiveBanner.builds, 1);
    });
  });

  group('exercise 4: counting elements and render objects', () {
    testWidgets('a widget without a render object adds only an element', (
      tester,
    ) async {
      await tester.pumpWidget(
        const _Wrapper(
          child: ColoredBox(
            color: Color(0xFF000000),
            child: SizedBox(width: 10, height: 10),
          ),
        ),
      );
      final root = tester.element(find.byType(_Wrapper));
      expect(countTrees(root), (elements: 3, renderObjects: 2));
    });

    testWidgets('a leaf counts as one element with one render object', (
      tester,
    ) async {
      await tester.pumpWidget(const Center(child: SizedBox(width: 10)));
      final leaf = tester.element(find.byType(SizedBox));
      expect(countTrees(leaf), (elements: 1, renderObjects: 1));
    });

    testWidgets('a stateful widget and a Builder add no render objects', (
      tester,
    ) async {
      await tester.pumpWidget(
        _Stateful(
          child: Builder(
            builder: (context) => const Row(
              textDirection: TextDirection.ltr,
              children: [SizedBox(width: 1), SizedBox(width: 2)],
            ),
          ),
        ),
      );
      final root = tester.element(find.byType(_Stateful));
      expect(countTrees(root), (elements: 5, renderObjects: 3));
    });

    testWidgets('widgetPath goes up from the given context', (tester) async {
      await tester.pumpWidget(
        const _Wrapper(child: Center(child: SizedBox(width: 10, height: 10))),
      );
      final context = tester.element(find.byType(SizedBox));
      expect(widgetPath(context, limit: 3), [SizedBox, Center, _Wrapper]);
      expect(widgetPath(context, limit: 1), [SizedBox]);
      expect(widgetPath(context).length, greaterThan(3));
    });
  });
}

class _Wrapper extends StatelessWidget {
  const _Wrapper({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

class _Stateful extends StatefulWidget {
  const _Stateful({required this.child});

  final Widget child;

  @override
  State<_Stateful> createState() => _StatefulState();
}

class _StatefulState extends State<_Stateful> {
  @override
  Widget build(BuildContext context) => widget.child;
}
