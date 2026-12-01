import 'dart:math' as math;

import 'package:dart_course/lesson_09/audited_inventory.dart';
import 'package:dart_course/lesson_09/inventory.dart';
import 'package:dart_course/lesson_09/loggers.dart';
import 'package:dart_course/lesson_09/money.dart';
import 'package:dart_course/lesson_09/predict.dart';
import 'package:dart_course/lesson_09/shapes.dart';
import 'package:test/test.dart';

/// An inventory whose addAll no longer goes through add, as a new version of a base class
/// might do.
class _BatchInventory extends Inventory {
  final List<String> batches = [];

  @override
  void addAll(Iterable<String> items) {
    batches.add(items.join(','));
    for (final item in items) {
      super.add(item);
    }
  }
}

/// Code written against the base type only.
void _restock(Inventory inventory) => inventory.addAll(['tea', 'tea']);

void main() {
  group('exercise 1: shapes', () {
    test('circle', () {
      final c = Circle(1);
      expect(c.name, 'circle');
      expect(c.area, closeTo(math.pi, 1e-9));
      expect(c.perimeter, closeTo(2 * math.pi, 1e-9));
    });

    test('rectangle', () {
      final r = Rectangle(2, 3);
      expect(r.name, 'rectangle');
      expect(r.area, 6);
      expect(r.perimeter, 10);
    });

    test('a square is a rectangle with its own name', () {
      final s = Square(2);
      expect(s, isA<Rectangle>());
      expect(s.name, 'square');
      expect(s.area, 4);
      expect(s.perimeter, 8);
    });

    test('describe is written once, in Shape', () {
      expect(Square(2).describe(), 'square: area 4.00, perimeter 8.00');
      expect(Circle(1).describe(), 'circle: area 3.14, perimeter 6.28');
      expect(
        Rectangle(1.5, 2).describe(),
        'rectangle: area 3.00, perimeter 7.00',
      );
    });

    test('totalArea works on any mix of shapes', () {
      final shapes = <Shape>[Square(2), Rectangle(1, 3), Circle(1)];
      expect(Shape.totalArea(shapes), closeTo(7 + math.pi, 1e-9));
      expect(Shape.totalArea([]), 0);
    });
  });

  group('exercise 2: predict', () {
    test('dispatch, equality and covariance', () {
      final want = expected();
      final got = actual();
      expect(want, hasLength(got.length), reason: 'one answer per entry');
      for (var i = 0; i < got.length; i++) {
        expect(want[i], got[i], reason: 'entry $i');
      }
    });
  });

  group('exercise 3: money', () {
    test('equal amounts in the same currency are equal', () {
      expect(Money(150, 'EUR') == Money(150, 'EUR'), isTrue);
      expect(Money(150, 'EUR') == Money(150, 'USD'), isFalse);
      expect(Money(150, 'EUR') == Money(151, 'EUR'), isFalse);
    });

    test('a Money is never equal to something else', () {
      expect(Money(150, 'EUR') == (150 as Object), isFalse);
      expect(Money(150, 'EUR') == ('1.50 EUR' as Object), isFalse);
    });

    test('equal objects have equal hash codes', () {
      expect(Money(150, 'EUR').hashCode, Money(150, 'EUR').hashCode);
    });

    test('works in sets and as map keys', () {
      final set = {Money(1, 'EUR'), Money(1, 'EUR'), Money(1, 'USD')};
      expect(set, hasLength(2));
      final prices = {Money(100, 'EUR'): 'cheap'};
      expect(prices[Money(100, 'EUR')], 'cheap');
      expect([Money(5, 'EUR')].contains(Money(5, 'EUR')), isTrue);
    });

    test('is Comparable: sort needs no comparator', () {
      final list = [Money(300, 'EUR'), Money(-5, 'EUR'), Money(100, 'EUR')];
      list.sort();
      expect(list.map((m) => m.cents), [-5, 100, 300]);
      expect(Money(1, 'EUR').compareTo(Money(1, 'EUR')), 0);
    });

    test('adds amounts in the same currency', () {
      expect(Money(150, 'EUR') + Money(275, 'EUR'), Money(425, 'EUR'));
    });

    test('refuses to mix currencies', () {
      expect(() => Money(1, 'EUR') + Money(1, 'USD'), throwsArgumentError);
      expect(
        () => Money(1, 'EUR').compareTo(Money(1, 'USD')),
        throwsArgumentError,
      );
    });

    test('toString', () {
      expect(Money(150, 'EUR').toString(), '1.50 EUR');
      expect(Money(7, 'EUR').toString(), '0.07 EUR');
      expect(Money(-5, 'USD').toString(), '-0.05 USD');
      expect(Money(-1234, 'USD').toString(), '-12.34 USD');
    });
  });

  group('exercise 4: loggers', () {
    test('memory logger keeps messages', () {
      final m = MemoryLogger();
      m.log('a');
      m.log('b');
      expect(m.lines, ['a', 'b']);
    });

    test('loggers are usable where a Logger is expected', () {
      final Logger logger = MemoryLogger();
      logger.log('x');
      expect((logger as MemoryLogger).lines, ['x']);
    });

    test('prefixed logger wraps any logger, itself included', () {
      final m = MemoryLogger();
      final db = PrefixedLogger(m, 'db');
      db.log('connected');
      PrefixedLogger(db, 'pool').log('ready');
      expect(m.lines, ['[db] connected', '[db] [pool] ready']);
    });

    test('tee logger sends to every target in order', () {
      final a = MemoryLogger();
      final b = MemoryLogger();
      TeeLogger([a, PrefixedLogger(b, 'b')]).log('hi');
      expect(a.lines, ['hi']);
      expect(b.lines, ['[b] hi']);
      TeeLogger([]).log('nobody listens');
    });
  });

  group('exercise 5: audited inventory', () {
    test('records each added item once, whichever method added it', () {
      final inv = AuditedInventory(Inventory());
      inv.add('apple');
      inv.addAll(['pear', 'plum']);
      expect(inv.history, ['+apple', '+pear', '+plum']);
      expect(inv.length, 3);
    });

    test('records removals, and nothing for a failed remove', () {
      final inv = AuditedInventory(Inventory())..addAll(['a', 'b', 'a']);
      expect(inv.remove('a'), isTrue);
      expect(inv.remove('zzz'), isFalse);
      expect(inv.history, ['+a', '+b', '+a', '-a']);
      expect(inv.count('a'), 1);
    });

    test('removeWhere records every removed item and returns the count', () {
      final inv = AuditedInventory(Inventory())..addAll(['x1', 'y', 'x2']);
      expect(inv.removeWhere((i) => i.startsWith('x')), 2);
      expect(inv.history, ['+x1', '+y', '+x2', '-x1', '-x2']);
      expect(inv.items, ['y']);
    });

    test('changes reach the wrapped inventory', () {
      final inner = Inventory();
      final inv = AuditedInventory(inner)..addAll(['a', 'b']);
      inv.remove('a');
      expect(inner.items, ['b']);
    });

    test('works for any Inventory, even one whose addAll skips add', () {
      final inner = _BatchInventory();
      final inv = AuditedInventory(inner)..addAll(['a', 'b']);
      expect(inv.history, ['+a', '+b']);
      expect(inner.items, ['a', 'b']);
    });

    test('is an Inventory', () {
      final inv = AuditedInventory(Inventory());
      _restock(inv);
      expect(inv.history, ['+tea', '+tea']);
      expect(inv.count('tea'), 2);
    });
  });
}
