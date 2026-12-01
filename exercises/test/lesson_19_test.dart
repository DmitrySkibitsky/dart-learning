import 'package:dart_course/lesson_19/checksum_worker.dart';
import 'package:dart_course/lesson_19/predict_isolate.dart';
import 'package:dart_course/lesson_19/word_count.dart';
import 'package:test/test.dart';

void main() {
  group('exercise 1: predict what each isolate sees', () {
    test('the prediction matches the scenario', () async {
      final actual = await scenarioIsolate();
      expect(predictIsolate(), orderedEquals(actual), reason: 'actual: $actual');
    });
  });

  group('exercise 2: wordCountInBackground', () {
    setUp(() => wordCountCalls = 0);

    test('counts words like wordCount does', () async {
      const text = "The cat and the hat. THE END, isn't it?";
      expect(await wordCountInBackground(text), wordCount(text));
    });

    test('runs in another isolate: the counter of this one does not change', () async {
      await wordCountInBackground('one two two');
      expect(
        wordCountCalls,
        0,
        reason: 'wordCount ran in this isolate; another isolate has its own wordCountCalls',
      );
    });

    test('an empty text gives an empty map', () async {
      expect(await wordCountInBackground(''), isEmpty);
    });

    test('handles a large text', () async {
      final text = List.filled(100000, 'alpha beta').join(' ');
      final counts = await wordCountInBackground(text);
      expect(counts, {'alpha': 100000, 'beta': 100000});
    });
  });

  group('exercise 3: ChecksumWorker', () {
    late ChecksumWorker worker;

    setUp(() async => worker = await ChecksumWorker.spawn());
    tearDown(() => worker.close());

    test('computes the same checksum as fnv1a', () async {
      expect(await worker.checksum('hello'), fnv1a('hello'));
      expect(await worker.checksum('привіт'), fnv1a('привіт'));
    });

    test('concurrent requests get their own answers', () async {
      final texts = [for (var i = 0; i < 50; i++) 'text number $i'];
      final results = await Future.wait([for (final t in texts) worker.checksum(t)]);
      expect(results, [for (final t in texts) fnv1a(t)]);
    });

    test('one isolate handles every request', () async {
      await Future.wait([for (var i = 0; i < 10; i++) worker.checksum('$i')]);
      expect(await worker.handled, 10, reason: 'all requests must go to the same isolate');
    });

    test('an error in the worker fails that request only', () async {
      await expectLater(worker.checksum(''), throwsArgumentError);
      expect(await worker.checksum('still alive'), fnv1a('still alive'));
      expect(await worker.handled, 2);
    });

    test('calls after close fail with a StateError', () async {
      await worker.close();
      expect(() => worker.checksum('late'), throwsStateError);
      expect(() => worker.handled, throwsStateError);
    });

    test('close can be called twice', () async {
      await worker.close();
      await worker.close();
    });

    test('two workers are separate isolates', () async {
      final other = await ChecksumWorker.spawn();
      addTearDown(other.close);
      await worker.checksum('a');
      await worker.checksum('b');
      await other.checksum('c');
      expect(await worker.handled, 2);
      expect(await other.handled, 1);
    });
  });
}
