import 'package:dart_course/lesson_05/compose.dart';
import 'package:dart_course/lesson_05/counter.dart';
import 'package:dart_course/lesson_05/predictions.dart';
import 'package:dart_course/lesson_05/sequences.dart';
import 'package:dart_course/lesson_05/validators.dart';
import 'package:test/test.dart';

List<String> _linesOf(void Function(void Function(String)) code) {
  final lines = <String>[];
  code(lines.add);
  return lines;
}

void main() {
  group('exercise 1: predictions', () {
    test('closures in a for loop', () {
      expect(forLoopLines, _linesOf(forLoopClosures));
    });

    test('closures in a while loop', () {
      expect(whileLoopLines, _linesOf(whileLoopClosures));
    });

    test('independent counters', () {
      expect(counterLines, _linesOf(counters));
    });

    test('a generator runs lazily and again for every iteration', () {
      expect(generatorLines, _linesOf(generator));
    });
  });

  group('exercise 2: compose', () {
    int addOne(int x) => x + 1;
    int twice(int x) => x * 2;

    test('applies the functions in list order', () {
      expect(compose([addOne, twice])(5), 12, reason: 'twice(addOne(5))');
      expect(compose([twice, addOne])(5), 11, reason: 'addOne(twice(5))');
    });

    test('one function and the empty list', () {
      expect(compose([twice])(7), 14);
      expect(compose([])(7), 7, reason: 'the identity function');
    });

    test('accepts lambdas and tear-offs alike', () {
      expect(compose([(x) => x - 3, twice, (x) => x.abs()])(1), 4);
    });

    test('changing the list later does not change the composition', () {
      final functions = [addOne];
      final composed = compose(functions);
      functions.add(twice);
      expect(composed(1), 2);
    });

    test('repeat', () {
      expect(repeat(twice, 3)(1), 8);
      expect(repeat(addOne, 10)(0), 10);
      expect(repeat(twice, 0)(5), 5);
    });
  });

  group('exercise 3: counter and memoize', () {
    test('the default counter starts at 0 and steps by 1', () {
      final next = makeCounter();
      expect([next(), next(), next()], [0, 1, 2]);
    });

    test('start and step', () {
      final next = makeCounter(start: 10, step: 5);
      expect([next(), next(), next()], [10, 15, 20]);
      final down = makeCounter(step: -2);
      expect([down(), down()], [0, -2]);
    });

    test('counters are independent', () {
      final a = makeCounter();
      final b = makeCounter();
      a();
      a();
      expect(b(), 0);
      expect(a(), 2);
    });

    test('memoize returns what the function returns', () {
      final square = memoize((x) => x * x);
      expect(square(3), 9);
      expect(square(-4), 16);
    });

    test('memoize calls the function once per argument', () {
      final calls = <int>[];
      final slow = memoize((x) {
        calls.add(x);
        return x + 100;
      });
      expect(
        [slow(1), slow(2), slow(1), slow(1), slow(2)],
        [101, 102, 101, 101, 102],
      );
      expect(calls, [1, 2]);
    });

    test('memoized functions have separate caches', () {
      final a = memoize((x) => x + 1);
      final b = memoize((x) => x + 2);
      expect(a(1), 2);
      expect(b(1), 3);
    });
  });

  group('exercise 4: sequences', () {
    test('range counts up', () {
      expect(range(0, 5).toList(), [0, 1, 2, 3, 4]);
      expect(range(2, 10, 3).toList(), [2, 5, 8]);
      expect(range(3, 3).toList(), isEmpty);
      expect(range(5, 0).toList(), isEmpty);
    });

    test('range counts down with a negative step', () {
      expect(range(5, 0, -2).toList(), [5, 3, 1]);
      expect(range(0, -3, -1).toList(), [0, -1, -2]);
      expect(range(0, 5, -1).toList(), isEmpty);
    });

    test('range is lazy', () {
      expect(range(0, 1 << 62).take(3).toList(), [0, 1, 2]);
      expect(range(0, 1 << 62).elementAt(1000), 1000);
    });

    test('range rejects a zero step when iterated', () {
      expect(() => range(0, 5, 0).toList(), throwsA(isA<AssertionError>()));
    });

    test('fibonacci', () {
      expect(fibonacci().take(10).toList(), [0, 1, 1, 2, 3, 5, 8, 13, 21, 34]);
      expect(fibonacci().elementAt(50), 12586269025);
    });

    test('collatz', () {
      expect(collatz(6).toList(), [6, 3, 10, 5, 16, 8, 4, 2, 1]);
      expect(collatz(1).toList(), [1]);
      expect(collatz(27).length, 112);
      expect(collatz(27).reduce((a, b) => a > b ? a : b), 9232);
    });
  });

  group('exercise 5: validators', () {
    test('required', () {
      final check = required();
      expect(check('x'), isNull);
      expect(check(''), 'required');
      expect(check('   '), 'required');
      expect(required(message: 'enter a name')(''), 'enter a name');
    });

    test('minLength counts runes of the trimmed value', () {
      final check = minLength(3);
      expect(check('abc'), isNull);
      expect(check('ab'), 'at least 3 characters');
      expect(check('  ab  '), 'at least 3 characters');
      expect(check('😀😀😀'), isNull, reason: 'three runes, six code units');
      expect(check('a😀'), 'at least 3 characters');
    });

    test('matchesPattern needs the whole value', () {
      final digits = matchesPattern(RegExp(r'\d+'), 'digits only');
      expect(digits('123'), isNull);
      expect(
        digits('12a'),
        'digits only',
        reason: 'a prefix match is not enough',
      );
      expect(digits('a12'), 'digits only');
      expect(digits(''), 'digits only');
    });

    test('all returns the first message', () {
      final check = all([
        required(),
        minLength(3),
        matchesPattern(RegExp(r'[a-z]+'), 'lowercase letters only'),
      ]);
      expect(check(''), 'required');
      expect(check('ab'), 'at least 3 characters');
      expect(check('abC'), 'lowercase letters only');
      expect(check('abc'), isNull);
      expect(all([])('anything'), isNull);
    });

    test('all stops at the first failure', () {
      final called = <String>[];
      Validator spy(String name, String? result) => (value) {
        called.add(name);
        return result;
      };
      final check = all([spy('a', null), spy('b', 'fail'), spy('c', null)]);
      expect(check('x'), 'fail');
      expect(called, ['a', 'b']);
    });

    test('optional skips empty values', () {
      final email = optional(
        matchesPattern(RegExp(r'\S+@\S+'), 'not an e-mail'),
      );
      expect(email(''), isNull);
      expect(email('  '), isNull);
      expect(email('ann@example.com'), isNull);
      expect(email('ann'), 'not an e-mail');
    });
  });
}
