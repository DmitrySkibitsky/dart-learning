/// The 32-bit FNV-1a hash of the UTF-16 code units of [text]. Already written: the worker calls
/// it. Throws an [ArgumentError] for an empty [text].
int fnv1a(String text) {
  if (text.isEmpty) throw ArgumentError.value(text, 'text', 'must not be empty');
  var hash = 0x811c9dc5;
  for (final unit in text.codeUnits) {
    hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
  }
  return hash;
}

/// Exercise 3: a long-lived isolate that computes [fnv1a] checksums.
///
/// - [spawn] starts one isolate; every request of this worker goes to it.
/// - Requests may run concurrently; each future completes with the answer to its own request.
/// - When [fnv1a] throws in the worker, [checksum] fails with that error, and the worker keeps
///   serving later requests.
/// - [handled] asks the worker how many [checksum] requests it has handled.
/// - [close] stops the isolate and completes once it has exited; requests that are still
///   pending fail with a [StateError], and so does every call after [close].
class ChecksumWorker {
  static Future<ChecksumWorker> spawn() {
    throw UnimplementedError('lesson 19, exercise 3');
  }

  Future<int> checksum(String text) {
    throw UnimplementedError('lesson 19, exercise 3');
  }

  Future<int> get handled {
    throw UnimplementedError('lesson 19, exercise 3');
  }

  Future<void> close() {
    throw UnimplementedError('lesson 19, exercise 3');
  }
}
