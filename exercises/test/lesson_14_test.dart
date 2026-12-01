import 'dart:async';

import 'package:dart_course/lesson_14/expr.dart';
import 'package:dart_course/lesson_14/json_user.dart';
import 'package:dart_course/lesson_14/predict.dart';
import 'package:dart_course/lesson_14/records.dart';
import 'package:dart_course/lesson_14/robot.dart';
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

Matcher throwsFormatExceptionWith(String text) => throwsA(
  isA<FormatException>().having((e) => e.message, 'message', contains(text)),
);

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

  group('exercise 2: records', () {
    test('stats returns min, max and mean as named fields', () {
      final s = stats([3, 1, 4, 1, 5]);
      expect(s.min, 1);
      expect(s.max, 5);
      expect(s.mean, closeTo(2.8, 1e-9));
      expect(stats([7]), (min: 7, max: 7, mean: 7.0));
      expect(stats([-2, 2]), (min: -2, max: 2, mean: 0.0));
    });

    test('stats rejects an empty list', () {
      expect(() => stats([]), throwsArgumentError);
    });

    test('splitOnce splits at the first separator', () {
      expect(splitOnce('a=b=c', '='), ('a', 'b=c'));
      expect(splitOnce('key: value', ': '), ('key', 'value'));
      expect(splitOnce('=x', '='), ('', 'x'));
      expect(splitOnce('x=', '='), ('x', ''));
    });

    test('splitOnce returns null without a separator', () {
      expect(splitOnce('abc', '='), isNull);
      expect(splitOnce('', '='), isNull);
    });

    test('countPairs counts neighbour pairs by value', () {
      expect(countPairs(['a', 'b', 'a', 'b']), {('a', 'b'): 2, ('b', 'a'): 1});
      expect(countPairs([1, 1, 1]), {(1, 1): 2});
      expect(countPairs<int>([]), isEmpty);
      expect(countPairs([1]), isEmpty);
    });
  });

  group('exercise 3: json_user', () {
    test('reads a valid user', () {
      final user = parseUser({
        'name': 'Ann',
        'age': 31,
        'tags': ['admin', 'dev'],
      });
      // Records compare a List field by identity, so check fields one by one.
      expect(user?.name, 'Ann');
      expect(user?.age, 31);
      expect(user?.tags, ['admin', 'dev']);
    });

    test('missing tags give an empty list, extra keys are ignored', () {
      final user = parseUser({'name': 'Bo', 'age': 0, 'id': 7});
      expect(user?.tags, isEmpty);
      expect(user?.age, 0);
      expect(parseUser({'name': 'Old', 'age': 150})?.age, 150);
    });

    test('returns null for input that is not a valid user', () {
      final invalid = <Object?>[
        null,
        'Ann',
        ['Ann', 31],
        {'name': 'Ann'},
        {'age': 31},
        {'name': '', 'age': 31},
        {'name': 42, 'age': 31},
        {'name': 'Ann', 'age': '31'},
        {'name': 'Ann', 'age': 31.0},
        {'name': 'Ann', 'age': -1},
        {'name': 'Ann', 'age': 151},
        {'name': 'Ann', 'age': 31, 'tags': 'admin'},
        {
          'name': 'Ann',
          'age': 31,
          'tags': ['admin', 1],
        },
        {'name': 'Ann', 'age': 31, 'tags': null},
      ];
      for (final json in invalid) {
        expect(parseUser(json), isNull, reason: 'input: $json');
      }
    });

    test('the tags list is a List<String>', () {
      final tags = parseUser(<String, Object?>{
        'name': 'Ann',
        'age': 1,
        'tags': <Object?>['x'],
      })?.tags;
      expect(tags, isA<List<String>>());
    });
  });

  group('exercise 4: expr', () {
    const one = Num(1), two = Num(2), three = Num(3);

    test('evaluate computes every kind of node', () {
      expect(evaluate(const Num(5)), 5);
      expect(evaluate(const Add(two, three)), 5);
      expect(evaluate(const Mul(two, three)), 6);
      expect(evaluate(const Neg(three)), -3);
      expect(evaluate(const Mul(Add(one, two), Neg(three))), -9);
    });

    test('show writes the fewest parentheses', () {
      expect(show(const Add(one, Mul(two, three))), '1 + 2 * 3');
      expect(show(const Mul(Add(one, two), three)), '(1 + 2) * 3');
      expect(show(const Mul(three, Add(one, two))), '3 * (1 + 2)');
      expect(show(const Add(Add(one, two), three)), '1 + 2 + 3');
      expect(show(const Neg(Mul(two, three))), '-(2 * 3)');
      expect(show(const Neg(Add(two, three))), '-(2 + 3)');
      expect(show(const Neg(Num(5))), '-5');
      expect(show(const Neg(Neg(Num(5)))), '--5');
      expect(show(const Mul(Neg(one), two)), '-1 * 2');
    });

    test('simplify folds constants', () {
      expect(simplify(const Add(two, three)), const Num(5));
      expect(simplify(const Mul(Add(one, two), three)), const Num(9));
      expect(simplify(const Neg(three)), const Num(-3));
    });

    test('simplify removes neutral and zero elements', () {
      const x = Neg(Add(Num(1), Num(1)));
      const y = Add(Mul(Num(2), Neg(Neg(Num(3)))), Num(0));
      expect(simplify(const Add(Num(0), y)), const Num(6));
      expect(
        simplify(const Mul(Num(1), Add(Neg(Neg(Num(4))), Num(0)))),
        const Num(4),
      );
      expect(simplify(const Mul(x, Num(0))), const Num(0));
    });

    test('simplify collapses any tree to its value', () {
      // There are no variables, so a fully simplified tree is always a Num.
      const tree = Add(
        Mul(Num(2), Num(3)),
        Neg(Add(Num(1), Mul(Num(0), Num(9)))),
      );
      expect(simplify(tree), Num(evaluate(tree)));
      expect(simplify(const Num(7)), const Num(7));
    });
  });

  group('exercise 5: robot', () {
    test('moves and says with the current position', () {
      final state = runScript([
        'say hello',
        'move 2 -1',
        'say   I   moved  ',
        'move 1 1',
      ]);
      expect(state.x, 3);
      expect(state.y, 0);
      expect(state.log, ['(0, 0): hello', '(2, -1): I moved']);
    });

    test('say alone logs an empty text', () {
      expect(runScript(['say']).log, ['(0, 0): ']);
    });

    test('undo reverts moves in reverse order and stops at the start', () {
      final state = runScript([
        'move 1 0',
        'move 0 5',
        'undo',
        'say here',
        'undo',
        'undo',
        'say start',
      ]);
      expect((state.x, state.y), (0, 0));
      expect(state.log, ['(1, 0): here', '(0, 0): start']);
    });

    test('quit stops before later lines, even malformed ones', () {
      final state = runScript(['move 1 1', 'quit', 'move 5 5', 'fly away']);
      expect((state.x, state.y), (1, 1));
    });

    test('blank lines are skipped', () {
      expect(runScript(['', '   ', 'move 1 2']).x, 1);
      final empty = runScript([]);
      expect((empty.x, empty.y), (0, 0));
      expect(empty.log, isEmpty);
    });

    test('bad lines throw FormatException with the line number', () {
      expect(
        () => runScript(['move 1 1', 'jump']),
        throwsFormatExceptionWith('2'),
      );
      expect(() => runScript(['move 1']), throwsFormatExceptionWith('1'));
      expect(
        () => runScript(['', 'move 1 2 3']),
        throwsFormatExceptionWith('2'),
      );
      expect(() => runScript(['move a b']), throwsFormatExceptionWith('1'));
      expect(() => runScript(['undo now']), throwsFormatExceptionWith('1'));
    });
  });
}
