// Exercise 4: a store that replaces state and compares old with new.

/// Holds one immutable state value and notifies listeners when it changes.
///
/// The state is never mutated in place: [update] computes a new value from
/// the current one. Listeners are notified only when the new state is not
/// `==` to the previous one, with both values.
class Store<S> {
  Store(S initial) {
    throw UnimplementedError('lesson 15, exercise 4');
  }

  /// The current state.
  S get state => throw UnimplementedError('lesson 15, exercise 4');

  /// Replaces the state with `reducer(state)` and notifies listeners if it
  /// changed. Returns whether it changed.
  bool update(S Function(S current) reducer) =>
      throw UnimplementedError('lesson 15, exercise 4');

  /// Calls [listener] after each change, in the order listeners were added.
  ///
  /// Returns a function that removes this listener; calling it twice is
  /// harmless.
  void Function() listen(void Function(S previous, S next) listener) =>
      throw UnimplementedError('lesson 15, exercise 4');
}
