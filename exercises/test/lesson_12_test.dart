import 'dart:async';

import 'package:dart_course/lesson_12/data_size.dart';
import 'package:dart_course/lesson_12/order_flow.dart';
import 'package:dart_course/lesson_12/parse.dart';
import 'package:dart_course/lesson_12/permissions.dart';
import 'package:dart_course/lesson_12/predict.dart';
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

  group('exercise 2: parse', () {
    test('tryParseStatus reads exact names', () {
      for (final s in OrderStatus.values) {
        expect(tryParseStatus(s.name), s, reason: 'name "${s.name}"');
      }
    });

    test('tryParseStatus ignores whitespace and case', () {
      expect(tryParseStatus(' Paid '), OrderStatus.paid);
      expect(tryParseStatus('SHIPPED'), OrderStatus.shipped);
    });

    test('tryParseStatus returns null for null, empty and unknown input', () {
      expect(tryParseStatus(null), isNull);
      expect(tryParseStatus(''), isNull);
      expect(tryParseStatus('   '), isNull);
      expect(tryParseStatus('refunded'), isNull);
      expect(
        tryParseStatus('1'),
        isNull,
        reason: 'an index is not a stored name',
      );
    });

    test('parseStatusList reads comma-separated names in order', () {
      expect(parseStatusList('paid, shipped,delivered'), [
        OrderStatus.paid,
        OrderStatus.shipped,
        OrderStatus.delivered,
      ]);
      expect(parseStatusList('paid,paid'), [
        OrderStatus.paid,
        OrderStatus.paid,
      ], reason: 'duplicates are kept');
    });

    test('parseStatusList gives an empty list for blank input', () {
      expect(parseStatusList(''), isEmpty);
      expect(parseStatusList('  '), isEmpty);
    });

    test('parseStatusList throws FormatException naming the unknown value', () {
      expect(
        () => parseStatusList('paid, lost'),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('lost'),
          ),
        ),
      );
      expect(
        () => parseStatusList('Paid'),
        throwsFormatException,
        reason: 'names are case-sensitive in parseStatusList',
      );
    });
  });

  group('exercise 3: data_size', () {
    test('each unit carries its bytes and symbol', () {
      expect(
        [for (final u in DataSize.values) u.bytes],
        [1, 1024, 1048576, 1073741824],
      );
      expect(
        [for (final u in DataSize.values) u.symbol],
        ['B', 'KiB', 'MiB', 'GiB'],
      );
    });

    test('toBytes multiplies and rounds', () {
      expect(DataSize.kibibyte.toBytes(1.5), 1536);
      expect(DataSize.mebibyte.toBytes(2), 2097152);
      expect(DataSize.byte.toBytes(0.6), 1);
      expect(DataSize.gibibyte.toBytes(0), 0);
    });

    test('format picks the largest unit with a value of at least 1', () {
      expect(DataSize.format(0), '0 B');
      expect(DataSize.format(512), '512 B');
      expect(DataSize.format(1023), '1023 B');
      expect(DataSize.format(1024), '1.0 KiB');
      expect(DataSize.format(1536), '1.5 KiB');
      expect(
        DataSize.format(1048575),
        '1024.0 KiB',
        reason: 'rounding does not change the unit',
      );
      expect(DataSize.format(5 * 1048576), '5.0 MiB');
      expect(DataSize.format(3 * 1073741824), '3.0 GiB');
      expect(DataSize.format(2048 * 1073741824), '2048.0 GiB');
    });

    test('format rejects negative sizes', () {
      expect(() => DataSize.format(-1), throwsArgumentError);
    });
  });

  group('exercise 4: order_flow', () {
    test('nextStatuses follows the table', () {
      expect(nextStatuses(OrderStatus.pending), {
        OrderStatus.paid,
        OrderStatus.cancelled,
      });
      expect(nextStatuses(OrderStatus.paid), {
        OrderStatus.shipped,
        OrderStatus.cancelled,
      });
      expect(nextStatuses(OrderStatus.shipped), {OrderStatus.delivered});
      expect(nextStatuses(OrderStatus.delivered), isEmpty);
      expect(nextStatuses(OrderStatus.cancelled), isEmpty);
    });

    test('isFinal holds only for delivered and cancelled', () {
      expect(
        [
          for (final s in OrderStatus.values)
            if (isFinal(s)) s,
        ],
        [OrderStatus.delivered, OrderStatus.cancelled],
      );
    });

    test('isValidHistory accepts possible lives of an order', () {
      expect(isValidHistory([OrderStatus.pending]), isTrue);
      expect(
        isValidHistory([
          OrderStatus.pending,
          OrderStatus.paid,
          OrderStatus.shipped,
          OrderStatus.delivered,
        ]),
        isTrue,
      );
      expect(
        isValidHistory([OrderStatus.pending, OrderStatus.cancelled]),
        isTrue,
      );
    });

    test('isValidHistory rejects impossible ones', () {
      expect(isValidHistory([]), isFalse, reason: 'empty history');
      expect(
        isValidHistory([OrderStatus.paid]),
        isFalse,
        reason: 'must start at pending',
      );
      expect(
        isValidHistory([OrderStatus.pending, OrderStatus.shipped]),
        isFalse,
        reason: 'shipped before paid',
      );
      expect(
        isValidHistory([
          OrderStatus.pending,
          OrderStatus.cancelled,
          OrderStatus.paid,
        ]),
        isFalse,
        reason: 'nothing follows cancelled',
      );
    });
  });

  group('exercise 5: permissions', () {
    test('each permission carries its bit', () {
      expect([for (final p in Permission.values) p.bit], [1, 2, 4, 8]);
    });

    test('encode and decode round-trip', () {
      expect(encodePermissions({}), 0);
      expect(encodePermissions({Permission.read, Permission.delete}), 5);
      expect(encodePermissions(Permission.values.toSet()), 15);
      for (var mask = 0; mask < 16; mask++) {
        expect(encodePermissions(decodePermissions(mask)), mask);
      }
      expect(decodePermissions(10), {Permission.write, Permission.manageUsers});
    });

    test('decode rejects unknown bits and negative masks', () {
      expect(() => decodePermissions(16), throwsFormatException);
      expect(() => decodePermissions(17), throwsFormatException);
      expect(() => decodePermissions(-1), throwsFormatException);
    });

    test('roles grant their permissions', () {
      expect(Role.viewer.permissions, {Permission.read});
      expect(Role.editor.permissions, {
        Permission.read,
        Permission.write,
        Permission.delete,
      });
      expect(Role.owner.permissions, Permission.values.toSet());
      expect(Role.viewer.can(Permission.write), isFalse);
      expect(Role.editor.can(Permission.delete), isTrue);
      expect(Role.editor.can(Permission.manageUsers), isFalse);
      expect(Role.owner.can(Permission.manageUsers), isTrue);
    });

    test('roles sort from the weakest to the strongest', () {
      final roles = [Role.owner, Role.viewer, Role.editor]..sort();
      expect(roles, [Role.viewer, Role.editor, Role.owner]);
      expect(Role.owner.compareTo(Role.viewer), greaterThan(0));
      expect(Role.editor.compareTo(Role.editor), 0);
    });

    test('minimalFor finds the weakest sufficient role', () {
      expect(Role.minimalFor({}), Role.viewer);
      expect(Role.minimalFor({Permission.read}), Role.viewer);
      expect(Role.minimalFor({Permission.write}), Role.editor);
      expect(
        Role.minimalFor({Permission.read, Permission.manageUsers}),
        Role.owner,
      );
    });
  });
}
