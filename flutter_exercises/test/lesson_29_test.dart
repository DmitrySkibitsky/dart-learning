import 'dart:async';

import 'package:flutter_course/lesson_29/predictions.dart';
import 'package:flutter_course/lesson_29/save_button.dart';
import 'package:flutter_course/lesson_29/search.dart';
import 'package:flutter_course/lesson_29/user_card.dart';
import 'package:flutter_course/lesson_29/user_name_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child) => MaterialApp(home: Scaffold(body: child));

class _FutureInBuild extends StatefulWidget {
  const _FutureInBuild({required this.load});

  final Future<int> Function() load;

  @override
  State<_FutureInBuild> createState() => _FutureInBuildState();
}

class _FutureInBuildState extends State<_FutureInBuild> {
  void rebuild() => setState(() {});

  @override
  Widget build(BuildContext context) => FutureBuilder<int>(
    future: widget.load(),
    builder: (context, snapshot) => Text('${snapshot.data}'),
  );
}

/// A fake that answers each call when the test says so.
class _FakeRepository implements UserRepository {
  final calls = <int>[];
  final pending = <Completer<String>>[];

  @override
  Future<String> fetchName(int id) {
    calls.add(id);
    final completer = Completer<String>();
    pending.add(completer);
    return completer.future;
  }
}

