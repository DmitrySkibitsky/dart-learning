import 'dart:async';
import 'dart:isolate';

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
  ChecksumWorker._() {
    _replies.listen(_onMessage);
  }

  final _replies = ReceivePort();
  final _exited = ReceivePort();
  final _handshake = Completer<SendPort>();
  late final SendPort _toWorker;
  final _pending = <int, Completer<int>>{};
  var _nextId = 0;
  var _closed = false;

  static Future<ChecksumWorker> spawn() async {
    final worker = ChecksumWorker._();
    await Isolate.spawn(_workerMain, worker._replies.sendPort, onExit: worker._exited.sendPort);
    worker._toWorker = await worker._handshake.future;
    return worker;
  }

  Future<int> checksum(String text) => _request((id) => (id, text));

  Future<int> get handled => _request((id) => (id,));

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _toWorker.send(null);
    await _exited.first;
    _replies.close();
    for (final request in _pending.values) {
      request.completeError(StateError('ChecksumWorker closed'));
    }
    _pending.clear();
  }

  Future<int> _request(Object Function(int id) message) {
    if (_closed) return Future.error(StateError('ChecksumWorker closed'));
    final id = _nextId++;
    final completer = _pending[id] = Completer<int>();
    _toWorker.send(message(id));
    return completer.future;
  }

  void _onMessage(Object? message) {
    if (message is SendPort) {
      _handshake.complete(message);
      return;
    }
    final (int id, int? value, Object? error) = message as (int, int?, Object?);
    final completer = _pending.remove(id);
    if (completer == null) return;
    if (error != null) {
      completer.completeError(error);
    } else {
      completer.complete(value!);
    }
  }
}

/// The worker's entry point. Requests: `(id, text)` for a checksum, `(id,)` for the handled
/// count, `null` to stop. Replies: `(id, value, error)`.
void _workerMain(SendPort toMain) {
  final inbox = ReceivePort();
  toMain.send(inbox.sendPort);
  var handled = 0;
  inbox.listen((message) {
    switch (message) {
      case null:
        inbox.close();
      case (int id, String text):
        handled++;
        try {
          toMain.send((id, fnv1a(text), null));
        } catch (error) {
          toMain.send((id, null, error));
        }
      case (int id,):
        toMain.send((id, handled, null));
    }
  });
}
