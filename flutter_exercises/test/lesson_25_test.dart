import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_course/lesson_25/counter_scope.dart';
import 'package:flutter_course/lesson_25/predict_rebuilds.dart';
import 'package:flutter_course/lesson_25/user_scope.dart';

Widget host(Widget child) =>
    Directionality(textDirection: TextDirection.ltr, child: child);

List<String> texts(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .map((text) => text.data!)
    .toList();

class _Counter {
  int value = 0;
}

/// Counts its builds and shows what [read] returns: a widget as it is,
/// anything else as text.
class Probe<T> extends StatelessWidget {
  Probe(this.read, {super.key});

  final T Function(BuildContext context) read;
  final _builds = _Counter();

  int get builds => _builds.value;

  @override
  Widget build(BuildContext context) {
    _builds.value++;
    final value = read(context);
    return value is Widget ? value : Text('$value');
  }
}

void main() {
  group('exercise 1: predict who rebuilds', () {
    Future<ScoreHostState> start(WidgetTester tester) async {
      await tester.pumpWidget(host(const ScoreHost()));
      buildLog.clear();
      return tester.state<ScoreHostState>(find.byType(ScoreHost));
    }

    testWidgets('A: the value changes', (tester) async {
      final state = await start(tester);
      state.setValue(2);
      await tester.pump();
      expect(
        predictedRebuildsOnChange,
        buildLog,
        reason: 'these labels were built: $buildLog',
      );
    });

    testWidgets('B: the same value again', (tester) async {
      final state = await start(tester);
      state.setValue(2);
      await tester.pump();
      buildLog.clear();
      state.setValue(2);
      await tester.pump();
      expect(
        predictedRebuildsOnSameValue,
        buildLog,
        reason: 'these labels were built: $buildLog',
      );
    });

    testWidgets('C: what the labels show', (tester) async {
      final state = await start(tester);
      state.setValue(2);
      await tester.pump();
      expect(
        predictedTextsAfterChange,
        texts(tester),
        reason: 'the labels show ${texts(tester)}',
      );
    });
  });

  group('exercise 2: CounterScope and CounterHost', () {
    testWidgets('of and maybeOf find the scope', (tester) async {
      final probe = Probe((context) => CounterScope.of(context).count);
      await tester.pumpWidget(
        host(CounterScope(count: 3, increment: () {}, child: probe)),
      );
      expect(find.text('3'), findsOneWidget);
      final context = tester.element(find.byWidget(probe));
      expect(CounterScope.maybeOf(context)?.count, 3);
    });

    testWidgets('of throws a FlutterError without a scope', (tester) async {
      await tester.pumpWidget(host(const SizedBox()));
      final context = tester.element(find.byType(SizedBox));
      expect(CounterScope.maybeOf(context), isNull);
      expect(
        () => CounterScope.of(context),
        throwsA(
          isA<FlutterError>().having(
            (e) => e.message,
            'message',
            contains('CounterScope'),
          ),
        ),
      );
    });

    testWidgets('dependents rebuild only when count changes', (tester) async {
      final probe = Probe((context) => CounterScope.of(context).count);
      await tester.pumpWidget(
        host(CounterScope(count: 1, increment: () {}, child: probe)),
      );
      await tester.pumpWidget(
        host(CounterScope(count: 1, increment: () {}, child: probe)),
      );
      expect(probe.builds, 1, reason: 'a new closure alone must not notify');
      await tester.pumpWidget(
        host(CounterScope(count: 2, increment: () {}, child: probe)),
      );
      expect(probe.builds, 2);
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('CounterHost provides the count and increment', (tester) async {
      final probe = Probe((context) {
        final scope = CounterScope.of(context);
        return GestureDetector(
          onTap: scope.increment,
          child: Text('n=${scope.count}'),
        );
      });
      final plain = Probe((context) => 'plain');
      await tester.pumpWidget(
        host(CounterHost(initial: 5, child: Column(children: [probe, plain]))),
      );
      expect(find.text('n=5'), findsOneWidget);
      await tester.tap(find.text('n=5'));
      await tester.pump();
      expect(find.text('n=6'), findsOneWidget);
      expect(
        plain.builds,
        1,
        reason:
            'only dependents rebuild: pass child through, do not rebuild it',
      );
    });
  });

  group('exercise 3: context below the provider', () {
    testWidgets('shows and increments the count', (tester) async {
      await tester.pumpWidget(host(const SelfContainedCounter(initial: 2)));
      expect(tester.takeException(), isNull);
      expect(find.text('count: 2'), findsOneWidget);
      await tester.tap(find.text('count: 2'));
      await tester.pump();
      await tester.tap(find.text('count: 3'));
      await tester.pump();
      expect(find.text('count: 4'), findsOneWidget);
    });

    testWidgets('two counters are independent', (tester) async {
      await tester.pumpWidget(
        host(
          const Column(
            children: [
              SelfContainedCounter(key: Key('a')),
              SelfContainedCounter(key: Key('b'), initial: 10),
            ],
          ),
        ),
      );
      await tester.tap(find.text('count: 0'));
      await tester.pump();
      expect(texts(tester), ['count: 1', 'count: 10']);
    });
  });

  group('exercise 4: UserScope with aspects', () {
    late Probe<String> nameProbe;
    late Probe<int> ageProbe;

    Future<void> pumpUser(WidgetTester tester, String name, int age) {
      return tester.pumpWidget(
        host(
          UserScope(
            name: name,
            age: age,
            child: Column(children: [nameProbe, ageProbe]),
          ),
        ),
      );
    }

    setUp(() {
      nameProbe = Probe(UserScope.nameOf);
      ageProbe = Probe(UserScope.ageOf);
    });

    testWidgets('reads name and age', (tester) async {
      await pumpUser(tester, 'Ann', 30);
      expect(texts(tester), ['Ann', '30']);
    });

    testWidgets('an age change does not rebuild name readers', (tester) async {
      await pumpUser(tester, 'Ann', 30);
      await pumpUser(tester, 'Ann', 31);
      expect(texts(tester), ['Ann', '31']);
      expect(nameProbe.builds, 1, reason: 'the name did not change');
      expect(ageProbe.builds, 2);
    });

    testWidgets('a name change does not rebuild age readers', (tester) async {
      await pumpUser(tester, 'Ann', 30);
      await pumpUser(tester, 'Bob', 30);
      expect(texts(tester), ['Bob', '30']);
      expect(nameProbe.builds, 2);
      expect(ageProbe.builds, 1);
    });

    testWidgets('nothing rebuilds when nothing changed', (tester) async {
      await pumpUser(tester, 'Ann', 30);
      await pumpUser(tester, 'Ann', 30);
      expect(nameProbe.builds, 1);
      expect(ageProbe.builds, 1);
    });

    testWidgets('throws a FlutterError without a scope', (tester) async {
      await tester.pumpWidget(host(const SizedBox()));
      final context = tester.element(find.byType(SizedBox));
      expect(() => UserScope.nameOf(context), throwsA(isA<FlutterError>()));
    });
  });
}
