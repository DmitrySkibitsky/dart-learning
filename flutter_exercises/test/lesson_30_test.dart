import 'package:flutter_course/lesson_30/greeting.dart';
import 'package:flutter_course/lesson_30/predictions.dart';
import 'package:flutter_course/lesson_30/todo_input.dart';
import 'package:flutter_course/lesson_30/todo_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'lesson_30/checks.dart';

Widget _app(Widget child) => MaterialApp(home: Scaffold(body: child));

class _Delayed extends StatefulWidget {
  const _Delayed();

  @override
  State<_Delayed> createState() => _DelayedState();
}

class _DelayedState extends State<_Delayed> {
  var _done = false;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () async {
      await Future<void>.delayed(const Duration(seconds: 1));
      if (mounted) setState(() => _done = true);
    },
    child: Text(_done ? 'done' : 'start'),
  );
}

/// A `TodoInput` with one promise broken, chosen by [bug].
enum _Bug { keepsText, addsBlank, ignoresEnter, noTrim, newestFirst }

class _BuggyTodoInput extends StatefulWidget {
  const _BuggyTodoInput(this.bug);

  final _Bug bug;

  @override
  State<_BuggyTodoInput> createState() => _BuggyTodoInputState();
}

class _BuggyTodoInputState extends State<_BuggyTodoInput> {
  final _controller = TextEditingController();
  final _items = <String>[];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _add() {
    final bug = widget.bug;
    final text = bug == _Bug.noTrim ? _controller.text : _controller.text.trim();
    if (bug != _Bug.keepsText) _controller.clear();
    if (text.trim().isEmpty && bug != _Bug.addsBlank) return;
    setState(() => bug == _Bug.newestFirst ? _items.insert(0, text) : _items.add(text));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TextField(
          controller: _controller,
          onSubmitted: widget.bug == _Bug.ignoresEnter ? null : (_) => _add(),
        ),
        TextButton(onPressed: _add, child: const Text('Add')),
        for (final item in _items) Text(item),
      ],
    );
  }
}

void main() {
  group('exercise 1: predictions', () {
    testWidgets('pump and a delayed future', (tester) async {
      await tester.pumpWidget(_app(const _Delayed()));
      await tester.tap(find.text('start'));
      final seen = <bool>[];
      await tester.pump();
      seen.add(find.text('done').evaluate().isNotEmpty);
      await tester.pump(const Duration(milliseconds: 500));
      seen.add(find.text('done').evaluate().isNotEmpty);
      await tester.pump(const Duration(milliseconds: 500));
      seen.add(find.text('done').evaluate().isNotEmpty);
      expect(doneVisibleAfterPumps(), seen, reason: 'the test saw $seen');
    });

    testWidgets('pumpAndSettle and an endless animation', (tester) async {
      await tester.pumpWidget(_app(const Center(child: CircularProgressIndicator())));
      var threw = false;
      try {
        await tester.pumpAndSettle();
      } on FlutterError {
        threw = true;
      }
      expect(pumpAndSettleThrowsWithSpinner(), threw, reason: 'it ${threw ? 'threw' : 'settled'}');
    });

    testWidgets('finders and a hidden IndexedStack child', (tester) async {
      await tester.pumpWidget(
        _app(const IndexedStack(index: 0, children: [Text('first'), Text('second')])),
      );
      final found = find.text('second').evaluate().length;
      expect(hiddenIndexedStackChildrenFound(), found, reason: 'found $found');
    });

    testWidgets('the default test view', (tester) async {
      final size = tester.view.physicalSize / tester.view.devicePixelRatio;
      expect(testViewLogicalSize(), (size.width, size.height), reason: 'the view is $size');
    });
  });

  group('exercise 2: Greeting', () {
    Future<void> pumpAt(WidgetTester tester, DateTime time) => tester.pumpWidget(
      ProviderScope(
        overrides: [clockProvider.overrideWithValue(() => time)],
        child: _app(const Greeting(name: 'Ada')),
      ),
    );

    final cases = {
      DateTime(2026, 1, 1, 4, 59): 'Good evening, Ada',
      DateTime(2026, 1, 1, 5): 'Good morning, Ada',
      DateTime(2026, 1, 1, 11, 59): 'Good morning, Ada',
      DateTime(2026, 1, 1, 12): 'Good afternoon, Ada',
      DateTime(2026, 1, 1, 17, 59): 'Good afternoon, Ada',
      DateTime(2026, 1, 1, 18): 'Good evening, Ada',
      DateTime(2026, 1, 1, 0): 'Good evening, Ada',
    };
    for (final MapEntry(key: time, value: text) in cases.entries) {
      testWidgets('at ${time.hour}:${time.minute}', (tester) async {
        await pumpAt(tester, time);
        expect(find.text(text), findsOneWidget);
      });
    }

    test('the app clock is DateTime.now', () {
      final container = ProviderContainer.test();
      final now = container.read(clockProvider)();
      expect(now.difference(DateTime.now()).inSeconds.abs(), lessThan(2));
    });
  });

  group('exercise 3: FakeTodoRepository', () {
    test('load returns a copy of the initial list', () async {
      final initial = ['a'];
      final repo = FakeTodoRepository(initial);
      final loaded = await repo.load();
      expect(loaded, ['a']);
      loaded.add('x');
      initial.add('y');
      expect(await repo.load(), ['a'], reason: 'neither list may share state with the fake');
      expect(repo.loadCalls, 2);
    });

    test('add appends and records', () async {
      final repo = FakeTodoRepository();
      await repo.add('one');
      await repo.add('two');
      expect(await repo.load(), ['one', 'two']);
      expect(repo.added, ['one', 'two']);
    });

    test('failNextLoad fails once', () async {
      final repo = FakeTodoRepository(['a'])..failNextLoad = StateError('down');
      await expectLater(repo.load(), throwsStateError);
      expect(repo.failNextLoad, isNull);
      expect(await repo.load(), ['a']);
    });

    testWidgets('latency delays load in fake time', (tester) async {
      final repo = FakeTodoRepository(['a'])..latency = const Duration(seconds: 2);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [todoRepositoryProvider.overrideWithValue(repo)],
          child: _app(const TodoListPage()),
        ),
      );
      expect(find.text('loading'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1999));
      expect(find.text('loading'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump();
      expect(find.text('a'), findsOneWidget);
    });

    testWidgets('drives the page through error and add', (tester) async {
      final repo = FakeTodoRepository(['a'])..failNextLoad = Exception('offline');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [todoRepositoryProvider.overrideWithValue(repo)],
          child: _app(const TodoListPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Error: Exception: offline'), findsOneWidget);
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      expect(repo.added, ['New task']);
      expect(find.text('a'), findsOneWidget);
      expect(find.text('New task'), findsOneWidget);
      expect(repo.loadCalls, 2);
    });
  });

  group('exercise 4: checkTodoInput', () {
    testWidgets('passes for the real TodoInput', (tester) async {
      await checkTodoInput(tester, _app(const TodoInput()));
    });

    for (final bug in _Bug.values) {
      testWidgets('catches the bug ${bug.name}', (tester) async {
        Object? failure;
        try {
          await checkTodoInput(tester, _app(_BuggyTodoInput(bug)));
        } on TestFailure catch (e) {
          failure = e;
        }
        expect(failure, isNotNull, reason: 'checkTodoInput passed a widget with ${bug.name}');
      });
    }
  });
}
