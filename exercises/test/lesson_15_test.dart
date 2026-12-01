import 'dart:async';

import 'package:dart_course/lesson_15/money.dart';
import 'package:dart_course/lesson_15/predict.dart';
import 'package:dart_course/lesson_15/settings.dart';
import 'package:dart_course/lesson_15/store.dart';
import 'package:dart_course/lesson_15/todos.dart';
import 'package:test/test.dart';

List<String> capturePrints(void Function() body) {
  final lines = <String>[];
  runZoned(
    body,
    zoneSpecification: ZoneSpecification(
      print: (_, _, _, line) => lines.add(line),
    ),
  );
  return lines;
}

void main() {
  group('exercise 1: predict', () {
    test('expectedOutput() matches what demo() prints, line by line', () {
      final actual = capturePrints(demo);
      final predicted = expectedOutput();
      expect(
        predicted,
        hasLength(actual.length),
        reason: 'demo() prints ${actual.length} lines',
      );
      for (var i = 0; i < actual.length; i++) {
        expect(
          predicted[i],
          actual[i],
          reason: 'line ${i + 1} of the output is different',
        );
      }
    });
  });

  group('exercise 2: money', () {
    test('equal amounts are equal and hash alike', () {
      expect(Money(1234, 'EUR'), Money(1234, 'EUR'));
      expect(Money(1234, 'EUR').hashCode, Money(1234, 'EUR').hashCode);
      expect(Money(1234, 'EUR'), isNot(Money(1234, 'USD')));
      expect(Money(1234, 'EUR'), isNot(Money(1235, 'EUR')));
      expect(
        Money(1, 'EUR') == (1, 'EUR') as Object,
        isFalse,
        reason: 'a record with the same values is not Money',
      );
    });

    test('works in sets and as map keys, const instances are shared', () {
      expect(identical(const Money(1, 'EUR'), const Money(1, 'EUR')), isTrue);
      final set = {Money(100, 'EUR'), Money(100, 'EUR'), Money(100, 'USD')};
      expect(set, hasLength(2));
      final prices = {Money(500, 'EUR'): 'coffee'};
      expect(prices[Money(500, 'EUR')], 'coffee');
    });

    test('adds amounts of one currency', () {
      expect(Money(150, 'EUR') + Money(275, 'EUR'), Money(425, 'EUR'));
      expect(() => Money(1, 'EUR') + Money(1, 'USD'), throwsArgumentError);
    });

    test('multiplies and rounds to cents', () {
      expect(Money(1000, 'EUR') * 1.5, Money(1500, 'EUR'));
      expect(Money(999, 'EUR') * 0.5, Money(500, 'EUR'));
      expect(Money(100, 'EUR') * 0, Money(0, 'EUR'));
    });

    test('toString shows units, two decimals and the currency', () {
      expect(Money(1234, 'EUR').toString(), '12.34 EUR');
      expect(Money(5, 'EUR').toString(), '0.05 EUR');
      expect(Money(100, 'USD').toString(), '1.00 USD');
      expect(Money(-5, 'USD').toString(), '-0.05 USD');
      expect(Money(-1234, 'EUR').toString(), '-12.34 EUR');
    });
  });

  group('exercise 3: settings', () {
    test('defaults', () {
      final s = Settings();
      expect(s.theme, 'light');
      expect(s.fontSize, 14);
      expect(s.proxy, isNull);
      expect(s.tags, isEmpty);
    });

    test('copyWith replaces only what is passed', () {
      final s = Settings(proxy: 'http://p', tags: ['a']);
      final dark = s.copyWith(theme: 'dark');
      expect(dark.theme, 'dark');
      expect(dark.proxy, 'http://p');
      expect(dark.tags, ['a']);
      expect(s.theme, 'light', reason: 'the original does not change');
      expect(s.copyWith(fontSize: 16).fontSize, 16);
      expect(s.copyWith(tags: ['b']).tags, ['b']);
    });

    test('copyWith tells "not passed" from "set to null"', () {
      final s = Settings(proxy: 'http://p');
      expect(s.copyWith().proxy, 'http://p');
      expect(s.copyWith(proxy: () => null).proxy, isNull);
      expect(s.copyWith(proxy: () => 'http://q').proxy, 'http://q');
    });

    test('equality is by value, tags element by element', () {
      expect(Settings(tags: ['a', 'b']), Settings(tags: ['a', 'b']));
      expect(
        Settings(tags: ['a', 'b']).hashCode,
        Settings(tags: ['a', 'b']).hashCode,
      );
      expect(Settings(tags: ['a', 'b']), isNot(Settings(tags: ['b', 'a'])));
      expect(Settings(proxy: 'x'), isNot(Settings()));
      expect(Settings(fontSize: 12), isNot(Settings()));
      final s = Settings(theme: 'dark', proxy: 'p', tags: ['t']);
      expect(s.copyWith(), s);
      expect({s, s.copyWith()}, hasLength(1));
    });

    test('tags cannot change the settings after construction', () {
      final source = ['a'];
      final s = Settings(tags: source);
      source.add('b');
      expect(s.tags, ['a'], reason: 'the constructor copies the list');
      expect(() => s.tags.add('c'), throwsUnsupportedError);
      final copy = s.copyWith(tags: source);
      source.add('c');
      expect(copy.tags, ['a', 'b'], reason: 'copyWith copies too');
    });
  });

  group('exercise 4: store', () {
    test('update replaces the state and notifies with both values', () {
      final store = Store(1);
      final calls = <(int, int)>[];
      store.listen((previous, next) => calls.add((previous, next)));
      expect(store.update((n) => n + 1), isTrue);
      expect(store.state, 2);
      expect(calls, [(1, 2)]);
    });

    test('an equal new state does not notify', () {
      final store = Store('a');
      var calls = 0;
      store.listen((_, _) => calls++);
      expect(store.update((s) => s), isFalse);
      expect(store.update((s) => 'a'), isFalse);
      expect(calls, 0);
    });

    test('equality decides, not identity', () {
      final store = Store((x: 1, y: 2));
      var calls = 0;
      store.listen((_, _) => calls++);
      store.update((p) => (x: p.x, y: p.y));
      expect(calls, 0, reason: 'an equal record is not a change');
      final lists = Store(<int>[1]);
      var listCalls = 0;
      lists.listen((_, _) => listCalls++);
      lists.update((l) => [...l]);
      expect(
        listCalls,
        1,
        reason: 'a new List is never == to the old one, even with equal items',
      );
    });

    test('listeners run in order and can be removed', () {
      final store = Store(0);
      final log = <String>[];
      final removeA = store.listen((_, n) => log.add('a$n'));
      store.listen((_, n) => log.add('b$n'));
      store.update((n) => 1);
      removeA();
      removeA();
      store.update((n) => 2);
      expect(log, ['a1', 'b1', 'b2']);
    });

    test('the same function added twice is removed once per subscription', () {
      final store = Store(0);
      var calls = 0;
      void listener(int previous, int next) => calls++;
      final first = store.listen(listener);
      store.listen(listener);
      first();
      store.update((n) => 1);
      expect(calls, 1);
    });

    test('a listener may unsubscribe while being notified', () {
      final store = Store(0);
      final log = <String>[];
      late final void Function() removeSelf;
      removeSelf = store.listen((_, n) {
        log.add('once$n');
        removeSelf();
      });
      store.listen((_, n) => log.add('always$n'));
      store.update((n) => 1);
      store.update((n) => 2);
      expect(log, ['once1', 'always1', 'always2']);
    });
  });

  group('exercise 5: todos', () {
    test('Todo is a value with copyWith', () {
      const t = Todo(id: 1, title: 'milk');
      expect(
        t.copyWith(done: true),
        const Todo(id: 1, title: 'milk', done: true),
      );
      expect(t.copyWith(title: 'bread').title, 'bread');
      expect(t.copyWith(), t);
      expect(t.copyWith().hashCode, t.hashCode);
      expect(t, isNot(t.copyWith(done: true)));
    });

    test('TodoState is unmodifiable and compared by value', () {
      final source = [const Todo(id: 1, title: 'a')];
      final state = TodoState(source);
      source.add(const Todo(id: 2, title: 'b'));
      expect(state.todos, hasLength(1));
      expect(
        () => state.todos.add(const Todo(id: 3, title: 'c')),
        throwsUnsupportedError,
      );
      expect(TodoState([const Todo(id: 1, title: 'a')]), state);
      expect(
        TodoState([const Todo(id: 1, title: 'a')]).hashCode,
        state.hashCode,
      );
      expect(TodoState([]), isNot(state));
    });

    test('addTodo appends with the next id and keeps the old items', () {
      final empty = TodoState([]);
      final one = addTodo(empty, 'milk');
      expect(one.todos, [const Todo(id: 1, title: 'milk')]);
      final two = addTodo(one, 'bread');
      expect(two.todos.last, const Todo(id: 2, title: 'bread'));
      expect(identical(two.todos.first, one.todos.first), isTrue);
      expect(empty.todos, isEmpty, reason: 'the old state does not change');
      final gap = TodoState([const Todo(id: 7, title: 'x')]);
      expect(addTodo(gap, 'y').todos.last.id, 8);
    });

    test('toggleTodo replaces only the toggled item', () {
      final state = addTodo(addTodo(TodoState([]), 'a'), 'b');
      final toggled = toggleTodo(state, 2);
      expect(toggled.todos[1].done, isTrue);
      expect(state.todos[1].done, isFalse);
      expect(identical(toggled.todos[0], state.todos[0]), isTrue);
      expect(toggleTodo(toggled, 2), state);
    });

    test('a no-op returns the same state object', () {
      final state = addTodo(TodoState([]), 'a');
      expect(identical(toggleTodo(state, 99), state), isTrue);
      expect(identical(clearDone(state), state), isTrue);
    });

    test('clearDone removes done items', () {
      var state = TodoState([]);
      for (final title in ['a', 'b', 'c']) {
        state = addTodo(state, title);
      }
      state = toggleTodo(toggleTodo(state, 1), 3);
      final cleared = clearDone(state);
      expect(cleared.todos.map((t) => t.title), ['b']);
      expect(identical(cleared.todos.single, state.todos[1]), isTrue);
    });

    test('a Store of TodoState notifies only on real changes', () {
      final store = Store(TodoState([]));
      var calls = 0;
      store.listen((_, _) => calls++);
      store.update((s) => addTodo(s, 'milk'));
      store.update((s) => toggleTodo(s, 42));
      store.update((s) => clearDone(s));
      store.update((s) => toggleTodo(s, 1));
      store.update((s) => toggleTodo(s, 1));
      expect(calls, 3);
    });
  });
}
