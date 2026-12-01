/// Exercise 3: calls [action] until it succeeds, at most [attempts] times (at least 1),
/// and returns its result.
///
/// Only failures that are worth another try are retried: an [Exception] for which
/// [retryIf] returns true (by default every [Exception]). Anything else, in particular an
/// [Error], is a bug: rethrow it at once. When the last attempt fails, its exception is
/// rethrown with its original stack trace.
///
/// [onRetry] is told about every failure that is retried, before the next attempt.
T retry<T>(
  T Function() action, {
  int attempts = 3,
  bool Function(Exception error)? retryIf,
  void Function(Exception error, int attempt)? onRetry,
}) {
  assert(attempts >= 1, 'attempts must be at least 1, got $attempts');
  for (var attempt = 1; ; attempt++) {
    try {
      return action();
    } on Exception catch (e) {
      final retryable = retryIf?.call(e) ?? true;
      if (!retryable || attempt >= attempts) rethrow;
      onRetry?.call(e, attempt);
    }
  }
}
