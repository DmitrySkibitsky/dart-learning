/// Exercise 1: a mixin that lets any class notify listeners about changes.
///
/// - [addListener] registers a callback; adding the same function twice registers it twice.
/// - [removeListener] removes one registration; removing an unknown function does nothing.
/// - [notifyListeners] calls every registered listener in the order they were added. A
///   listener may remove itself while being notified: iterate over a copy.
mixin Observable {
  void addListener(void Function() listener) =>
      throw UnimplementedError('lesson 10, exercise 1');

  void removeListener(void Function() listener) =>
      throw UnimplementedError('lesson 10, exercise 1');

  void notifyListeners() => throw UnimplementedError('lesson 10, exercise 1');
}

/// A counter whose listeners hear about every change of [value].
class Counter with Observable {
  int value = 0;

  /// Adds one and notifies the listeners.
  void increment() => throw UnimplementedError('lesson 10, exercise 1');
}

/// A plain class that gains the same ability: notifies on every change of [title].
class Document with Observable {
  String get title => throw UnimplementedError('lesson 10, exercise 1');

  /// Notifies only when the title actually changes. The initial title is empty.
  set title(String value) => throw UnimplementedError('lesson 10, exercise 1');
}
