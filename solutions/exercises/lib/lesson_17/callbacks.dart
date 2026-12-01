import 'dart:async';

/// A callback-style API that cannot be changed. An implementation may call a callback
/// synchronously, later, twice, or never, and [read] itself may throw.
abstract interface class LegacyReader {
  void read(
    String key, {
    required void Function(String value) onSuccess,
    required void Function(Object error) onError,
  });
}

/// Exercise 2: reads [key] through [reader] as a future.
///
/// - Completes with the first value passed to `onSuccess`, or fails with the first error passed
///   to `onError` or thrown by `read`; later callbacks are ignored.
/// - Never throws synchronously.
/// - With a [timeout], fails with a `TimeoutException` when no callback came in time.
Future<String> readAsFuture(LegacyReader reader, String key, {Duration? timeout}) {
  final completer = Completer<String>();
  try {
    reader.read(
      key,
      onSuccess: (value) {
        if (!completer.isCompleted) completer.complete(value);
      },
      onError: (error) {
        if (!completer.isCompleted) completer.completeError(error);
      },
    );
  } catch (error, stack) {
    if (!completer.isCompleted) completer.completeError(error, stack);
  }
  final future = completer.future;
  return timeout == null ? future : future.timeout(timeout);
}
