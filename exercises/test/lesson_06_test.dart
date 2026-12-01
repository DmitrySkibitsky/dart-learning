import 'package:dart_course/lesson_06/inventory.dart';
import 'package:dart_course/lesson_06/orders.dart';
import 'package:dart_course/lesson_06/predictions.dart';
import 'package:dart_course/lesson_06/query.dart';
import 'package:dart_course/lesson_06/words.dart';
import 'package:test/test.dart';

void main() {
  group('exercise 1: predictions', () {
    test('a lazy map runs its function on every iteration', () {
      expect(lazyCallsResult, lazyCalls());
    });

    test('list equality', () {
      expect(listsAreEqual, isFalse, reason: 'List == is identity');
    });

    test('a set of lists', () {
      final set = {
        [1, 2],
        [1, 2],
      };
      expect(setOfListsLength, set.length);
    });

    test('List.filled shares one object', () {
      final grid = List.filled(2, <int>[]);
      grid[0].add(1);
      expect(filledGrid, '$grid');
    });

    test('empty braces', () {
      Object x = {};
      expect(emptyBracesIsMap, x is Map);
    });

    test('the element type of List.unmodifiable', () {
      expect(unmodifiableType, '${List.unmodifiable([1, 2]).runtimeType}');
    });
  });

  group('exercise 2: words', () {
    test('wordFrequencies counts case-insensitively', () {
      expect(wordFrequencies('the cat and The dog and THE end'), {
        'the': 3,
        'cat': 1,
        'and': 2,
        'dog': 1,
        'end': 1,
      });
    });

    test('wordFrequencies keeps the order of first appearance', () {
      expect(wordFrequencies('b a b c a').keys.toList(), ['b', 'a', 'c']);
    });

    test('wordFrequencies splits on anything but letters and digits', () {
      expect(wordFrequencies("it's 2 o'clock, 2!"), {
        'it': 1,
        's': 1,
        '2': 2,
        'o': 1,
        'clock': 1,
      });
      expect(wordFrequencies(''), isEmpty);
      expect(wordFrequencies(' ,.!? '), isEmpty);
    });

    test('topWords sorts by count, then alphabetically', () {
      final frequencies = {'b': 2, 'a': 2, 'c': 5, 'd': 1};
      expect(topWords(frequencies, 3), ['c', 'a', 'b']);
      expect(topWords(frequencies, 10), ['c', 'a', 'b', 'd']);
      expect(topWords(frequencies, 0), isEmpty);
    });

    test('topWords does not change its argument', () {
      final frequencies = {'b': 1, 'a': 2};
      topWords(frequencies, 2);
      expect(frequencies.keys.toList(), ['b', 'a']);
    });
  });

  group('exercise 3: orders', () {
    const orders = [
      Order('bob', 500),
      Order('ann', 200),
      Order('bob', 100),
      Order('cat', 700),
      Order('ann', 400),
    ];

    test('totalsByCustomer', () {
      final totals = totalsByCustomer(orders);
      expect(totals, {'bob': 600, 'ann': 600, 'cat': 700});
      expect(totals.keys.toList(), [
        'bob',
        'ann',
        'cat',
      ], reason: 'first-order order');
      expect(totalsByCustomer([]), isEmpty);
    });

    test('customersByTotal breaks ties alphabetically', () {
      expect(customersByTotal(orders), ['cat', 'ann', 'bob']);
      expect(customersByTotal([]), isEmpty);
    });

    test('largestOrder', () {
      expect(largestOrder(orders), same(orders[3]));
      expect(largestOrder([]), isNull);
    });

    test('largestOrder picks the earliest of equal orders', () {
      const tied = [Order('a', 1), Order('b', 9), Order('c', 9)];
      expect(largestOrder(tied), same(tied[1]));
    });

    test('works with any Iterable, consumed once', () {
      var iterations = 0;
      Iterable<Order> once() sync* {
        iterations++;
        yield* orders;
      }

      expect(largestOrder(once())?.customer, 'cat');
      expect(iterations, 1);
    });
  });

  group('exercise 4: buildQuery', () {
    test('nothing to say gives an empty string', () {
      expect(buildQuery(), '');
      expect(buildQuery(search: '   ', page: 1), '');
    });

    test('each parameter alone', () {
      expect(buildQuery(search: ' dart '), '?q=dart');
      expect(buildQuery(page: 3), '?page=3');
      expect(buildQuery(tags: ['a', 'b']), '?tag=a&tag=b');
      expect(buildQuery(archived: true), '?archived=1');
    });

    test('all parameters in order', () {
      expect(
        buildQuery(search: 'dart', page: 2, tags: ['a', 'b'], archived: true),
        '?q=dart&page=2&tag=a&tag=b&archived=1',
      );
    });

    test('values are encoded', () {
      expect(
        buildQuery(search: 'null safety & more'),
        '?q=null+safety+%26+more',
      );
      expect(buildQuery(tags: ['c++']), '?tag=c%2B%2B');
    });
  });

  group('exercise 5: Inventory', () {
    test('add and countOf', () {
      final inventory = Inventory()
        ..add('apple', 3)
        ..add('pear', 1)
        ..add('apple', 2);
      expect(inventory.countOf('apple'), 5);
      expect(inventory.countOf('pear'), 1);
      expect(inventory.countOf('plum'), 0);
    });

    test('take reduces and removes at zero', () {
      final inventory = Inventory()
        ..add('apple', 3)
        ..add('pear', 1);
      inventory.take('apple', 2);
      expect(inventory.countOf('apple'), 1);
      inventory.take('pear', 1);
      expect(inventory.stock.containsKey('pear'), isFalse);
    });

    test('taking too much throws and changes nothing', () {
      final inventory = Inventory()..add('apple', 2);
      expect(
        () => inventory.take('apple', 3),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            'not enough apple: have 2, need 3',
          ),
        ),
      );
      expect(inventory.countOf('apple'), 2);
      expect(
        () => inventory.take('plum', 1),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            'not enough plum: have 0, need 1',
          ),
        ),
      );
    });

    test('a non-positive count is a caller bug', () {
      expect(() => Inventory().add('apple', 0), throwsA(isA<AssertionError>()));
    });

    test('stock is a read-only live view', () {
      final inventory = Inventory()..add('apple', 1);
      final stock = inventory.stock;
      expect(stock, {'apple': 1});
      inventory.add('pear', 2);
      expect(stock, {
        'apple': 1,
        'pear': 2,
      }, reason: 'the view shows later changes');
      expect(() => stock['plum'] = 1, throwsUnsupportedError);
      expect(() => stock.remove('apple'), throwsUnsupportedError);
      expect(inventory.countOf('plum'), 0);
    });

    test('itemsByName is a sorted copy', () {
      final inventory = Inventory()
        ..add('pear', 1)
        ..add('apple', 1)
        ..add('fig', 1);
      final names = inventory.itemsByName;
      expect(names, ['apple', 'fig', 'pear']);
      names.add('plum');
      expect(inventory.itemsByName, ['apple', 'fig', 'pear']);
      expect(inventory.countOf('plum'), 0);
    });
  });
}
