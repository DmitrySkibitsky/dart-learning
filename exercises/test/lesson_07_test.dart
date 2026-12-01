import 'package:dart_course/lesson_07/config.dart';
import 'package:dart_course/lesson_07/predictions.dart';
import 'package:dart_course/lesson_07/retry.dart';
import 'package:dart_course/lesson_07/signup.dart';
import 'package:test/test.dart';

TypeMatcher<ConfigException> _configException(String message, {int? line}) =>
    isA<ConfigException>()
        .having((e) => e.message, 'message', message)
        .having((e) => e.line, 'line', line);

class _Flaky implements Exception {
  const _Flaky(this.attempt);
  final int attempt;
}

void main() {
  group('exercise 1: predictions', () {
    test('Error or Exception', () {
      expect(stateErrorIsException, StateError('') is Exception);
      expect(formatExceptionIsError, FormatException('') is Error);
    });

    test('return in finally', () {
      expect(finallyWinsResult, finallyWins());
    });

    test('the flow through try, on and finally', () {
      final lines = <String>[];
      flow(lines.add);
      expect(flowLines, lines);
    });
  });

  group('exercise 2: config', () {
    test('parseConfig reads keys and values', () {
      expect(parseConfig('host = db\nport=5432\n'), {
        'host': 'db',
        'port': '5432',
      });
    });

    test('parseConfig skips blank lines and comments', () {
      expect(parseConfig('# settings\n\n  name = app  \n   # more\n'), {
        'name': 'app',
      });
      expect(parseConfig(''), isEmpty);
    });

    test('parseConfig splits at the first =', () {
      expect(parseConfig('dsn = a=b=c\nempty ='), {
        'dsn': 'a=b=c',
        'empty': '',
      });
    });

    test('parseConfig reports a line without =', () {
      expect(
        () => parseConfig('a = 1\n\njust text'),
        throwsA(_configException('expected key = value', line: 3)),
      );
    });

    test('parseConfig reports an invalid key', () {
      expect(
        () => parseConfig('Port = 1'),
        throwsA(_configException('invalid key "Port"', line: 1)),
      );
      expect(
        () => parseConfig('a = 1\n= 2'),
        throwsA(_configException('invalid key ""', line: 2)),
      );
      expect(
        () => parseConfig('1st = x'),
        throwsA(_configException('invalid key "1st"', line: 1)),
      );
    });

    test('parseConfig reports a duplicate key', () {
      expect(
        () => parseConfig('a = 1\n# c\na = 2'),
        throwsA(_configException('duplicate key "a"', line: 3)),
      );
    });

    test('readPort', () {
      expect(readPort({'port': '8080'}), 8080);
      expect(readPort({'port': '1'}), 1);
      expect(readPort({'port': '65535'}), 65535);
    });

    test('readPort without a port', () {
      expect(() => readPort({}), throwsA(_configException('missing port')));
    });

    test('readPort keeps the FormatException as the cause', () {
      expect(
        () => readPort({'port': 'eighty'}),
        throwsA(
          _configException('port is not a number')
              .having((e) => e.cause, 'cause', isA<FormatException>()),
        ),
      );
    });

    test('readPort keeps the stack trace of the parse', () {
      try {
        readPort({'port': 'eighty'});
        fail('readPort should throw');
      } on ConfigException catch (_, stackTrace) {
        expect(
          '$stackTrace',
          contains('int.parse'),
          reason:
              'rethrow the ConfigException with the stack trace of the parse',
        );
      }
    });

    test('readPort rejects ports out of range', () {
      expect(
        () => readPort({'port': '0'}),
        throwsA(_configException('port out of range: 0')),
      );
      expect(
        () => readPort({'port': '70000'}),
        throwsA(_configException('port out of range: 70000')),
      );
    });
  });

  group('exercise 3: retry', () {
    test('returns the first success', () {
      var calls = 0;
      expect(retry(() => ++calls * 10), 10);
      expect(calls, 1);
    });

    test('retries an Exception until it succeeds', () {
      var calls = 0;
      final retried = <int>[];
      final result = retry(
        () {
          calls++;
          if (calls < 3) throw _Flaky(calls);
          return 'ok';
        },
        attempts: 5,
        onRetry: (e, attempt) => retried.add(attempt),
      );
      expect(result, 'ok');
      expect(calls, 3);
      expect(retried, [1, 2]);
    });

    test('rethrows the last exception with its stack trace', () {
      var calls = 0;
      Object? caught;
      StackTrace? trace;
      try {
        retry(() => throw _Flaky(++calls), attempts: 3);
      } catch (e, st) {
        caught = e;
        trace = st;
      }
      expect(calls, 3);
      expect(caught, isA<_Flaky>().having((e) => e.attempt, 'attempt', 3));
      expect('$trace', contains('lesson_07_test.dart'), reason: 'use rethrow');
    });

    test('an Error is a bug: no retry', () {
      var calls = 0;
      expect(
        () => retry(() {
          calls++;
          throw StateError('bug');
        }),
        throwsStateError,
      );
      expect(calls, 1);
    });

    test('retryIf chooses what to retry', () {
      var calls = 0;
      expect(
        () => retry(() {
          calls++;
          throw const FormatException('permanent');
        }, retryIf: (e) => e is! FormatException),
        throwsFormatException,
      );
      expect(calls, 1);
    });

    test('attempts: 1 means no retry', () {
      var calls = 0;
      expect(
        () => retry(() => throw _Flaky(++calls), attempts: 1),
        throwsA(isA<_Flaky>()),
      );
      expect(calls, 1);
    });
  });

  group('exercise 4: signup', () {
    test('valid input has no problems', () {
      expect(signupProblems('ann@example.com', '30'), isEmpty);
      expect(signupProblems('  a@b ', ' 13 '), isEmpty);
    });

    test('email problems', () {
      expect(signupProblems('', '30'), ['email: required']);
      expect(signupProblems('   ', '30'), ['email: required']);
      for (final bad in ['ann', '@x', 'ann@', 'a@b@c']) {
        expect(signupProblems(bad, '30'), ['email: invalid'], reason: bad);
      }
    });

    test('age problems', () {
      expect(signupProblems('a@b', ''), ['age: required']);
      expect(signupProblems('a@b', 'ten'), ['age: not a number']);
      expect(signupProblems('a@b', '12.5'), ['age: not a number']);
      expect(signupProblems('a@b', '12'), ['age: must be at least 13']);
      expect(signupProblems('a@b', '151'), ['age: must be at most 150']);
      expect(signupProblems('a@b', '150'), isEmpty);
    });

    test('all problems at once, email first', () {
      expect(signupProblems('', 'x'), ['email: required', 'age: not a number']);
    });

    test('parseSignup returns a trimmed Signup', () {
      final signup = parseSignup(' ann@example.com ', ' 30 ');
      expect(signup.email, 'ann@example.com');
      expect(signup.age, 30);
    });

    test('parseSignup throws a SignupException with the problems', () {
      expect(
        () => parseSignup('ann', '5'),
        throwsA(
          isA<SignupException>().having((e) => e.problems, 'problems', [
            'email: invalid',
            'age: must be at least 13',
          ]),
        ),
      );
    });

    test('tryParseSignup returns null instead of throwing', () {
      expect(tryParseSignup('ann', '30'), isNull);
      expect(tryParseSignup('ann@x', '30')?.age, 30);
    });
  });
}
