import 'package:dart_course/lesson_11/json.dart';
import 'package:dart_course/lesson_11/modifiers.dart';
import 'package:dart_course/lesson_11/payment.dart';
import 'package:dart_course/lesson_11/plugin_api.dart';
import 'package:dart_course/lesson_11/plugins.dart';
import 'package:test/test.dart';

/// Compiles only because [Json] is sealed: the switch covers every kind without `_`.
String kindOf(Json json) => switch (json) {
  JsonNull() => 'null',
  JsonBool() => 'bool',
  JsonNumber() => 'number',
  JsonString() => 'string',
  JsonArray() => 'array',
  JsonObject() => 'object',
};

void main() {
  group('exercise 1: modifier table', () {
    const table = {
      Modifier.plain: {Use.construct, Use.extend, Use.implement},
      Modifier.abstractClass: {Use.extend, Use.implement},
      Modifier.baseClass: {Use.construct, Use.extend},
      Modifier.interfaceClass: {Use.construct, Use.implement},
      Modifier.finalClass: {Use.construct},
      Modifier.sealedClass: <Use>{},
      Modifier.abstractInterfaceClass: {Use.implement},
      Modifier.mixinClass: {
        Use.construct,
        Use.extend,
        Use.implement,
        Use.mixIn,
      },
    };

    for (final MapEntry(key: modifier, value: uses) in table.entries) {
      test('what another library may do with ${modifier.name}', () {
        expect(allowedOutside(modifier), uses, reason: modifier.name);
      });
    }

    test('which modifiers every subtype must restate', () {
      final restricted = {
        for (final m in Modifier.values)
          if (subtypesMustBeRestricted(m)) m,
      };
      expect(restricted, {Modifier.baseClass, Modifier.finalClass});
    });
  });

  group('exercise 2: payment', () {
    test('paid', () {
      expect(describe(const Paid(1250, 'R-1')), 'Paid 12.50 (receipt R-1)');
      expect(describe(const Paid(5, 'R-2')), 'Paid 0.05 (receipt R-2)');
      expect(describe(const Paid(0, 'R-3')), 'Nothing to pay');
    });

    test('declined', () {
      expect(
        describe(const Declined('card expired')),
        'Declined: card expired',
      );
    });

    test('pending under and over a minute', () {
      expect(
        describe(const Pending(Duration(seconds: 30))),
        'Pending, retry in 30 s',
      );
      expect(
        describe(const Pending(Duration(seconds: 59))),
        'Pending, retry in 59 s',
      );
      expect(
        describe(const Pending(Duration(minutes: 1))),
        'Pending, retry in 1 min',
      );
      expect(
        describe(const Pending(Duration(minutes: 5, seconds: 40))),
        'Pending, retry in 5 min',
      );
    });

    test('settled results', () {
      expect(isSettled(const Paid(1, 'R')), isTrue);
      expect(isSettled(const Declined('no')), isTrue);
      expect(isSettled(const Pending(Duration.zero)), isFalse);
    });
  });

  group('exercise 3: plugins', () {
    test('fixed clock', () {
      final t = DateTime(2026, 1, 2, 3, 4, 5);
      final clock = fixedClock(t);
      expect(clock.now(), t);
      expect(clock.now(), t, reason: 'always the same time');
    });

    test('greeter registers itself', () {
      final registry = Registry();
      final plugin = greeter(registry);
      expect(plugin.name, 'greeter');
      expect(registry.names, ['greeter']);
    });

    test('greeter answers every event', () {
      final plugin = greeter(Registry());
      expect(
        plugin.handle(Started(DateTime(2026, 1, 1, 9, 5))),
        'started at 09:05',
      );
      expect(plugin.handle(const Message('hi')), 'echo: hi');
      expect(plugin.handle(const Stopped()), 'bye');
    });

    test('uptime uses the clock it was given', () {
      final registry = Registry();
      final start = DateTime(2026, 1, 1, 12);
      final plugin = uptime(
        registry,
        fixedClock(start.add(const Duration(seconds: 90))),
      );
      expect(plugin.name, 'uptime');
      expect(plugin.handle(const Message('x')), 'down');
      expect(plugin.handle(Started(start)), 'up');
      expect(plugin.handle(const Message('x')), 'up 90 s');
      expect(plugin.handle(const Stopped()), 'up 90 s');
    });

    test('every plugin ends up in its registry, in order', () {
      final registry = Registry();
      greeter(registry);
      uptime(registry, fixedClock(DateTime(2026)));
      greeter(registry);
      expect(registry.names, ['greeter', 'uptime', 'greeter']);
    });
  });

  group('exercise 4: json', () {
    test('from converts every kind', () {
      expect(kindOf(Json.from(null)), 'null');
      expect(kindOf(Json.from(true)), 'bool');
      expect(kindOf(Json.from(1)), 'number');
      expect(kindOf(Json.from(1.5)), 'number');
      expect(kindOf(Json.from('s')), 'string');
      expect(kindOf(Json.from([1])), 'array');
      expect(kindOf(Json.from({'a': 1})), 'object');
    });

    test('from converts nested values', () {
      final json = Json.from({
        'list': [1, null, 'x'],
      });
      final list = (json as JsonObject).fields['list'];
      expect(list, isA<JsonArray>());
      expect((list as JsonArray).items.map(kindOf), [
        'number',
        'null',
        'string',
      ]);
    });

    test('from rejects what JSON cannot hold', () {
      expect(() => Json.from(DateTime(2026)), throwsArgumentError);
      expect(() => Json.from({1: 'a'}), throwsArgumentError);
      expect(
        () => Json.from([
          {'ok': Object()},
        ]),
        throwsArgumentError,
        reason: 'also deep inside',
      );
    });

    test('encode scalars', () {
      expect(const JsonNull().encode(), 'null');
      expect(const JsonBool(false).encode(), 'false');
      expect(const JsonNumber(1).encode(), '1');
      expect(const JsonNumber(1.5).encode(), '1.5');
      expect(const JsonString('hi').encode(), '"hi"');
    });

    test('encode escapes strings', () {
      expect(const JsonString('say "hi"').encode(), r'"say \"hi\""');
      expect(const JsonString(r'a\b').encode(), r'"a\\b"');
      expect(const JsonString('two\nlines').encode(), r'"two\nlines"');
    });

    test('encode collections compactly, keys in insertion order', () {
      expect(const JsonArray([]).encode(), '[]');
      expect(const JsonObject({}).encode(), '{}');
      expect(
        Json.from({
          'b': [1, 2.5, null],
          'a': {'ok': true},
          'c': 'x',
        }).encode(),
        '{"b":[1,2.5,null],"a":{"ok":true},"c":"x"}',
      );
    });
  });
}