void main() {
  group('exercise 1: predictions', () {
    testWidgets('a future created in build', (tester) async {
      var calls = 0;
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: _FutureInBuild(load: () async => ++calls),
        ),
      );
      final state = tester.state<_FutureInBuildState>(find.byType(_FutureInBuild));
      for (var i = 0; i < 3; i++) {
        state.rebuild();
        await tester.pump();
      }
      expect(loadCallsWithFutureInBuild(), calls, reason: 'load ran $calls times');
    });

    testWidgets('the first frame of a completed future', (tester) async {
      final frames = <String>[];
      await tester.pumpWidget(
        FutureBuilder<int>(
          future: Future.value(42),
          builder: (context, s) {
            frames.add('${s.connectionState.name}:${s.data}');
            return const SizedBox();
          },
        ),
      );
      expect(firstFrameOfCompletedFuture(), frames.first, reason: 'the first frame got $frames');
    });

    testWidgets('what a StreamBuilder sees of a fast stream', (tester) async {
      final frames = <String>[];
      await tester.pumpWidget(
        StreamBuilder<int>(
          stream: Stream.fromIterable([1, 2, 3]),
          builder: (context, s) {
            frames.add('${s.connectionState.name}:${s.data}');
            return const SizedBox();
          },
        ),
      );
      await tester.pump();
      expect(streamBuilderFrames(), frames, reason: 'the builder got $frames');
    });

    testWidgets('when() while refreshing', (tester) async {
      var calls = 0;
      final provider = FutureProvider<int>((ref) async {
        calls++;
        await Future<void>.delayed(const Duration(milliseconds: 10));
        return calls;
      });
      final container = ProviderContainer.test();
      container.listen(provider, (_, _) {});
      await tester.pump(const Duration(milliseconds: 10));
      container.invalidate(provider);
      final rendered = container
          .read(provider)
          .when(data: (d) => 'data:$d', error: (e, s) => 'error', loading: () => 'loading');
      await tester.pump(const Duration(milliseconds: 10));
      expect(whenWhileRefreshing(), rendered, reason: 'it rendered $rendered');
    });

    testWidgets('when() after the first failure', (tester) async {
      final provider = FutureProvider<int>((ref) async => throw Exception('offline'));
      final container = ProviderContainer.test();
      container.listen(provider, (_, _) {});
      await tester.pump();
      final rendered = container
          .read(provider)
          .when(data: (d) => 'data:$d', error: (e, s) => 'error', loading: () => 'loading');
      container.dispose(); // stops the pending retries
      expect(whenAfterFirstFailure(), rendered, reason: 'it rendered $rendered');
    });
  });

  group('exercise 2: UserCard', () {
    late List<int> calls;
    late List<Completer<String>> pending;

    Future<String> load(int id) {
      calls.add(id);
      final c = Completer<String>();
      pending.add(c);
      return c.future;
    }

    setUp(() {
      calls = [];
      pending = [];
    });

    testWidgets('loads once and shows the name', (tester) async {
      await tester.pumpWidget(_app(UserCard(userId: 1, loadUser: load)));
      expect(find.text('loading'), findsOneWidget);
      pending.single.complete('Ada');
      await tester.pump();
      expect(find.text('Ada'), findsOneWidget);
      expect(calls, [1]);
    });

    testWidgets('a rebuild with the same id does not load again', (tester) async {
      await tester.pumpWidget(_app(UserCard(userId: 1, loadUser: load)));
      await tester.pumpWidget(_app(UserCard(userId: 1, loadUser: load)));
      await tester.pumpWidget(_app(UserCard(userId: 1, loadUser: load)));
      expect(calls, [1], reason: 'the future must not be created in build');
    });

    testWidgets('a new id loads again and drops the old answer', (tester) async {
      await tester.pumpWidget(_app(UserCard(userId: 1, loadUser: load)));
      await tester.pumpWidget(_app(UserCard(userId: 2, loadUser: load)));
      expect(calls, [1, 2]);
      pending[1].complete('Grace');
      await tester.pump();
      pending[0].complete('Ada');
      await tester.pump();
      expect(find.text('Grace'), findsOneWidget);
      expect(find.text('Ada'), findsNothing, reason: 'the answer for user 1 is stale');
    });

    testWidgets('an error offers Retry, which loads again', (tester) async {
      await tester.pumpWidget(_app(UserCard(userId: 1, loadUser: load)));
      pending.single.completeError(StateError('offline'));
      await tester.pump();
      expect(find.text('Error: Bad state: offline'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(calls, [1, 1]);
      expect(find.text('loading'), findsOneWidget);
      pending.last.complete('Ada');
      await tester.pump();
      expect(find.text('Ada'), findsOneWidget);
    });
  });

  group('exercise 3: UserNameView', () {
    late _FakeRepository repo;

    Future<void> pumpView(WidgetTester tester, {int id = 1}) async {
      await tester.pumpWidget(
        ProviderScope(
          // Riverpod retries failed providers by default; the tests want the error at once.
          retry: (retryCount, error) => null,
          overrides: [userRepositoryProvider.overrideWithValue(repo)],
          child: _app(UserNameView(id: id)),
        ),
      );
    }

    setUp(() => repo = _FakeRepository());

    testWidgets('shows loading, then the name', (tester) async {
      await pumpView(tester, id: 7);
      expect(find.text('loading'), findsOneWidget);
      expect(repo.calls, [7]);
      repo.pending.single.complete('Ada');
      await tester.pump();
      expect(find.text('Ada'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });

    testWidgets('Reload keeps the name on screen with a progress bar', (tester) async {
      await pumpView(tester);
      repo.pending.single.complete('Ada');
      await tester.pump();
      await tester.tap(find.text('Reload'));
      await tester.pump();
      expect(repo.calls, [1, 1]);
      expect(find.text('Ada'), findsOneWidget, reason: 'the old name stays while reloading');
      expect(find.text('loading'), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      repo.pending.last.complete('Ada Lovelace');
      await tester.pump();
      expect(find.text('Ada Lovelace'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });

    testWidgets('an error offers Retry', (tester) async {
      await pumpView(tester);
      repo.pending.single.completeError(Exception('offline'));
      await tester.pump();
      expect(find.text('Error: Exception: offline'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(repo.calls, [1, 1]);
      expect(find.text('Error: Exception: offline'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      repo.pending.last.complete('Ada');
      await tester.pump();
      expect(find.text('Ada'), findsOneWidget);
    });

    testWidgets('two views of the same id share one request', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [userRepositoryProvider.overrideWithValue(repo)],
          child: _app(const Column(children: [UserNameView(id: 3), UserNameView(id: 3)])),
        ),
      );
      repo.pending.single.complete('Ada');
      await tester.pump();
      expect(repo.calls, [3], reason: 'one provider per id, shared by both views');
      expect(find.text('Ada'), findsNWidgets(2));
    });
  });

  group('exercise 4: SearchNotifier', () {
    late List<String> queries;
    late Map<String, Completer<List<String>>> answers;

    Future<List<String>> api(String query) {
      queries.add(query);
      return (answers[query] = Completer<List<String>>()).future;
    }

    setUp(() {
      queries = [];
      answers = {};
    });

    ProviderContainer makeContainer() {
      final container = ProviderContainer.test(
        overrides: [searchApiProvider.overrideWithValue(api)],
        retry: (retryCount, error) => null,
      );
      container.listen(searchProvider, (_, _) {});
      return container;
    }

    testWidgets('starts empty', (tester) async {
      final container = makeContainer();
      expect(container.read(searchProvider), isA<AsyncData<List<String>>>());
      expect(container.read(searchProvider).value, isEmpty);
    });

    testWidgets('waits for a pause in typing', (tester) async {
      final container = makeContainer();
      final notifier = container.read(searchProvider.notifier);
      notifier.setQuery('a');
      await tester.pump(const Duration(milliseconds: 200));
      notifier.setQuery('ab');
      await tester.pump(const Duration(milliseconds: 200));
      notifier.setQuery('abc');
      await tester.pump(const Duration(milliseconds: 299));
      expect(queries, isEmpty, reason: 'nothing should be sent before a 300 ms pause');
      await tester.pump(const Duration(milliseconds: 1));
      expect(queries, ['abc']);
      expect(container.read(searchProvider), isA<AsyncLoading<List<String>>>());
      answers['abc']!.complete(['abc1', 'abc2']);
      await tester.pump();
      expect(container.read(searchProvider).value, ['abc1', 'abc2']);
    });

    testWidgets('trims the query; a blank query clears at once', (tester) async {
      final container = makeContainer();
      final notifier = container.read(searchProvider.notifier);
      notifier.setQuery('  x ');
      await tester.pump(searchDebounce);
      expect(queries, ['x']);
      answers['x']!.complete(['x1']);
      await tester.pump();
      notifier.setQuery('   ');
      expect(container.read(searchProvider).value, isEmpty);
      await tester.pump(searchDebounce);
      expect(queries, ['x'], reason: 'a blank query is never sent');
    });

    testWidgets('a late answer for an old query is dropped', (tester) async {
      final container = makeContainer();
      final notifier = container.read(searchProvider.notifier);
      notifier.setQuery('old');
      await tester.pump(searchDebounce);
      notifier.setQuery('new');
      await tester.pump(searchDebounce);
      expect(queries, ['old', 'new']);
      answers['new']!.complete(['fresh']);
      await tester.pump();
      answers['old']!.complete(['stale']);
      await tester.pump();
      expect(container.read(searchProvider).value, ['fresh']);
    });

    testWidgets('errors become AsyncError', (tester) async {
      final container = makeContainer();
      container.read(searchProvider.notifier).setQuery('q');
      await tester.pump(searchDebounce);
      answers['q']!.completeError(Exception('offline'));
      await tester.pump();
      expect(container.read(searchProvider), isA<AsyncError<List<String>>>());
    });

    testWidgets('disposing cancels the pending search', (tester) async {
      final container = makeContainer();
      container.read(searchProvider.notifier).setQuery('q');
      await tester.pump(const Duration(milliseconds: 100));
      container.dispose();
      await tester.pump(searchDebounce);
      expect(queries, isEmpty, reason: 'the timer must be cancelled in ref.onDispose');
    });

    testWidgets('SearchPanel shows the results of what is typed', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [searchApiProvider.overrideWithValue(api)],
          child: _app(const SearchPanel()),
        ),
      );
      await tester.enterText(find.byType(TextField), 'fl');
      await tester.pump(searchDebounce);
      expect(find.text('loading'), findsOneWidget);
      answers['fl']!.complete(['flutter', 'flame']);
      // Riverpod hands the new state to widgets on its own schedule, which can take one more
      // frame than the provider needs; pumpAndSettle covers both.
      await tester.pumpAndSettle();
      expect(find.text('flutter'), findsOneWidget);
      expect(find.text('flame'), findsOneWidget);
    });
  });

  group('exercise 5: SaveButton', () {
    testWidgets('shows progress, then Saved', (tester) async {
      final completer = Completer<void>();
      var calls = 0;
      await tester.pumpWidget(
        _app(
          SaveButton(
            save: () {
              calls++;
              return completer.future;
            },
          ),
        ),
      );
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(find.text('Saving…'), findsOneWidget);
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(calls, 1, reason: 'the button must be disabled while saving');
      completer.complete();
      await tester.pump();
      expect(find.text('Saved'), findsOneWidget);
      await tester.tap(find.text('Save'));
      expect(calls, 2, reason: 'the button is enabled again');
    });

    testWidgets('shows the error', (tester) async {
      await tester.pumpWidget(_app(SaveButton(save: () async => throw Exception('disk full'))));
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(find.text('Failed: Exception: disk full'), findsOneWidget);
    });

    testWidgets('leaving the tree while saving breaks nothing', (tester) async {
      final completer = Completer<void>();
      await tester.pumpWidget(_app(SaveButton(save: () => completer.future)));
      await tester.tap(find.text('Save'));
      await tester.pump();
      await tester.pumpWidget(_app(const SizedBox()));
      completer.complete();
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'no setState after dispose');
    });

    testWidgets('leaving the tree while a save fails breaks nothing', (tester) async {
      final completer = Completer<void>();
      await tester.pumpWidget(_app(SaveButton(save: () => completer.future)));
      await tester.tap(find.text('Save'));
      await tester.pump();
      await tester.pumpWidget(_app(const SizedBox()));
      completer.completeError(Exception('late'));
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'no setState after dispose');
    });
  });
}
