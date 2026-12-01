import 'dart:async';

import 'package:dart_course/lesson_13/collections.dart';
import 'package:dart_course/lesson_13/locator.dart';
import 'package:dart_course/lesson_13/predict.dart';
import 'package:dart_course/lesson_13/range.dart';
import 'package:dart_course/lesson_13/repository.dart';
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

abstract interface class Logger {
  void log(String message);
}

class ConsoleLogger implements Logger {
  @override
  void log(String message) {}
}

class Clock {
  Clock(this.now);
  final DateTime now;
}

class User extends Entity<User> {
  User(this.name, {this.id});
  final String name;
  @override
  final String? id;

  @override
  User withId(String id) => User(name, id: id);
}

class Note extends Entity<Note> {
  Note(this.text, {this.id});
  final String text;
  @override
  final String? id;

  @override
  Note withId(String id) => Note(text, id: id);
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

  group('exercise 2: collections', () {
    test('mapNotNull keeps non-null results in order', () {
      final parsed = mapNotNull(['1', 'x', '3'], int.tryParse);
      expect(parsed, [1, 3]);
      expect(parsed, isA<List<int>>());
      expect(
        () => (parsed as List<int?>).add(null),
        throwsA(isA<TypeError>()),
        reason: 'the result must be a List<int>, which rejects null at runtime',
      );
    });

    test('mapNotNull handles empty input and all-null results', () {
      expect(mapNotNull(<String>[], int.tryParse), isEmpty);
      expect(mapNotNull(['a', 'b'], int.tryParse), isEmpty);
    });

    test('groupBy keeps key order and item order', () {
      final groups = groupBy([
        'apple',
        'bob',
        'avocado',
        'cat',
        'banana',
      ], (s) => s[0]);
      expect(groups.keys, ['a', 'b', 'c']);
      expect(groups['a'], ['apple', 'avocado']);
      expect(groups['b'], ['bob', 'banana']);
      expect(groups['c'], ['cat']);
    });

    test('groupBy returns a map with the real type arguments', () {
      final byLength = groupBy(['a', 'bb', 'cc'], (s) => s.length);
      expect(byLength, isA<Map<int, List<String>>>());
      expect(
        byLength[2],
        isA<List<String>>(),
        reason: 'each group is a List<T>, not a List<dynamic>',
      );
      expect(groupBy(<String>[], (s) => s.length), isEmpty);
    });

    test('firstWhereOrNull finds the first match or returns null', () {
      expect(firstWhereOrNull([1, 4, 6], (n) => n.isEven), 4);
      expect(firstWhereOrNull([1, 3], (n) => n.isEven), isNull);
      expect(firstWhereOrNull(<int>[], (n) => true), isNull);
      expect(
        firstWhereOrNull<int?>([null, 2], (n) => n == null),
        isNull,
        reason: 'a null element can match too',
      );
    });
  });

  group('exercise 3: range', () {
    test('works with int, double, String and DateTime', () {
      expect(Range(1, 5).contains(3), isTrue);
      expect(Range(0.5, 1.5).contains(1.5), isTrue);
      expect(Range('b', 'd').contains('c'), isTrue);
      expect(Range('b', 'd').contains('e'), isFalse);
      final day = Range(DateTime(2026, 1, 1), DateTime(2026, 1, 31));
      expect(day.contains(DateTime(2026, 1, 15)), isTrue);
      expect(day.contains(DateTime(2026, 2, 1)), isFalse);
    });

    test('contains includes both ends', () {
      final r = Range(1, 5);
      expect([0, 1, 5, 6].map(r.contains), [false, true, true, false]);
      expect(Range(3, 3).contains(3), isTrue);
    });

    test('rejects a start after the end', () {
      expect(() => Range(5, 1), throwsArgumentError);
      expect(() => Range('z', 'a'), throwsArgumentError);
    });

    test('overlaps counts touching ends', () {
      expect(Range(1, 5).overlaps(Range(5, 9)), isTrue);
      expect(Range(1, 5).overlaps(Range(6, 9)), isFalse);
      expect(Range(6, 9).overlaps(Range(1, 5)), isFalse);
      expect(Range(1, 10).overlaps(Range(3, 4)), isTrue);
    });

    test('intersect returns the common part or null', () {
      expect(Range(1, 5).intersect(Range(3, 9)), Range(3, 5));
      expect(Range(3, 9).intersect(Range(1, 5)), Range(3, 5));
      expect(Range(1, 10).intersect(Range(3, 4)), Range(3, 4));
      expect(Range(1, 5).intersect(Range(5, 9)), Range(5, 5));
      expect(Range(1, 5).intersect(Range(6, 9)), isNull);
    });
  });

