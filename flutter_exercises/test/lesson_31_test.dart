import 'package:flutter_course/lesson_31/bar_chart.dart';
import 'package:flutter_course/lesson_31/contact_list.dart';
import 'package:flutter_course/lesson_31/predictions.dart';
import 'package:flutter_course/lesson_31/stripes.dart';
import 'package:flutter_course/lesson_31/ticker_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child) => MaterialApp(home: Scaffold(body: child));

final _builds = <String, int>{};

class _Expensive extends StatelessWidget {
  const _Expensive(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    _builds[name] = (_builds[name] ?? 0) + 1;
    return const SizedBox(width: 10, height: 10);
  }
}

class _Parent extends StatefulWidget {
  const _Parent();

  @override
  State<_Parent> createState() => _ParentState();
}

class _ParentState extends State<_Parent> {
  void rebuild() => setState(() {});

  @override
  Widget build(BuildContext context) =>
      // ignore: prefer_const_constructors
      Column(children: [const _Expensive('const'), _Expensive('new')]);
}

class _CountingPainter extends CustomPainter {
  _CountingPainter(this.color, this.onPaint);

  final Color color;
  final VoidCallback onPaint;

  @override
  void paint(Canvas canvas, Size size) {
    onPaint();
    canvas.drawRect(Offset.zero & size, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_CountingPainter oldDelegate) => false;
}

void main() {
  setUp(_builds.clear);

  group('exercise 1: predictions', () {
    testWidgets('const and rebuilds', (tester) async {
      await tester.pumpWidget(const Directionality(textDirection: TextDirection.ltr, child: _Parent()));
      final state = tester.state<_ParentState>(find.byType(_Parent));
      for (var i = 0; i < 3; i++) {
        state.rebuild();
        await tester.pump();
      }
      final real = (_builds['const']!, _builds['new']!);
      expect(rebuildsWithAndWithoutConst(), real, reason: 'the builds were $real');
    });

    testWidgets('ValueListenableBuilder and its child', (tester) async {
      final counter = ValueNotifier(0);
      addTearDown(counter.dispose);
      var builderRuns = 0;
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: ValueListenableBuilder<int>(
            valueListenable: counter,
            child: const _Expensive('child'),
            builder: (context, value, child) {
              builderRuns++;
              return Row(children: [Text('$value'), child!]);
            },
          ),
        ),
      );
      for (var i = 0; i < 3; i++) {
        counter.value++;
        await tester.pump();
      }
      final real = (builderRuns, _builds['child']!);
      expect(valueListenableBuilderRuns(), real, reason: 'the runs were $real');
    });

    testWidgets('a lazy list', (tester) async {
      var built = 0;
      await tester.pumpWidget(
        _app(
          ListView.builder(
            itemCount: 100000,
            itemExtent: 50,
            itemBuilder: (context, i) {
              built++;
              return Text('$i');
            },
          ),
        ),
      );
      expect(lazyListItemsBuilt(), built, reason: '$built items were built');
    });

    testWidgets('shouldRepaint false and a new painter', (tester) async {
      var paints = 0;
      Widget chart(Color color) => Center(
        child: RepaintBoundary(
          child: CustomPaint(size: const Size(50, 50), painter: _CountingPainter(color, () => paints++)),
        ),
      );
      await tester.pumpWidget(chart(const Color(0xFFFF0000)));
      await tester.pumpWidget(chart(const Color(0xFF00FF00)));
      final repainted = paints > 1;
      expect(repaintsWhenShouldRepaintIsFalse(), repainted, reason: 'paint ran $paints times');
    });
  });

  group('exercise 2: TickerPage', () {
    testWidgets('ticks without rebuilding the heavy panel', (tester) async {
      var heavy = 0;
      await tester.pumpWidget(_app(TickerPage(title: 'Report', onHeavyBuild: () => heavy++)));
      expect(find.text('Elapsed: 0s'), findsOneWidget);
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(find.text('Elapsed: 5s'), findsOneWidget);
      expect(find.text('Report'), findsOneWidget);
      expect(heavy, 1, reason: 'HeavyPanel built $heavy times; the ticks must not rebuild it');
    });

    testWidgets('a new title rebuilds the panel and keeps the count', (tester) async {
      var heavy = 0;
      await tester.pumpWidget(_app(TickerPage(title: 'A', onHeavyBuild: () => heavy++)));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpWidget(_app(TickerPage(title: 'B', onHeavyBuild: () => heavy++)));
      expect(find.text('B'), findsOneWidget);
      expect(find.text('Elapsed: 2s'), findsOneWidget, reason: 'the counter keeps its state');
      expect(heavy, 2);
    });

    testWidgets('leaves no timer behind', (tester) async {
      await tester.pumpWidget(_app(TickerPage(title: 'A', onHeavyBuild: () {})));
      await tester.pumpWidget(_app(const SizedBox()));
      // A periodic timer left running would fail the test when it ends.
    });
  });

  group('exercise 3: BarChartPainter', () {
    const blue = Color(0xFF0000FF);

    test('shouldRepaint compares colour and values', () {
      final a = BarChartPainter(values: [1, 2], color: blue);
      expect(a.shouldRepaint(BarChartPainter(values: [1, 2], color: blue)), isFalse,
          reason: 'equal values in a new list are not a change');
      expect(a.shouldRepaint(BarChartPainter(values: [1, 3], color: blue)), isTrue);
      expect(a.shouldRepaint(BarChartPainter(values: [1, 2, 0], color: blue)), isTrue);
      expect(
        a.shouldRepaint(BarChartPainter(values: [1, 2], color: const Color(0xFFFF0000))),
        isTrue,
      );
    });

    testWidgets('paints one bar per value', (tester) async {
      await tester.pumpWidget(
        const Center(child: BarChart(values: [1, 4, 2, 0], color: blue, size: Size(200, 100))),
      );
      expect(
        find.byType(BarChart),
        paints
          ..rect(rect: const Rect.fromLTRB(0, 75, 50, 100), color: blue)
          ..rect(rect: const Rect.fromLTRB(50, 0, 100, 100), color: blue)
          ..rect(rect: const Rect.fromLTRB(100, 50, 150, 100), color: blue)
          ..everything((method, args) => method != #drawRect),
      );
    });

    testWidgets('paints nothing for no data', (tester) async {
      await tester.pumpWidget(const Center(child: BarChart(values: [])));
      expect(find.byType(BarChart), isNot(paints..rect()));
      await tester.pumpWidget(const Center(child: BarChart(values: [0, -1])));
      expect(find.byType(BarChart), isNot(paints..rect()));
    });

    testWidgets('BarChart has the given size', (tester) async {
      await tester.pumpWidget(const Center(child: BarChart(values: [1], size: Size(120, 40))));
      expect(tester.getSize(find.byType(BarChart)), const Size(120, 40));
    });
  });

  group('exercise 4: RenderStripes', () {
    const a = Color(0xFFFF0000);
    const b = Color(0xFF00FF00);

    testWidgets('takes the full width and count * stripeHeight', (tester) async {
      await tester.pumpWidget(
        const Align(alignment: Alignment.topLeft, child: Stripes(count: 3, stripeHeight: 20)),
      );
      expect(tester.getSize(find.byType(Stripes)), const Size(800, 60));
    });

    testWidgets('obeys tight constraints', (tester) async {
      await tester.pumpWidget(
        const Center(
          child: SizedBox(width: 50, height: 30, child: Stripes(count: 10, stripeHeight: 20)),
        ),
      );
      expect(tester.getSize(find.byType(Stripes)), const Size(50, 30));
    });

    testWidgets('uses 100 when the width is unbounded', (tester) async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            alignment: Alignment.topLeft,
            child: Row(children: [Stripes(count: 2, stripeHeight: 5)]),
          ),
        ),
      );
      expect(tester.getSize(find.byType(Stripes)), const Size(100, 10));
    });

    testWidgets('paints alternating stripes', (tester) async {
      await tester.pumpWidget(
        const Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: 40, child: Stripes(count: 3, stripeHeight: 10, even: a, odd: b)),
        ),
      );
      expect(
        find.byType(Stripes),
        paints
          ..rect(rect: const Rect.fromLTWH(0, 0, 40, 10), color: a)
          ..rect(rect: const Rect.fromLTWH(0, 10, 40, 10), color: b)
          ..rect(rect: const Rect.fromLTWH(0, 20, 40, 10), color: a),
      );
    });

    testWidgets('a colour change repaints without layout', (tester) async {
      await tester.pumpWidget(const Center(child: Stripes(count: 3, even: a, odd: b)));
      final render = tester.renderObject<RenderStripes>(find.byType(Stripes));
      render.even = a;
      expect(render.debugNeedsPaint, isFalse, reason: 'the same colour changes nothing');
      render.even = b;
      expect(render.debugNeedsLayout, isFalse, reason: 'a colour does not change the size');
      expect(render.debugNeedsPaint, isTrue);
      await tester.pump();
      render.count = 3;
      expect(render.debugNeedsLayout, isFalse, reason: 'the same count changes nothing');
      render.count = 4;
      expect(render.debugNeedsLayout, isTrue);
      await tester.pump();
      render.stripeHeight = 12;
      expect(render.debugNeedsLayout, isTrue);
    });

    testWidgets('a new widget updates the render object', (tester) async {
      await tester.pumpWidget(const Center(child: Stripes(count: 2, stripeHeight: 10)));
      final render = tester.renderObject<RenderStripes>(find.byType(Stripes));
      await tester.pumpWidget(const Center(child: Stripes(count: 5, stripeHeight: 10, even: b)));
      expect(tester.renderObject(find.byType(Stripes)), same(render), reason: 'reused, not new');
      expect(tester.getSize(find.byType(Stripes)).height, 50);
      expect(render.even, b);
    });

    testWidgets('is hit everywhere inside', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        Center(
          child: GestureDetector(onTap: () => taps++, child: const Stripes(count: 2)),
        ),
      );
      await tester.tapAt(tester.getTopLeft(find.byType(Stripes)) + const Offset(1, 1));
      expect(taps, 1);
    });
  });

  group('exercise 5: ContactList', () {
    testWidgets('builds only what is near the screen', (tester) async {
      final built = <int>{};
      await tester.pumpWidget(_app(ContactList(count: 100000, onItemBuild: built.add)));
      expect(find.text('Contact 0'), findsOneWidget);
      expect(built.length, lessThan(30), reason: '${built.length} rows were built');
    });

    testWidgets('jumps to the end without building the middle', (tester) async {
      final built = <int>{};
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(ContactList(count: 100000, controller: controller, onItemBuild: built.add)),
      );
      controller.jumpTo(controller.position.maxScrollExtent);
      await tester.pump();
      expect(find.text('Contact 99999'), findsOneWidget);
      expect(built.length, lessThan(60), reason: '${built.length} rows were built');
      expect(tester.getSize(find.text('Contact 99999')).height, 48);
    });
  });
}
