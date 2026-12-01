import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_course/lesson_23/countdown.dart';
import 'package:flutter_course/lesson_23/live_value.dart';
import 'package:flutter_course/lesson_23/predict_lifecycle.dart';
import 'package:flutter_course/lesson_23/save_button.dart';

Widget host(Widget child, [TextDirection direction = TextDirection.ltr]) =>
    Directionality(textDirection: direction, child: child);

// close() of a stream controller nobody listened to never completes, so the
// tear-downs do not wait for it.

/// Runs [step] and returns what it added to [lifecycleLog].
Future<List<String>> logOf(Future<void> Function() step) async {
  lifecycleLog.clear();
  await step();
  return List.of(lifecycleLog);
}

void main() {
  group('exercise 1: predict the lifecycle order', () {
    const a = LifecycleProbe(label: 'a');
    const b = LifecycleProbe(label: 'b');

    testWidgets('1: mount', (tester) async {
      final log = await logOf(() => tester.pumpWidget(host(a)));
      expect(predictedMount, log, reason: 'the probe logged $log');
    });

    testWidgets('2: a new configuration', (tester) async {
      await tester.pumpWidget(host(a));
      final log = await logOf(() => tester.pumpWidget(host(b)));
      expect(predictedNewConfiguration, log, reason: 'the probe logged $log');
    });

    testWidgets('3: setState', (tester) async {
      await tester.pumpWidget(host(b));
      final log = await logOf(() async {
        tester
            .state<LifecycleProbeState>(find.byType(LifecycleProbe))
            .refresh();
        await tester.pump();
      });
      expect(predictedSetState, log, reason: 'the probe logged $log');
    });

    testWidgets('4: an inherited dependency changes', (tester) async {
      await tester.pumpWidget(host(b));
      final log = await logOf(
        () => tester.pumpWidget(host(b, TextDirection.rtl)),
      );
      expect(find.text('b rtl'), findsOneWidget);
      expect(predictedDependencyChange, log, reason: 'the probe logged $log');
    });

    testWidgets('5: the key changes', (tester) async {
      await tester.pumpWidget(host(b));
      final log = await logOf(
        () => tester.pumpWidget(
          host(const LifecycleProbe(key: ValueKey(1), label: 'b')),
        ),
      );
      expect(predictedKeyChange, log, reason: 'the probe logged $log');
    });

    testWidgets('6: a GlobalKey moves the probe', (tester) async {
      final key = GlobalKey();
      await tester.pumpWidget(host(LifecycleProbe(key: key, label: 'b')));
      final log = await logOf(
        () => tester.pumpWidget(
          host(
            Center(
              child: LifecycleProbe(key: key, label: 'b'),
            ),
          ),
        ),
      );
      expect(predictedGlobalKeyMove, log, reason: 'the probe logged $log');
    });

    testWidgets('7: removal', (tester) async {
      await tester.pumpWidget(host(b));
      final log = await logOf(() => tester.pumpWidget(host(const SizedBox())));
      expect(predictedRemoval, log, reason: 'the probe logged $log');
    });
  });

  group('exercise 2: Countdown', () {
    testWidgets('counts down once a second and stops at 0', (tester) async {
      var done = 0;
      await tester.pumpWidget(
        host(Countdown(seconds: 3, onDone: () => done++)),
      );
      expect(find.text('3'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 999));
      expect(find.text('3'), findsOneWidget, reason: 'not a second yet');
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.text('2'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('1'), findsOneWidget);
      expect(done, 0);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('0'), findsOneWidget);
      expect(done, 1);
      await tester.pump(const Duration(seconds: 5));
      expect(find.text('0'), findsOneWidget, reason: 'it must stop at 0');
      expect(done, 1, reason: 'onDone is called once');
    });

    testWidgets('restarts when the parent passes new seconds', (tester) async {
      await tester.pumpWidget(host(const Countdown(seconds: 5)));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('3'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpWidget(host(const Countdown(seconds: 10)));
      expect(find.text('10'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 600));
      expect(
        find.text('10'),
        findsOneWidget,
        reason: 'the old timer must be cancelled, a new second starts',
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('9'), findsOneWidget);
    });

    testWidgets('a rebuild with the same seconds does not restart', (
      tester,
    ) async {
      await tester.pumpWidget(host(const Countdown(seconds: 5)));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpWidget(host(const Countdown(seconds: 5)));
      expect(find.text('3'), findsOneWidget);
    });

    testWidgets('no timer outlives the widget', (tester) async {
      await tester.pumpWidget(host(const Countdown(seconds: 5)));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpWidget(host(const SizedBox()));
      // The test binding fails the test if a timer is still pending here.
    });

    testWidgets('0 seconds shows 0 and starts no timer', (tester) async {
      await tester.pumpWidget(host(const Countdown(seconds: 0)));
      expect(find.text('0'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('0'), findsOneWidget);
    });
  });

  group('exercise 3: LiveValue', () {
    testWidgets('shows waiting, then the latest value', (tester) async {
      final controller = StreamController<int>();
      addTearDown(() => unawaited(controller.close()));
      await tester.pumpWidget(host(LiveValue(stream: controller.stream)));
      expect(find.text('waiting'), findsOneWidget);
      controller.add(1);
      await tester.pumpAndSettle();
      expect(find.text('value: 1'), findsOneWidget);
      controller.add(2);
      await tester.pumpAndSettle();
      expect(find.text('value: 2'), findsOneWidget);
    });

    testWidgets('a parent rebuild with the same stream keeps listening', (
      tester,
    ) async {
      final controller = StreamController<int>();
      addTearDown(() => unawaited(controller.close()));
      await tester.pumpWidget(host(LiveValue(stream: controller.stream)));
      controller.add(1);
      await tester.pumpAndSettle();
      await tester.pumpWidget(host(LiveValue(stream: controller.stream)));
      expect(find.text('value: 1'), findsOneWidget);
      controller.add(2);
      await tester.pumpAndSettle();
      expect(find.text('value: 2'), findsOneWidget);
    });

    testWidgets('switches to a new stream and cancels the old one', (
      tester,
    ) async {
      final first = StreamController<int>();
      final second = StreamController<int>();
      addTearDown(() => unawaited(first.close()));
      addTearDown(() => unawaited(second.close()));
      await tester.pumpWidget(host(LiveValue(stream: first.stream)));
      first.add(1);
      await tester.pumpAndSettle();
      await tester.pumpWidget(host(LiveValue(stream: second.stream)));
      expect(first.hasListener, isFalse, reason: 'cancel the old stream');
      expect(second.hasListener, isTrue);
      expect(find.text('waiting'), findsOneWidget);
      second.add(7);
      await tester.pumpAndSettle();
      expect(find.text('value: 7'), findsOneWidget);
    });

    testWidgets('stops listening when removed', (tester) async {
      final controller = StreamController<int>();
      addTearDown(() => unawaited(controller.close()));
      await tester.pumpWidget(host(LiveValue(stream: controller.stream)));
      expect(controller.hasListener, isTrue);
      await tester.pumpWidget(host(const SizedBox()));
      expect(controller.hasListener, isFalse);
      controller.add(1);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('exercise 4: SaveButton across an async gap', () {
    testWidgets('save, saving…, saved', (tester) async {
      final completer = Completer<void>();
      await tester.pumpWidget(host(SaveButton(onSave: () => completer.future)));
      expect(find.text('save'), findsOneWidget);
      await tester.tap(find.text('save'));
      await tester.pump();
      expect(find.text('saving…'), findsOneWidget);
      completer.complete();
      await tester.pumpAndSettle();
      expect(find.text('saved'), findsOneWidget);
    });

    testWidgets('shows failed when onSave throws', (tester) async {
      await tester.pumpWidget(
        host(SaveButton(onSave: () async => throw StateError('disk full'))),
      );
      await tester.tap(find.text('save'));
      await tester.pump();
      expect(find.text('failed'), findsOneWidget);
    });

    testWidgets('ignores taps while saving', (tester) async {
      final completer = Completer<void>();
      var calls = 0;
      await tester.pumpWidget(
        host(
          SaveButton(
            onSave: () {
              calls++;
              return completer.future;
            },
          ),
        ),
      );
      await tester.tap(find.text('save'));
      await tester.pump();
      await tester.tap(find.text('saving…'));
      await tester.pump();
      expect(calls, 1);
      completer.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('can save again after saving', (tester) async {
      var calls = 0;
      await tester.pumpWidget(host(SaveButton(onSave: () async => calls++)));
      await tester.tap(find.text('save'));
      await tester.pump();
      await tester.tap(find.text('saved'));
      await tester.pump();
      expect(calls, 2);
    });

    testWidgets('removal while saving causes no error', (tester) async {
      final completer = Completer<void>();
      await tester.pumpWidget(host(SaveButton(onSave: () => completer.future)));
      await tester.tap(find.text('save'));
      await tester.pump();
      await tester.pumpWidget(host(const SizedBox()));
      completer.complete();
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: 'setState after dispose: check mounted after the await',
      );
    });
  });
}
