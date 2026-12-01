import 'package:dart_course/lesson_20/predict_lifecycle.dart';
import 'package:dart_course/lesson_20/rate_limiter.dart';
import 'package:dart_course/lesson_20/version_constraint.dart';
import 'package:test/test.dart';

/// A clock the test moves by hand.
class FakeClock implements Clock {
  DateTime _now = DateTime.utc(2026, 1, 1);

  @override
  DateTime now() => _now;

  void advance(Duration by) => _now = _now.add(by);
}

void main() {
  group('exercise 1: predict the test lifecycle', () {
    final log = <String>[];

    group('scenario', () {
      setUpAll(() => log.add('setUpAll'));
      tearDownAll(() => log.add('tearDownAll'));
      setUp(() => log.add('setUp outer'));
      tearDown(() => log.add('tearDown outer'));

      group('inner', () {
        setUp(() => log.add('setUp inner'));
        tearDown(() => log.add('tearDown inner'));

        test('a', () {
          addTearDown(() => log.add('addTearDown a1'));
          addTearDown(() => log.add('addTearDown a2'));
          log.add('test a');
        });
      });

      test('b', () => log.add('test b'));
    });

    test('the prediction matches the real order', () {
      expect(predictLifecycle(), orderedEquals(log), reason: 'actual log: $log');
    });
  });

  group('exercise 2: VersionConstraint', () {
    bool allows(String constraint, String version) =>
        VersionConstraint.parse(constraint).allows(Version.parse(version));

    test('any allows everything', () {
      expect(allows('any', '0.0.1'), isTrue);
      expect(allows('any', '99.0.0'), isTrue);
    });

    test('an exact version allows only itself', () {
      expect(allows('1.2.3', '1.2.3'), isTrue);
      expect(allows('1.2.3', '1.2.4'), isFalse);
    });

    test('^1.2.3 is >=1.2.3 <2.0.0', () {
      expect(allows('^1.2.3', '1.2.3'), isTrue);
      expect(allows('^1.2.3', '1.9.0'), isTrue);
      expect(allows('^1.2.3', '1.2.2'), isFalse);
      expect(allows('^1.2.3', '2.0.0'), isFalse, reason: 'a new major may break the API');
    });

    test('^0.4.1 is >=0.4.1 <0.5.0', () {
      expect(allows('^0.4.1', '0.4.9'), isTrue);
      expect(allows('^0.4.1', '0.5.0'), isFalse, reason: 'before 1.0 a minor may break the API');
      expect(allows('^0.4.1', '0.4.0'), isFalse);
    });

    test('^0.0.3 is >=0.0.3 <0.1.0, as in pub', () {
      expect(allows('^0.0.3', '0.0.9'), isTrue);
      expect(allows('^0.0.3', '0.1.0'), isFalse);
    });

    test('single comparisons', () {
      expect(allows('>=1.0.0', '1.0.0'), isTrue);
      expect(allows('>1.0.0', '1.0.0'), isFalse);
      expect(allows('>1.0.0', '1.0.1'), isTrue);
      expect(allows('<=2.0.0', '2.0.0'), isTrue);
      expect(allows('<2.0.0', '2.0.0'), isFalse);
      expect(allows('<2.0.0', '1.99.99'), isTrue);
    });

    test('a range needs every part to hold', () {
      expect(allows('>=1.0.0 <3.0.0', '2.5.0'), isTrue);
      expect(allows('>=1.0.0 <3.0.0', '3.0.0'), isFalse);
      expect(allows('>=1.0.0 <3.0.0', '0.9.0'), isFalse);
      expect(allows('>1.2.0 <=1.4.0', '1.4.0'), isTrue);
    });

    test('versions compare by number, not as text', () {
      expect(allows('>=1.10.0', '1.9.0'), isFalse);
      expect(allows('<1.10.0', '1.9.0'), isTrue);
    });

    test('bad constraints are a FormatException', () {
      for (final bad in ['', '~1.0.0', '>=1.0', 'latest', '^x', '=>1.0.0']) {
        expect(() => VersionConstraint.parse(bad), throwsFormatException, reason: '"$bad"');
      }
    });
  });

  group('exercise 3: RateLimiter', () {
    late FakeClock clock;

    setUp(() => clock = FakeClock());

    RateLimiter limiter(int maxEvents, Duration window) =>
        RateLimiter(maxEvents: maxEvents, window: window, clock: clock);

    test('allows up to maxEvents, then refuses', () {
      final rl = limiter(3, const Duration(seconds: 10));
      expect([for (var i = 0; i < 4; i++) rl.tryAcquire()], [true, true, true, false]);
    });

    test('an event stops counting exactly one window later', () {
      final rl = limiter(1, const Duration(seconds: 10));
      expect(rl.tryAcquire(), isTrue);
      clock.advance(const Duration(seconds: 9, milliseconds: 999));
      expect(rl.tryAcquire(), isFalse);
      clock.advance(const Duration(milliseconds: 1));
      expect(rl.tryAcquire(), isTrue);
    });

    test('the window slides: only events older than the window are forgotten', () {
      final rl = limiter(3, const Duration(seconds: 10));
      expect(rl.tryAcquire(), isTrue); // at 0 s
      clock.advance(const Duration(seconds: 5));
      expect(rl.tryAcquire(), isTrue); // at 5 s
      expect(rl.tryAcquire(), isTrue); // at 5 s
      clock.advance(const Duration(seconds: 5)); // 10 s: the first event is out
      expect(rl.tryAcquire(), isTrue);
      expect(rl.tryAcquire(), isFalse, reason: 'the two events at 5 s still count');
    });

    test('a refused attempt is not counted', () {
      final rl = limiter(1, const Duration(seconds: 10));
      rl.tryAcquire();
      clock.advance(const Duration(seconds: 5));
      expect(rl.tryAcquire(), isFalse);
      clock.advance(const Duration(seconds: 5));
      expect(rl.tryAcquire(), isTrue, reason: 'only the allowed event at 0 s counted');
    });

    test('retryAfter says how long to wait', () {
      final rl = limiter(2, const Duration(seconds: 10));
      expect(rl.retryAfter, Duration.zero);
      rl.tryAcquire();
      clock.advance(const Duration(seconds: 3));
      rl.tryAcquire();
      expect(rl.retryAfter, const Duration(seconds: 7));
      clock.advance(const Duration(seconds: 7));
      expect(rl.retryAfter, Duration.zero);
    });

    test('uses the system clock by default', () {
      final rl = RateLimiter(maxEvents: 1, window: const Duration(hours: 1));
      expect(rl.tryAcquire(), isTrue);
      expect(rl.tryAcquire(), isFalse);
      expect(rl.retryAfter, greaterThan(const Duration(minutes: 59)));
    });

    test('bad arguments are an ArgumentError', () {
      expect(() => limiter(0, const Duration(seconds: 1)), throwsArgumentError);
      expect(() => limiter(1, Duration.zero), throwsArgumentError);
      expect(() => limiter(1, const Duration(seconds: -1)), throwsArgumentError);
    });
  });
}
