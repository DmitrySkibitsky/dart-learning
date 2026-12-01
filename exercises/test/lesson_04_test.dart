import 'dart:io';

import 'package:dart_course/lesson_04/article.dart';
import 'package:dart_course/lesson_04/contacts.dart';
import 'package:dart_course/lesson_04/lazy.dart';
import 'package:dart_course/lesson_04/port.dart';
import 'package:dart_course/lesson_04/predictions.dart';
import 'package:test/test.dart';

void main() {
  group('exercise 1: predictions', () {
    test('a map lookup is nullable', () {
      expect(typeOfMapLookup.replaceAll(' ', ''), 'int?');
    });

    test('?. and ??', () {
      final s = _nothing();
      expect(nullAwareDefault, s?.length ?? -1);
    });

    test('field promotion', () {
      expect(
        publicFieldPromotes,
        isFalse,
        reason: 'see "why fields do not promote"',
      );
      expect(
        privateFinalFieldPromotes,
        isTrue,
        reason: 'Dart 3.2 changed this',
      );
    });

    test('late final local assigned twice', () {
      expect(lateFinalLocalAssignedTwiceCompiles, isFalse);
    });

    test('the message of a failed !', () {
      String? s;
      late final Object error;
      try {
        s!.length;
      } catch (e) {
        error = e;
      }
      expect(bangOnNullMessage, '$error');
    });
  });

  group('exercise 2: port', () {
    test('parsePort accepts valid ports', () {
      expect(parsePort('80'), 80);
      expect(parsePort('1'), 1);
      expect(parsePort('65535'), 65535);
      expect(parsePort(' 443 '), 443);
    });

    test('parsePort rejects missing and malformed text', () {
      expect(parsePort(null), isNull);
      expect(parsePort(''), isNull);
      expect(parsePort('   '), isNull);
      expect(parsePort('http'), isNull);
      expect(parsePort('80.0'), isNull);
    });

    test('parsePort rejects numbers out of range', () {
      expect(parsePort('0'), isNull);
      expect(parsePort('65536'), isNull);
      expect(parsePort('-80'), isNull);
    });

    test('portOrDefault', () {
      expect(portOrDefault('3000'), 3000);
      expect(portOrDefault(null), defaultPort);
      expect(portOrDefault('nope'), defaultPort);
      expect(portOrDefault('70000'), defaultPort);
    });
  });

  group('exercise 3: contacts', () {
    final Users users = {
      'ann': {'name': 'Ann', 'email': ' ann@example.com '},
      'bob': {'name': 'Bob'},
      'eve': {'name': 'Eve', 'email': null},
      'joe': {'email': '   '},
      'kim': {'email': 'kim@example.com'},
    };

    test('emailOf finds and trims an e-mail', () {
      expect(emailOf(users, 'ann'), 'ann@example.com');
      expect(emailOf(users, 'kim'), 'kim@example.com');
    });

    test('emailOf with an unknown user', () {
      expect(emailOf(users, 'zed'), isNull);
      expect(emailOf({}, 'ann'), isNull);
    });

    test('emailOf with a missing, null or blank field', () {
      expect(emailOf(users, 'bob'), isNull, reason: 'no email key');
      expect(emailOf(users, 'eve'), isNull, reason: 'email is null');
      expect(emailOf(users, 'joe'), isNull, reason: 'email is blank');
    });

    test('emailsOf keeps the order and skips what is missing', () {
      expect(emailsOf(users, ['kim', 'bob', 'ann', 'zed']), [
        'kim@example.com',
        'ann@example.com',
      ]);
      expect(emailsOf(users, []), isEmpty);
      expect(emailsOf(users, ['eve', 'joe']), isEmpty);
    });
  });

  group('exercise 4: Lazy', () {
    test('creating it does not compute', () {
      var calls = 0;
      final lazy = Lazy(() => ++calls);
      expect(calls, 0);
      expect(lazy.isComputed, isFalse);
    });

    test('the first read computes, later reads reuse the result', () {
      var calls = 0;
      final lazy = Lazy(() => ++calls * 10);
      expect(lazy.value, 10);
      expect(lazy.value, 10);
      expect(calls, 1);
      expect(lazy.isComputed, isTrue);
    });

    test('a null result is computed once too', () {
      var calls = 0;
      final lazy = Lazy<int?>(() {
        calls++;
        return null;
      });
      expect(lazy.value, isNull);
      expect(lazy.value, isNull);
      expect(calls, 1, reason: 'null is a valid value, not "not computed yet"');
      expect(lazy.isComputed, isTrue);
    });
  });

  group('exercise 5: ArticleDraft', () {
    test('an empty draft misses title and body', () {
      final draft = ArticleDraft();
      expect(draft.missing, ['title', 'body']);
      expect(draft.isComplete, isFalse);
    });

    test('blank fields count as missing', () {
      final draft = ArticleDraft()
        ..title = '  '
        ..body = 'text';
      expect(draft.missing, ['title']);
      draft
        ..title = 'Hi'
        ..body = '';
      expect(draft.missing, ['body']);
    });

    test('build trims the fields; the file uses neither ! nor late', () {
      final article =
          (ArticleDraft()
                ..title = ' Null safety '
                ..body = ' Body. '
                ..subtitle = ' Why ')
              .build();
      expect(article.title, 'Null safety');
      expect(article.body, 'Body.');
      expect(article.subtitle, 'Why');

      final source = File('lib/lesson_04/article.dart')
          .readAsLinesSync()
          .map((line) {
            final comment = line.indexOf('//');
            return comment < 0 ? line : line.substring(0, comment);
          })
          .join('\n');
      expect(
        RegExp(r'[\w)\]]!(?!=)').hasMatch(source),
        isFalse,
        reason: 'promote with a local variable instead of `!`',
      );
      expect(
        RegExp(r'\blate\b').hasMatch(source),
        isFalse,
        reason: 'the draft has nothing to initialize later',
      );
    });

    test('a missing or blank subtitle becomes null', () {
      final draft = ArticleDraft()
        ..title = 'T'
        ..body = 'B';
      expect(draft.isComplete, isTrue);
      expect(draft.build().subtitle, isNull);
      draft.subtitle = '   ';
      expect(draft.build().subtitle, isNull);
    });

    test('build of an incomplete draft throws a StateError', () {
      expect(
        () => ArticleDraft().build(),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            'missing: title, body',
          ),
        ),
      );
      expect(
        () => (ArticleDraft()..title = 'T').build(),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            'missing: body',
          ),
        ),
      );
    });
  });
}

// A null the analyzer cannot see through, so `?.` and `??` are not flagged as dead code.
String? _nothing() => null;