  group('exercise 4: locator', () {
    test('get returns what register stored under the same type', () {
      final locator = ServiceLocator();
      final logger = ConsoleLogger();
      locator.register<Logger>(logger);
      expect(locator.get<Logger>(), same(logger));
      expect(locator.has<Logger>(), isTrue);
    });

    test('the key is the type argument, not the runtime type', () {
      final locator = ServiceLocator()..register<Logger>(ConsoleLogger());
      expect(locator.has<ConsoleLogger>(), isFalse);
      expect(locator.maybeGet<ConsoleLogger>(), isNull);
      expect(() => locator.get<ConsoleLogger>(), throwsStateError);
    });

    test('an inferred type argument is the static type of the argument', () {
      final locator = ServiceLocator()..register(Clock(DateTime(2026)));
      expect(locator.get<Clock>().now, DateTime(2026));
    });

    test('get names the missing type', () {
      expect(
        () => ServiceLocator().get<Clock>(),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('Clock'),
          ),
        ),
      );
    });

    test('register twice throws, replace overwrites', () {
      final locator = ServiceLocator()..register(Clock(DateTime(2026)));
      expect(() => locator.register(Clock(DateTime(2027))), throwsStateError);
      locator.replace(Clock(DateTime(2027)));
      expect(locator.get<Clock>().now, DateTime(2027));
      locator.replace<Logger>(ConsoleLogger());
      expect(locator.has<Logger>(), isTrue, reason: 'replace also adds');
    });
  });

  group('exercise 5: repository', () {
    test('save assigns ids from 1 and returns the concrete type', () {
      final users = Repository<User>();
      final ann = users.save(User('Ann'));
      final bob = users.save(User('Bob'));
      expect(ann.id, '1');
      expect(bob.id, '2');
      expect(ann.name, 'Ann', reason: 'save returns a User, with its fields');
    });

    test('each repository counts on its own', () {
      final users = Repository<User>();
      final notes = Repository<Note>();
      users.save(User('Ann'));
      expect(notes.save(Note('hi')).id, '1');
    });

    test('find and all see saved entities in order', () {
      final users = Repository<User>();
      users.save(User('Ann'));
      users.save(User('Bob'));
      expect(users.find('2')?.name, 'Bob');
      expect(users.find('3'), isNull);
      expect(users.all().map((u) => u.name), ['Ann', 'Bob']);
      expect(users.all(), isA<List<User>>());
    });

    test('save with an id replaces in place', () {
      final users = Repository<User>();
      users.save(User('Ann'));
      users.save(User('Bob'));
      users.save(User('Anna', id: '1'));
      expect(users.all().map((u) => u.name), ['Anna', 'Bob']);
    });

    test('save with an unknown id adds, and new ids skip it', () {
      final users = Repository<User>();
      users.save(User('Zed', id: '1'));
      final ann = users.save(User('Ann'));
      expect(ann.id, '2');
      expect(users.all().map((u) => u.name), ['Zed', 'Ann']);
    });

    test('remove reports whether something was removed', () {
      final users = Repository<User>();
      users.save(User('Ann'));
      expect(users.remove('1'), isTrue);
      expect(users.remove('1'), isFalse);
      expect(users.all(), isEmpty);
    });
  });
}
