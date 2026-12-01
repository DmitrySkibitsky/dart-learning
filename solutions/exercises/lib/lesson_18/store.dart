import 'dart:async';

/// Exercise 4: holds a value and streams its changes, like a `BehaviorSubject`.
///
/// - [changes] can be listened to any number of times; each listener first gets the value
///   current at the moment it listens, then every later change.
/// - Setting [value] to a value equal (`==`) to the current one sends nothing.
/// - A listener that cancels does not affect the others.
/// - [close] sends `done` to every listener; after it, setting [value] throws a [StateError],
///   and a new listener gets the current value and then `done`.
class Store<T> {
  Store(T initial) : _value = initial;

  T _value;
  final _listeners = <MultiStreamController<T>>{};
  bool _closed = false;

  T get value => _value;

  set value(T newValue) {
    if (_closed) throw StateError('Store is closed');
    if (newValue == _value) return;
    _value = newValue;
    for (final listener in _listeners) {
      listener.add(newValue);
    }
  }

  /// Stream.multi calls the callback once per listener: unlike a broadcast controller, it can
  /// greet each one with the current value.
  Stream<T> get changes => Stream.multi((listener) {
    listener.add(_value);
    if (_closed) {
      listener.close();
      return;
    }
    _listeners.add(listener);
    listener.onCancel = () => _listeners.remove(listener);
  }, isBroadcast: true);

  /// Whether anyone listens to [changes] now.
  bool get hasListeners => _listeners.isNotEmpty;

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    final listeners = _listeners.toList();
    _listeners.clear();
    await Future.wait([for (final listener in listeners) listener.close()]);
  }
}
