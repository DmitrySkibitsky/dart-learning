import 'package:dart_course/lesson_01/checks.dart';
import 'package:dart_course/lesson_01/cli.dart';
import 'package:dart_course/lesson_01/greeting.dart';
import 'package:dart_course/lesson_01/predictions.dart';
import 'package:test/test.dart';

void main() {
  group('exercise 1: greeting', () {
    test('no names greets the world', () {
      expect(greeting([]), 'Hello, world!');
    });

    test('one name', () {
      expect(greeting(['Ann']), 'Hello, Ann!');
    });

    test('two names are joined with "and"', () {
      expect(greeting(['Ann', 'Bob']), 'Hello, Ann and Bob!');
    });

    test('three or more names use commas, then "and"', () {
      expect(greeting(['Ann', 'Bob', 'Eve']), 'Hello, Ann, Bob and Eve!');
      expect(greeting(['A', 'B', 'C', 'D']), 'Hello, A, B, C and D!');
    });

    test('names are trimmed and blank ones skipped', () {
      expect(greeting([' Ann ', '', '   ', 'Bob']), 'Hello, Ann and Bob!');
      expect(
        greeting(['  ', '']),
        'Hello, world!',
        reason: 'only blank names count as no names',
      );
    });
  });

  group('exercise 2: predictions', () {
    test('asserts under dart run', () {
      expect(
        assertsInDartRun,
        isFalse,
        reason: '`dart run` needs --enable-asserts to evaluate asserts',
      );
    });

    test('asserts under dart test', () {
      var live = false;
      assert(live = true);
      expect(
        assertsInDartTest,
        live,
        reason: 'this very test runs under `dart test`: see what it does',
      );
    });

    test('exit code of int main', () {
      expect(
        exitCodeOfIntMain,
        0,
        reason: 'the value main returns is not the exit code',
      );
    });

    test('arguments of main', () {
      expect(argsOfMain, ['-v', 'a b', 'c']);
    });

    test('a big int on the web', () {
      expect(
        printedOnWeb,
        '9007199254740992',
        reason: 'on the web int is a JavaScript double',
      );
    });

    test('analyze exit code with only infos', () {
      expect(analyzeExitCodeWithOnlyInfos, 0);
    });
  });

  group('exercise 3: runCli', () {
    late StringBuffer out;
    late StringBuffer err;

    setUp(() {
      out = StringBuffer();
      err = StringBuffer();
    });

    int run(List<String> args) => runCli(args, out, err);

    test('greets the names and returns 0', () {
      expect(run(['Ann', 'Bob']), 0);
      expect(out.toString(), 'Hello, Ann and Bob!\n');
      expect(err.toString(), isEmpty, reason: 'success writes nothing to err');
    });

    test('--shout upper-cases the greeting, wherever it stands', () {
      expect(run(['Ann', '--shout']), 0);
      expect(out.toString(), 'HELLO, ANN!\n');
    });

    test('--help prints the usage to out and returns 0', () {
      expect(run(['Ann', '--help']), 0);
      expect(out.toString(), '$usage\n');
      expect(err.toString(), isEmpty);
    });

    test('no names is a usage error', () {
      expect(run([]), exitUsage);
      expect(err.toString(), '$usage\n');
      expect(out.toString(), isEmpty);
    });

    test('options alone are still no names', () {
      expect(run(['--shout']), exitUsage);
      expect(err.toString(), '$usage\n');
    });

    test('an unknown option is reported before the usage', () {
      expect(run(['-x', 'Ann']), exitUsage);
      expect(err.toString(), 'unknown option: -x\n$usage\n');
      expect(out.toString(), isEmpty);
    });

    test('-- ends the options', () {
      expect(run(['--shout', '--', '-x', '--help']), 0);
      expect(out.toString(), 'HELLO, -X AND --HELP!\n');
    });
  });

  group('exercise 4: asserts', () {
    test('assertsEnabled sees that dart test runs with asserts', () {
      expect(assertsEnabled(), isTrue);
    });

    test('percentOf rounds down', () {
      expect(percentOf(1, 3), 33);
      expect(percentOf(2, 3), 66);
      expect(percentOf(0, 5), 0);
      expect(percentOf(5, 5), 100);
    });

    test('percentOf rejects a non-positive whole with an assert', () {
      expect(
        () => percentOf(0, 0),
        throwsA(
          isA<AssertionError>().having(
            (e) => '${e.message}',
            'message',
            contains('whole'),
          ),
        ),
      );
      expect(() => percentOf(1, -4), throwsA(isA<AssertionError>()));
    });

    test('percentOf rejects a part outside 0..whole with an assert', () {
      expect(
        () => percentOf(6, 5),
        throwsA(
          isA<AssertionError>().having(
            (e) => '${e.message}',
            'message',
            contains('whole'),
          ),
        ),
      );
      expect(() => percentOf(-1, 5), throwsA(isA<AssertionError>()));
    });
  });
}
