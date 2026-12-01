import 'package:dart_course/lesson_02/floats.dart';
import 'package:dart_course/lesson_02/money.dart';
import 'package:dart_course/lesson_02/predictions.dart';
import 'package:dart_course/lesson_02/text.dart';
import 'package:test/test.dart';

void main() {
  group('exercise 1: predictions', () {
    test('division', () {
      expect(sevenSlashTwo, 7 / 2);
      expect(
        sevenSlashTwo,
        isA<double>(),
        reason: '`/` always returns a double',
      );
      expect(minusSevenTildeSlashTwo, -7 ~/ 2);
      expect(minusSevenModThree, -7 % 3);
    });

    test('rounding a negative half', () {
      expect(roundMinusTwoAndAHalf, (-2.5).round());
    });

    test('inferred list types', () {
      var empty = [];
      var mixed = [1, 2.5];
      expect(typeOfEmptyList, '${empty.runtimeType}');
      expect(typeOfMixedList, '${mixed.runtimeType}');
    });

    test('string length of an emoji', () {
      expect(
        emojiLength,
        '😀'.length,
        reason: 'length counts UTF-16 code units',
      );
    });

    test('floating point sum', () {
      expect(pointOnePlusPointTwo, 0.1 + 0.2 == 0.3);
    });

    test('const canonicalization', () {
      expect(constListsIdentical, identical(const [1, 2], const [1, 2]));
    });

    test('int overflow on the VM', () {
      const max = 9223372036854775807;
      expect(maxIntPlusOne, max + 1, reason: 'native ints are 64-bit and wrap');
    });
  });

  group('exercise 2: runes', () {
    test('runeCount counts code points, not code units', () {
      expect(runeCount(''), 0);
      expect(runeCount('abc'), 3);
      expect(runeCount('😀'), 1);
      expect(runeCount('a😀b😀'), 4);
    });

    test('runeCount counts a combining mark separately', () {
      expect(runeCount('é'), 2, reason: 'e + COMBINING ACUTE ACCENT');
    });

    test('reverseRunes keeps surrogate pairs intact', () {
      expect(reverseRunes(''), '');
      expect(reverseRunes('abc'), 'cba');
      expect(reverseRunes('ab😀'), '😀ba');
      expect(reverseRunes('😀x🎉'), '🎉x😀');
    });

    test('truncate leaves a string that fits unchanged', () {
      expect(truncate('hello', 5), 'hello');
      expect(truncate('hello', 10), 'hello');
      expect(truncate('', 1), '');
      expect(truncate('😀😀', 2), '😀😀', reason: 'two code points fit into 2');
    });

    test('truncate cuts and adds an ellipsis', () {
      expect(truncate('hello world', 6), 'hello…');
      expect(truncate('hello', 1), '…');
      expect(truncate('😀😀😀', 2), '😀…');
    });

    test('truncate gives exactly maxRunes code points', () {
      final cut = truncate('a😀b😀c😀d', 5);
      expect(cut.runes.length, 5);
      expect(cut, 'a😀b😀…');
    });
  });

  group('exercise 3: money', () {
    test('formatCents', () {
      expect(formatCents(1234), '12.34');
      expect(formatCents(5), '0.05');
      expect(formatCents(0), '0.00');
      expect(formatCents(100), '1.00');
      expect(formatCents(100000000), '1000000.00');
    });

    test('formatCents with negative amounts', () {
      expect(formatCents(-5), '-0.05');
      expect(formatCents(-1234), '-12.34');
      expect(formatCents(-100), '-1.00');
    });

    test('parseCents', () {
      expect(parseCents('12.34'), 1234);
      expect(parseCents('12.3'), 1230);
      expect(parseCents('12'), 1200);
      expect(parseCents('0.05'), 5);
      expect(parseCents('-0.05'), -5);
      expect(parseCents('-12.34'), -1234);
    });

    test('parseCents is exact where doubles are not', () {
      expect(parseCents('0.29'), 29);
      expect(parseCents('1.15'), 115);
      expect(parseCents('19.99'), 1999);
    });

    test('parseCents rejects malformed text', () {
      for (final bad in [
        '',
        '-',
        '.',
        '1.234',
        '1.',
        '.5',
        'abc',
        '1,5',
        '1.2.3',
        '+1',
        ' 1',
      ]) {
        expect(
          () => parseCents(bad),
          throwsFormatException,
          reason: '"$bad" is not an amount',
        );
      }
    });

    test('formatCents and parseCents round-trip', () {
      for (final cents in [0, 1, 99, 100, 101, 123456, -1, -99, -123456]) {
        expect(parseCents(formatCents(cents)), cents);
      }
    });

    test('splitCents spreads the remainder over the first shares', () {
      expect(splitCents(1000, 3), [334, 333, 333]);
      expect(splitCents(1001, 3), [334, 334, 333]);
      expect(splitCents(999, 3), [333, 333, 333]);
    });

    test('splitCents edge cases', () {
      expect(splitCents(0, 3), [0, 0, 0]);
      expect(splitCents(2, 5), [1, 1, 0, 0, 0]);
      expect(splitCents(700, 1), [700]);
    });

    test('splitCents always adds up', () {
      for (var total = 0; total < 200; total += 7) {
        for (var parts = 1; parts < 9; parts++) {
          final shares = splitCents(total, parts);
          expect(shares, hasLength(parts));
          expect(
            shares.fold<int>(0, (a, b) => a + b),
            total,
            reason: '$total / $parts',
          );
        }
      }
    });
  });

  group('exercise 4: floats', () {
    test('nearlyEqual accepts rounding errors', () {
      expect(nearlyEqual(0.1 + 0.2, 0.3), isTrue);
      expect(
        nearlyEqual(1e20, 1e20 + 1e5),
        isTrue,
        reason: 'relative tolerance',
      );
      expect(
        nearlyEqual(0.0, 1e-13),
        isTrue,
        reason: 'absolute tolerance near zero',
      );
    });

    test('nearlyEqual rejects real differences', () {
      expect(nearlyEqual(1.0, 1.001), isFalse);
      expect(nearlyEqual(0.0, 1e-6), isFalse);
      expect(nearlyEqual(1.0, 1.1, relative: 0.01), isFalse);
      expect(nearlyEqual(1.0, 1.1, relative: 0.1), isTrue);
    });

    test('nearlyEqual with infinities and NaN', () {
      expect(nearlyEqual(double.infinity, double.infinity), isTrue);
      expect(nearlyEqual(double.infinity, double.negativeInfinity), isFalse);
      expect(nearlyEqual(double.infinity, 1e308), isFalse);
      expect(nearlyEqual(double.nan, double.nan), isFalse);
      expect(nearlyEqual(double.nan, 0.0), isFalse);
    });

    test('isSafeOnWeb', () {
      expect(isSafeOnWeb(0), isTrue);
      expect(isSafeOnWeb(maxSafeWebInt), isTrue);
      expect(isSafeOnWeb(-maxSafeWebInt), isTrue);
      expect(isSafeOnWeb(maxSafeWebInt + 1), isFalse);
      expect(isSafeOnWeb(-maxSafeWebInt - 1), isFalse);
      expect(isSafeOnWeb(9223372036854775807), isFalse);
    });

    test('isSafeOnWeb with the smallest int', () {
      expect(
        isSafeOnWeb(-9223372036854775807 - 1),
        isFalse,
        reason:
            'the smallest int has no positive counterpart: what is its abs()?',
      );
    });
  });
}
