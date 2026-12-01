// Exercise 4: a store that replaces state and compares old with new.

/// Holds one immutable state value and notifies listeners when it changes.
///
/// The state is never mutated in place: [update] computes a new value from
/// the current one. Listeners are notified only when the new state is not
/// `==` to the previous one, with both values.
class Store<S> {
  Store(S initial) : _state = initial;

  S _state;
  final _listeners = <void Function(S previous, S next)>[];

  /// The current state.
  S get state => _state;

  /// Replaces the state with `reducer(state)` and notifies listeners if it
  /// changed. Returns whether it changed.
  bool update(S Function(S current) reducer) {
    final previous = _state;
    final next = reducer(previous);
    if (next == previous) return false;
    _state = next;
    // A copy: a listener may unsubscribe while we iterate.
    for (final listener in [..._listeners]) {
      listener(previous, next);
    }
    return true;
  }

  /// Calls [listener] after each change, in the order listeners were added.
  ///
  /// Returns a function that removes this listener; calling it twice is
  /// harmless.
  void Function() listen(void Function(S previous, S next) listener) {
    // A wrapper gives each subscription its own identity, so the same
    // function added twice is removed one subscription at a time.
    void entry(S previous, S next) => listener(previous, next);
    _listeners.add(entry);
    return () => _listeners.remove(entry);
  }
}
