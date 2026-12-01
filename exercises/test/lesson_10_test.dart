import 'package:dart_course/lesson_10/extensions.dart';
import 'package:dart_course/lesson_10/observable.dart';
import 'package:dart_course/lesson_10/predict.dart';
import 'package:dart_course/lesson_10/storage.dart';
import 'package:dart_course/lesson_10/units.dart';
import 'package:test/test.dart';

void main() {
  group('exercise 1: observable', () {
    test('listeners hear every increment, in order', () {
      final counter = Counter();
      final heard = <String>[];
      counter.addListener(() => heard.add('a${counter.value}'));
      counter.addListener(() => heard.add('b${counter.value}'));
      counter.increment();
      counter.increment();
      expect(heard, ['a1', 'b1', 'a2', 'b2']);
      expect(counter.value, 2);
    });

    test('removeListener removes one registration', () {
      final counter = Counter();
      var calls = 0;
      void listener() => calls++;
      counter.addListener(listener);
      counter.addListener(listener);
      counter.increment();
      expect(calls, 2, reason: 'added twice, called twice');
      counter.removeListener(listener);
      counter.increment();
      expect(calls, 3);
      counter.removeListener(() {});
    });

    test('a listener may remove itself while notified', () {
      final counter = Counter();
      final heard = <String>[];
      late void Function() once;
      once = () {
        heard.add('once');
        counter.removeListener(once);
      };
      counter.addListener(once);
      counter.addListener(() => heard.add('always'));
      counter.increment();
      counter.increment();
      expect(heard, ['once', 'always', 'always']);
    });

    test('the same mixin works in an unrelated class', () {
      final doc = Document();
      var calls = 0;
      doc.addListener(() => calls++);
      doc.title = 'Draft';
      doc.title = 'Draft';
      doc.title = 'Final';
      expect(doc.title, 'Final');
      expect(calls, 2, reason: 'setting the same title does not notify');
      expect(doc, isA<Observable>());
    });
  });

  group('exercise 2: predict', () {
    test('linearization and extension dispatch', () {
      final want = expected();
      final got = actual();
      expect(want, hasLength(got.length), reason: 'one answer per entry');
      for (var i = 0; i < got.length; i++) {
        expect(want[i], got[i], reason: 'entry $i');
      }
    });
  });

  group('exercise 3: extensions', () {
    test('capitalize', () {
      expect('hello world'.capitalize(), 'Hello world');
      expect('x'.capitalize(), 'X');
      expect(''.capitalize(), '');
      expect('Already'.capitalize(), 'Already');
    });

    test('toSnakeCase', () {
      expect('userId'.toSnakeCase(), 'user_id');
      expect('createdAtUtc'.toSnakeCase(), 'created_at_utc');
      expect('HTTPServer'.toSnakeCase(), 'h_t_t_p_server');
      expect('already_snake'.toSnakeCase(), 'already_snake');
      expect(''.toSnakeCase(), '');
    });

    test('isNullOrBlank works on null itself', () {
      String? missing;
      expect(missing.isNullOrBlank, isTrue);
      expect(''.isNullOrBlank, isTrue);
      expect(' \t\n'.isNullOrBlank, isTrue);
      expect(' a '.isNullOrBlank, isFalse);
    });

    test('sum and average on any Iterable<int>', () {
      expect([1, 2, 3].sum, 6);
      expect({10, 20}.sum, 30);
      expect(['a', 'bb'].map((s) => s.length).sum, 3);
      expect(<int>[].sum, 0);
      expect([1, 2].average, 1.5);
      expect(<int>[].average, isNull);
    });

    test('chunked keeps the element type', () {
      expect([1, 2, 3, 4, 5].chunked(2), [
        [1, 2],
        [3, 4],
        [5],
      ]);
      final List<List<String>> words = ['a', 'b', 'c'].chunked(3);
      expect(words, [
        ['a', 'b', 'c'],
      ]);
      expect(<int>[].chunked(4), isEmpty);
      expect([1, 2].chunked(5), [
        [1, 2],
      ]);
    });

    test('chunked rejects a size below 1', () {
      expect(() => [1].chunked(0), throwsArgumentError);
    });
  });

  group('exercise 4: extension types', () {
    test('Email normalizes', () {
      final email = Email('  Ann@Example.COM ');
      expect(email.value, 'ann@example.com');
      expect(email.local, 'ann');
      expect(email.domain, 'example.com');
    });

    test('Email rejects malformed addresses', () {
      for (final bad in ['', 'ann', '@example.com', 'ann@', 'a@b@c', '  ']) {
        expect(() => Email(bad), throwsFormatException, reason: bad);
      }
    });

    test('at run time an Email is just its String', () {
      final Object? erased = Email('a@b.c');
      expect(erased, isA<String>());
      expect(erased, 'a@b.c');
    });

    test('Meters arithmetic', () {
      const a = Meters(1200);
      const b = Meters(300);
      expect((a + b).value, 1500);
      expect((a * 2).value, 2400);
      expect((a + b).kilometers, 1.5);
      expect(const Meters(1500).format(), '1500.0 m');
      expect(const Meters(0.25).format(), '0.3 m');
    });
  });

  group('exercise 5: storage mixins', () {
    test('caching answers repeated reads without the backend', () {
      final s = CachedLoggedStorage();
      s.write('k', 'v');
      expect(s.read('k'), 'v');
      expect(s.read('k'), 'v');
      expect(s.read('missing'), isNull);
      expect(s.read('missing'), isNull);
      expect(
        s.backendReads,
        1,
        reason: 'write fills the cache; a missing key is cached after one miss',
      );
    });

    test('write keeps the cache right', () {
      final s = CachedLoggedStorage();
      s.write('k', 'old');
      expect(s.read('k'), 'old');
      s.write('k', 'new');
      expect(s.read('k'), 'new');
    });

    test('invalidate forces the next read to the backend', () {
      final s = CachedLoggedStorage();
      s.write('k', 'v');
      s.read('k');
      final before = s.backendReads;
      s.invalidate('k');
      expect(s.read('k'), 'v');
      expect(s.backendReads, before + 1);
    });

    test('Logging outside Caching logs every read', () {
      final s = LoggedCachedStorage();
      s.write('k', 'v');
      s.read('k');
      s.read('k');
      expect(s.log, ['write k', 'read k', 'read k']);
    });

    test('Logging inside Caching logs only cache misses', () {
      final s = CachedLoggedStorage();
      s.write('k', 'v');
      s.read('k');
      s.read('k');
      s.read('x');
      expect(s.log, ['write k', 'read x']);
    });
  });
}
