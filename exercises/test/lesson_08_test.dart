import 'package:dart_course/lesson_08/color.dart';
import 'package:dart_course/lesson_08/int_range.dart';
import 'package:dart_course/lesson_08/predict.dart';
import 'package:dart_course/lesson_08/report.dart';
import 'package:dart_course/lesson_08/temperature.dart';
import 'package:test/test.dart';

/// An [Error] other than the stubs' [UnimplementedError].
final _lateError = allOf(isA<Error>(), isNot(isA<UnimplementedError>()));

void main() {
  group('exercise 1: temperature', () {
    test('converts Celsius to Fahrenheit and back', () {
      expect(Temperature.celsius(100).fahrenheit, closeTo(212, 1e-9));
      expect(Temperature.celsius(100).celsius, 100);
      expect(Temperature.fahrenheit(32).celsius, closeTo(0, 1e-9));
      expect(Temperature.fahrenheit(-40).celsius, closeTo(-40, 1e-9));
    });

    test('setters change the stored value in either unit', () {
      final t = Temperature.celsius(0);
      t.fahrenheit = 212;
      expect(t.celsius, closeTo(100, 1e-9));
      t.celsius = -10;
      expect(t.fahrenheit, closeTo(14, 1e-9));
    });

    test('absolute zero itself is allowed', () {
      expect(Temperature.celsius(-273.15).celsius, -273.15);
      expect(Temperature.fahrenheit(-459.67).celsius, closeTo(-273.15, 1e-9));
    });

    test('constructors reject values below absolute zero', () {
      expect(() => Temperature.celsius(-300), throwsArgumentError);
      expect(
        () => Temperature.fahrenheit(-500),
        throwsArgumentError,
        reason: '-500 °F is below absolute zero too',
      );
    });

    test(
      'setters reject values below absolute zero and keep the old value',
      () {
        final t = Temperature.celsius(20);
        expect(() => t.celsius = -274, throwsArgumentError);
        expect(() => t.fahrenheit = -460, throwsArgumentError);
        expect(t.celsius, 20, reason: 'a rejected value must not be stored');
      },
    );

    test('toString shows one decimal and the unit', () {
      expect(Temperature.celsius(21.5).toString(), '21.5 °C');
      expect(Temperature.celsius(0).toString(), '0.0 °C');
      expect(Temperature.fahrenheit(212).toString(), '100.0 °C');
    });
  });

  group('exercise 2: predict', () {
    test('order of initialization in a subclass', () {
      expect(expectedCarLog(), actualCarLog());
    });

    test('when a late field is initialized', () {
      expect(expectedLazyLog(), actualLazyLog());
    });

    test('which objects are identical', () {
      expect(expectedIdentity(), actualIdentity());
    });
  });

  group('exercise 3: rgb', () {
    test('const constructor and constants', () {
      const orange = Rgb(255, 136, 0);
      expect(orange.red, 255);
      expect(Rgb.black.toHex(), '#000000');
      expect(Rgb.white.toString(), 'Rgb(255, 255, 255)');
    });

    test('the constructor asserts the range of every component', () {
      expect(() => Rgb(256, 0, 0), throwsA(isA<AssertionError>()));
      expect(() => Rgb(0, -1, 0), throwsA(isA<AssertionError>()));
      expect(() => Rgb(0, 0, 300), throwsA(isA<AssertionError>()));
    });

    test('hex parses #rrggbb in either case', () {
      final c = Rgb.hex('#FF8800');
      expect([c.red, c.green, c.blue], [255, 136, 0]);
      expect(Rgb.hex('#0a0B0c').toString(), 'Rgb(10, 11, 12)');
    });

    test('toHex is lower case with two digits per component', () {
      expect(const Rgb(255, 136, 0).toHex(), '#ff8800');
      expect(const Rgb(1, 2, 3).toHex(), '#010203');
    });

    test('hex returns the same instance for the same colour', () {
      final before = Rgb.cachedCount;
      final a = Rgb.hex('#123456');
      final b = Rgb.hex('#123456');
      final c = Rgb.hex('#ABCDEF');
      final d = Rgb.hex('#abcdef');
      expect(identical(a, b), isTrue, reason: 'cache by colour');
      expect(identical(c, d), isTrue, reason: 'case must not matter');
      expect(identical(a, c), isFalse);
      expect(Rgb.cachedCount - before, 2, reason: 'two different colours');
    });

    test('hex rejects anything but #rrggbb', () {
      for (final bad in [
        '123456',
        '#12345',
        '#1234567',
        '#gg0000',
        '',
        '#fff',
      ]) {
        expect(() => Rgb.hex(bad), throwsFormatException, reason: bad);
      }
    });
  });

  group('exercise 4: report', () {
    test('summary is not built by the constructor', () {
      final r = Report([1, 2, 3]);
      expect(r.summaryBuilds, 0);
      r.summary;
      expect(r.summaryBuilds, 1, reason: 'built on the first read');
    });

    test('summary is built once, on the first read', () {
      final r = Report([1, 2, 3]);
      expect(r.summary, 'count=3, total=6, max=3');
      expect(r.summary, 'count=3, total=6, max=3');
      expect(r.summaryBuilds, 1);
    });

    test('summary of no values', () {
      expect(Report([]).summary, 'count=0');
      expect(Report([-5, -2]).summary, 'count=2, total=-7, max=-2');
    });

    test('title is set once', () {
      final r = Report([]);
      r.title = 'Q1';
      expect(r.title, 'Q1');
      expect(() => r.title = 'Q2', throwsA(_lateError));
      expect(r.title, 'Q1');
    });

    test('reading the title before it is set throws', () {
      expect(() => Report([]).title, throwsA(_lateError));
    });
  });

  group('exercise 5: int range', () {
    test('const ranges and their properties', () {
      const r = IntRange(2, 5);
      expect(r.length, 3);
      expect(r.isEmpty, isFalse);
      expect(r.toString(), '[2, 5)');
      expect(const IntRange(4, 4).isEmpty, isTrue);
    });

    test('the end is excluded', () {
      const r = IntRange(2, 5);
      expect([1, 2, 4, 5].map(r.contains), [false, true, true, false]);
    });

    test('start greater than end is an assertion error', () {
      expect(() => IntRange(5, 2), throwsA(isA<AssertionError>()));
    });

    test('single holds one value', () {
      final r = IntRange.single(7);
      expect([r.start, r.end], [7, 8]);
      expect(r.length, 1);
    });

    test('empty is the canonical const instance', () {
      expect(IntRange.empty.isEmpty, isTrue);
      expect(identical(IntRange.empty, const IntRange(0, 0)), isTrue);
    });

    test('intersect', () {
      final r = const IntRange(0, 10).intersect(const IntRange(5, 20));
      expect([r.start, r.end], [5, 10]);
      final inner = const IntRange(0, 10).intersect(const IntRange(3, 4));
      expect([inner.start, inner.end], [3, 4]);
      expect(
        identical(
          const IntRange(0, 2).intersect(const IntRange(5, 6)),
          IntRange.empty,
        ),
        isTrue,
        reason: 'disjoint ranges intersect in IntRange.empty',
      );
      expect(
        identical(
          const IntRange(0, 5).intersect(const IntRange(5, 6)),
          IntRange.empty,
        ),
        isTrue,
        reason: 'touching half-open ranges share no value',
      );
    });

    test('parse', () {
      final r = IntRange.parse('[2, 5)');
      expect([r.start, r.end], [2, 5]);
      final n = IntRange.parse('[ -3 ,-1 )');
      expect([n.start, n.end], [-3, -1]);
    });

    test('parse rejects malformed text and start > end', () {
      for (final bad in ['2, 5', '[2, 5]', '[a, 5)', '[5, 2)', '']) {
        expect(() => IntRange.parse(bad), throwsFormatException, reason: bad);
      }
    });
  });
}
