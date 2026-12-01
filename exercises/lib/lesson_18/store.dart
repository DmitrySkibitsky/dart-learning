/// Exercise 4: holds a value and streams its changes, like a `BehaviorSubject`.
///
/// - [changes] can be listened to any number of times; each listener first gets the value
///   current at the moment it listens, then every later change.
/// - Setting [value] to a value equal (`==`) to the current one sends nothing.
/// - A listener that cancels does not affect the others.
/// - [close] sends `done` to every listener; after it, setting [value] throws a [StateError],
///   and a new listener gets the current value and then `done`.
class Store<T> {
  Store(T initial) {
    throw UnimplementedError('lesson 18, exercise 4');
  }

  T get value {
    throw UnimplementedError('lesson 18, exercise 4');
  }

  set value(T newValue) {
    throw UnimplementedError('lesson 18, exercise 4');
  }

  Stream<T> get changes {
    throw UnimplementedError('lesson 18, exercise 4');
  }

  /// Whether anyone listens to [changes] now.
  bool get hasListeners {
    throw UnimplementedError('lesson 18, exercise 4');
  }

  Future<void> close() {
    throw UnimplementedError('lesson 18, exercise 4');
  }
}
