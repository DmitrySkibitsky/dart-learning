import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override, ProviderException;
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_course/lesson_26/cart.dart';
import 'package:flutter_course/lesson_26/predict_providers.dart';
import 'package:flutter_course/lesson_26/todos.dart';
import 'package:flutter_course/lesson_26/users.dart';

Widget host(Widget child, {List<Override> overrides = const []}) =>
    ProviderScope(
      overrides: overrides,
      // A failing provider is retried after a delay by default; the pending
      // timer would fail a widget test.
      retry: (retryCount, error) => null,
      child: Directionality(textDirection: TextDirection.ltr, child: child),
    );

Future<void> tick() => Future<void>.delayed(Duration.zero);

List<String> logOf(void Function() step) {
  providerLog.clear();
  step();
  return List.of(providerLog);
}

/// A repository whose answers the test completes by hand.
class FakeRepository implements UserRepository {
  final requests = <int>[];
  final _pending = <int, Completer<String>>{};

  @override
  Future<String> fetchName(int id) {
    requests.add(id);
    return (_pending[id] = Completer<String>()).future;
  }

  void answer(int id, String name) => _pending[id]!.complete(name);

  void fail(int id, Object error) => _pending[id]!.completeError(error);
}

void main() {
  group('exercise 1: predict what providers do', () {
    test('A: read twice', () {
      final container = ProviderContainer.test();
      final log = logOf(() {
        container.read(doubledProvider);
        container.read(doubledProvider);
      });
      expect(predictedReadTwice, log, reason: 'the log is $log');
    });

    test('B: increment while nobody listens, then read', () {
      final container = ProviderContainer.test();
      container.read(doubledProvider);
      final afterIncrement = logOf(
        () => container.read(counterProvider.notifier).increment(),
      );
      expect(
        predictedIncrementUnwatched,
        afterIncrement,
        reason: 'the log is $afterIncrement',
      );
      final afterRead = logOf(() => container.read(doubledProvider));
      expect(
        predictedReadAfterIncrement,
        afterRead,
        reason: 'the log is $afterRead',
      );
    });

    test('C: what a listener receives', () async {
      final container = ProviderContainer.test();
      final values = <int>[];
      container.listen(
        doubledProvider,
        (previous, next) => values.add(next),
        fireImmediately: true,
      );
      container.read(counterProvider.notifier)
        ..increment()
        ..increment();
      await tick();
      expect(predictedListenedValues, values, reason: 'values are $values');
    });

    test('D: autoDispose without listeners', () async {
      final container = ProviderContainer.test();
      providerLog.clear();
      container.read(tempProvider);
      await tick();
      expect(
        predictedAutoDispose,
        providerLog,
        reason: 'the log is $providerLog',
      );
    });

    test('E: invalidate', () {
      final container = ProviderContainer.test();
      container.read(counterProvider.notifier).increment();
      final log = logOf(() {
        container.invalidate(counterProvider);
        container.read(counterProvider);
      });
      expect(predictedInvalidate, log, reason: 'the log is $log');
    });
  });

  group('exercise 2: todos', () {
    test('Todo.copyWith replaces only the given fields', () {
      const todo = Todo(id: 1, title: 'milk');
      expect(
        todo.copyWith(done: true),
        const Todo(id: 1, title: 'milk', done: true),
      );
      expect(todo.copyWith(title: 'bread'), const Todo(id: 1, title: 'bread'));
      expect(todo.copyWith(), todo);
    });

    test('add, toggle and remove', () {
      final container = ProviderContainer.test();
      final todos = container.read(todosProvider.notifier);
      expect(container.read(todosProvider), isEmpty);
      todos
        ..add('milk')
        ..add('bread');
      expect(container.read(todosProvider), const [
        Todo(id: 1, title: 'milk'),
        Todo(id: 2, title: 'bread'),
      ]);
      todos.toggle(2);
      expect(container.read(todosProvider)[1].done, isTrue);
      todos.toggle(2);
      expect(container.read(todosProvider)[1].done, isFalse);
      todos.remove(1);
      expect(container.read(todosProvider), const [
        Todo(id: 2, title: 'bread'),
      ]);
      todos.add('eggs');
      expect(
        container.read(todosProvider).last.id,
        3,
        reason: 'ids are never reused',
      );
    });

    test('state is replaced, never mutated', () {
      final container = ProviderContainer.test();
      final todos = container.read(todosProvider.notifier)..add('milk');
      final before = container.read(todosProvider);
      todos
        ..add('bread')
        ..toggle(1);
      expect(before, const [Todo(id: 1, title: 'milk')]);
      expect(container.read(todosProvider), isNot(same(before)));
    });

    test('unknown ids keep the same list and notify nobody', () {
      final container = ProviderContainer.test();
      container.read(todosProvider.notifier).add('milk');
      final before = container.read(todosProvider);
      var notifications = 0;
      container.listen(todosProvider, (_, _) => notifications++);
      container.read(todosProvider.notifier)
        ..toggle(42)
        ..remove(42);
      expect(container.read(todosProvider), same(before));
      expect(notifications, 0);
    });

    test('remainingCountProvider follows the list', () async {
      final container = ProviderContainer.test();
      final counts = <int>[];
      container.listen(
        remainingCountProvider,
        (_, next) => counts.add(next),
        fireImmediately: true,
      );
      final todos = container.read(todosProvider.notifier);
      todos.add('milk');
      await tick();
      todos.add('bread');
      await tick();
      todos.toggle(1);
      await tick();
      expect(counts, [0, 1, 2, 1]);
    });

    test('visibleTodosProvider applies the filter', () {
      final container = ProviderContainer.test();
      container.read(todosProvider.notifier)
        ..add('milk')
        ..add('bread')
        ..toggle(1);
      List<String> visible() => [
        for (final t in container.read(visibleTodosProvider)) t.title,
      ];
      expect(container.read(todoFilterProvider), TodoFilter.all);
      expect(visible(), ['milk', 'bread']);
      container.read(todoFilterProvider.notifier).set(TodoFilter.active);
      expect(visible(), ['bread']);
      container.read(todoFilterProvider.notifier).set(TodoFilter.done);
      expect(visible(), ['milk']);
    });
  });

  group('exercise 3: async family with an overridden repository', () {
    test('the repository must be overridden', () {
      final container = ProviderContainer.test();
      expect(
        () => container.read(userRepositoryProvider),
        throwsA(
          isA<ProviderException>().having(
            (e) => e.exception,
            'exception',
            isA<UnimplementedError>().having(
              (e) => e.message,
              'message',
              contains('userRepositoryProvider'),
            ),
          ),
        ),
        reason: 'Riverpod wraps what a provider throws in a ProviderException',
      );
    });

    testWidgets('loading, then the name', (tester) async {
      final repository = FakeRepository();
      await tester.pumpWidget(
        host(
          const UserNameText(id: 1),
          overrides: [userRepositoryProvider.overrideWithValue(repository)],
        ),
      );
      expect(find.text('loading…'), findsOneWidget);
      repository.answer(1, 'Ann');
      await tester.pumpAndSettle();
      expect(find.text('Ann'), findsOneWidget);
    });

    testWidgets('shows the error', (tester) async {
      final repository = FakeRepository();
      await tester.pumpWidget(
        host(
          const UserNameText(id: 1),
          overrides: [userRepositoryProvider.overrideWithValue(repository)],
        ),
      );
      repository.fail(1, 'offline');
      await tester.pumpAndSettle();
      expect(find.text('error: offline'), findsOneWidget);
    });

    testWidgets('one fetch per id, separate ids separately', (tester) async {
      final repository = FakeRepository();
      await tester.pumpWidget(
        host(
          const Column(
            children: [
              UserNameText(id: 1),
              UserNameText(id: 1),
              UserNameText(id: 2),
            ],
          ),
          overrides: [userRepositoryProvider.overrideWithValue(repository)],
        ),
      );
      expect(repository.requests, [1, 2]);
      repository
        ..answer(1, 'Ann')
        ..answer(2, 'Bob');
      await tester.pumpAndSettle();
      expect(find.text('Ann'), findsNWidgets(2));
      expect(find.text('Bob'), findsOneWidget);
    });

    testWidgets('dropped when unused, fetched again later', (tester) async {
      final repository = FakeRepository();
      final overrides = [userRepositoryProvider.overrideWithValue(repository)];
      await tester.pumpWidget(
        host(const UserNameText(id: 1), overrides: overrides),
      );
      repository.answer(1, 'Ann');
      await tester.pumpAndSettle();
      await tester.pumpWidget(host(const SizedBox(), overrides: overrides));
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        host(const UserNameText(id: 1), overrides: overrides),
      );
      expect(repository.requests, [
        1,
        1,
      ], reason: 'the provider must be autoDispose');
      repository.answer(1, 'Ann');
      await tester.pumpAndSettle();
    });
  });

  group('exercise 4: select and listen', () {
    testWidgets('CartBadge shows the count', (tester) async {
      await tester.pumpWidget(host(const CartBadge()));
      expect(find.text('0 items'), findsOneWidget);
      final container = tester.container();
      container.read(cartProvider.notifier)
        ..add('apple')
        ..add('apple')
        ..add('pear');
      await tester.pump();
      expect(find.text('3 items'), findsOneWidget);
      expect(container.read(cartProvider).items, {'apple': 2, 'pear': 1});
    });

    testWidgets('CartBadge ignores changes that keep the count', (
      tester,
    ) async {
      var builds = 0;
      await tester.pumpWidget(host(CartBadge(onBuild: () => builds++)));
      final cart = tester.container().read(cartProvider.notifier);
      cart.applyCoupon('SALE');
      await tester.pump();
      cart.applyCoupon(null);
      await tester.pump();
      expect(builds, 1, reason: 'watch only the total count');
      cart.add('apple');
      await tester.pump();
      expect(builds, 2);
    });

    testWidgets('CartLimitWatcher fires once per crossing', (tester) async {
      var fired = 0;
      var builds = 0;
      await tester.pumpWidget(
        host(
          CartLimitWatcher(
            limit: 2,
            onLimitReached: () => fired++,
            onBuild: () => builds++,
            child: const Text('shop'),
          ),
        ),
      );
      final container = tester.container();
      final cart = container.read(cartProvider.notifier);
      cart.add('apple');
      await tester.pump();
      expect(fired, 0);
      cart.add('apple');
      await tester.pump();
      expect(fired, 1);
      cart.add('pear');
      await tester.pump();
      expect(fired, 1, reason: 'already over the limit');
      container.invalidate(cartProvider);
      await tester.pump();
      final resetCart = container.read(cartProvider.notifier);
      resetCart.add('apple');
      await tester.pump();
      resetCart.add('apple');
      await tester.pump();
      expect(fired, 2, reason: 'crossed again after the cart was reset');
      expect(builds, 1, reason: 'listen does not rebuild the widget');
      expect(find.text('shop'), findsOneWidget);
    });
  });
}
