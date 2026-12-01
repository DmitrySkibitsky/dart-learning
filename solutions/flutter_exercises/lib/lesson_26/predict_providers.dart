import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the providers below did, in order; tests clear it.
final providerLog = <String>[];

// Given code: do not change it.

class CounterNotifier extends Notifier<int> {
  @override
  int build() {
    providerLog.add('counter build');
    ref.onDispose(() => providerLog.add('counter dispose'));
    return 0;
  }

  void increment() => state++;
}

final counterProvider = NotifierProvider<CounterNotifier, int>(
  CounterNotifier.new,
);

final doubledProvider = Provider<int>((ref) {
  providerLog.add('doubled build');
  ref.onDispose(() => providerLog.add('doubled dispose'));
  return ref.watch(counterProvider) * 2;
});

final tempProvider = Provider.autoDispose<int>((ref) {
  providerLog.add('temp build');
  ref.onDispose(() => providerLog.add('temp dispose'));
  return 1;
});

// Exercise 1. Every scenario starts with a new, empty ProviderContainer.
// Write what each step adds to providerLog.

/// A: `container.read(doubledProvider)` twice.
List<String> get predictedReadTwice => ['doubled build', 'counter build'];

/// B1: after A, `container.read(counterProvider.notifier).increment()`.
/// Nothing listens to either provider.
List<String> get predictedIncrementUnwatched => ['doubled dispose'];

/// B2: after B1, `container.read(doubledProvider)`.
List<String> get predictedReadAfterIncrement => ['doubled build'];

/// C: `container.listen(doubledProvider, (prev, next) => values.add(next),
/// fireImmediately: true)`, then `increment()` twice in a row, then one
/// turn of the event loop (`await Future<void>.delayed(Duration.zero)`).
/// What is in `values`?
List<int> get predictedListenedValues => [0, 4];

/// D: `container.read(tempProvider)`, then one turn of the event loop.
List<String> get predictedAutoDispose => ['temp build', 'temp dispose'];

/// E: after `increment()`, `container.invalidate(counterProvider)`, then
/// `container.read(counterProvider)`. Only the log of these two calls.
List<String> get predictedInvalidate => ['counter dispose', 'counter build'];
