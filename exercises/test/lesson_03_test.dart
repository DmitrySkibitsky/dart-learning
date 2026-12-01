import 'package:dart_course/lesson_03/display_name.dart';
import 'package:dart_course/lesson_03/duration.dart';
import 'package:dart_course/lesson_03/grid.dart';
import 'package:dart_course/lesson_03/predictions.dart';
import 'package:dart_course/lesson_03/query_builder.dart';
import 'package:dart_course/lesson_03/status.dart';
import 'package:test/test.dart';

void main() {
  group('exercise 1: predictions', () {
    test('unary minus and member access', () {
      expect(minusFloor, -3.7.floor());
    });

    test('?? and +', () {
      int? a;
      expect(nullAwarePrecedence, a ?? 1 + 2);
    });

    test('postfix and prefix increments', () {
      var i = 5;
      expect(incrementSum, i++ + ++i);
    });

    test('a cascade evaluates to its receiver', () {
      expect(
        cascadeLength,
        (StringBuffer()
              ..write('ab')
              ..write('c'))
            .length,
      );
    });

    test('modulo of a negative double', () {
      expect(negativeDoubleModulo, -7.5 % 2);
    });

    test('switch without break', () {
      final lines = <String>[];
      printSwitch(1, lines.add);
      expect(switchLines, lines);
    });

    test('labeled continue and break', () {
      final lines = <String>[];
      printLoops(lines.add);
      expect(loopLines, lines);
    });
  });

  group('exercise 2: statusClass', () {
    test('each class', () {
      expect(statusClass(100), 'informational');
      expect(statusClass(200), 'success');
      expect(statusClass(204), 'success');
      expect(statusClass(301), 'redirection');
      expect(statusClass(404), 'client error');
      expect(statusClass(500), 'server error');
      expect(statusClass(599), 'server error');
    });

    test('boundaries', () {
      expect(statusClass(199), 'informational');
      expect(statusClass(299), 'success');
      expect(statusClass(300), 'redirection');
    });

    test('out of range is unknown', () {
      expect(statusClass(0), 'unknown');
      expect(statusClass(99), 'unknown');
      expect(statusClass(600), 'unknown');
      expect(statusClass(-200), 'unknown');
      expect(
        statusClass(-150),
        'unknown',
        reason: '-150 ~/ 100 is -1, not -2: check how ~/ rounds',
      );
    });
  });

  group('exercise 3: displayName', () {
    test('the nickname wins', () {
      expect(displayName('ann', 'Anna', 'Smith'), 'ann');
      expect(displayName('  ann  ', null, null), 'ann');
    });

    test('full name when there is no nickname', () {
      expect(displayName(null, 'Anna', 'Smith'), 'Anna Smith');
      expect(displayName('   ', ' Anna ', ' Smith '), 'Anna Smith');
    });

    test('one part of the name', () {
      expect(displayName(null, 'Anna', null), 'Anna');
      expect(displayName(null, null, 'Smith'), 'Smith');
      expect(
        displayName(null, '', 'Smith'),
        'Smith',
        reason: 'no leading space',
      );
      expect(
        displayName(null, 'Anna', '  '),
        'Anna',
        reason: 'no trailing space',
      );
    });

    test('nothing usable', () {
      expect(displayName(null, null, null), 'Anonymous');
      expect(displayName('', ' ', '  '), 'Anonymous');
    });
  });

  group('exercise 4: grid', () {
    final grid = <List<int>>[
      [1, 2, 3],
      [4, -5, 6],
      [],
      [7, 2, -9, 10],
    ];

    test('findInGrid finds the first occurrence', () {
      expect(findInGrid(grid, 1), 'row 0, column 0');
      expect(findInGrid(grid, -5), 'row 1, column 1');
      expect(findInGrid(grid, 2), 'row 0, column 1', reason: '2 occurs twice');
      expect(findInGrid(grid, 10), 'row 3, column 3');
    });

    test('findInGrid reports a missing target', () {
      expect(findInGrid(grid, 42), 'not found');
      expect(findInGrid([], 1), 'not found');
      expect(findInGrid([[], []], 1), 'not found');
    });

    test('rowsWithoutNegatives', () {
      expect(rowsWithoutNegatives(grid), [0, 2]);
      expect(rowsWithoutNegatives([]), isEmpty);
      expect(
        rowsWithoutNegatives([
          [-1],
          [0],
          [-2, -3],
        ]),
        [1],
      );
      expect(
        rowsWithoutNegatives([
          [0, 0],
          [],
        ]),
        [0, 1],
      );
    });
  });

  group('exercise 5: formatDuration', () {
    test('seconds only', () {
      expect(formatDuration(0), '0s');
      expect(formatDuration(5), '5s');
      expect(formatDuration(59), '59s');
    });

    test('minutes and seconds', () {
      expect(formatDuration(60), '1m 00s');
      expect(formatDuration(125), '2m 05s');
      expect(formatDuration(3599), '59m 59s');
    });

    test('hours, minutes and seconds', () {
      expect(formatDuration(3600), '1h 00m 00s');
      expect(formatDuration(3723), '1h 02m 03s');
      expect(formatDuration(90061), '25h 01m 01s');
    });

    test('negative durations', () {
      expect(formatDuration(-45), '-45s');
      expect(formatDuration(-125), '-2m 05s');
      expect(formatDuration(-3723), '-1h 02m 03s');
    });
  });

  group('exercise 6: QueryBuilder', () {
    test('defaults to all columns', () {
      expect(QueryBuilder('users').build(), 'SELECT * FROM users');
    });

    test('the full example', () {
      final sql =
          (QueryBuilder('users')
                ..select(['id', 'name'])
                ..where('age > 18')
                ..where('active')
                ..orderByDesc('created_at')
                ..limit(10))
              .build();
      expect(
        sql,
        'SELECT id, name FROM users WHERE age > 18 AND active '
        'ORDER BY created_at DESC LIMIT 10',
      );
    });

    test('sort keys keep their order', () {
      final sql =
          (QueryBuilder('t')
                ..orderBy('a')
                ..orderByDesc('b')
                ..orderBy('c'))
              .build();
      expect(sql, 'SELECT * FROM t ORDER BY a, b DESC, c');
    });

    test('a later select replaces the columns, the last limit wins', () {
      final sql =
          (QueryBuilder('t')
                ..select(['a'])
                ..select(['b', 'c'])
                ..limit(5)
                ..limit(2))
              .build();
      expect(sql, 'SELECT b, c FROM t LIMIT 2');
    });

    test('changing the list passed to select later has no effect', () {
      final columns = ['a'];
      final builder = QueryBuilder('t')..select(columns);
      columns.add('b');
      expect(builder.build(), 'SELECT a FROM t');
    });

    test('build can be called again after more configuration', () {
      final builder = QueryBuilder('t')..where('x');
      expect(builder.build(), 'SELECT * FROM t WHERE x');
      builder.where('y');
      expect(builder.build(), 'SELECT * FROM t WHERE x AND y');
    });

    test('a non-positive limit is a caller bug', () {
      expect(() => QueryBuilder('t').limit(0), throwsA(isA<AssertionError>()));
      expect(() => QueryBuilder('t').limit(-1), throwsA(isA<AssertionError>()));
    });
  });
}
