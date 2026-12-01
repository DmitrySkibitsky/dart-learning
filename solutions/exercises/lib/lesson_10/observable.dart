/// Exercise 1: a mixin that lets any class notify listeners about changes.
///
/// - [addListener] registers a callback; adding the same function twice registers it twice.
/// - [removeListener] removes one registration; removing an unknown function does nothing.
/// - [notifyListeners] calls every registered listener in the order they were added. A
///   listener may remove itself while being notified: iterate over a copy.
mixin Observable {
  final List<void Function()> _listeners = [];

  void addListener(void Function() listener) => _listeners.add(listener);

  void removeListener(void Function() listener) => _listeners.remove(listener);

  void notifyListeners() {
    for (final listener in List.of(_listeners)) {
      listener();
    }
  }
}

/// A counter whose listeners hear about every change of [value].
class Counter with Observable {
  int value = 0;

  /// Adds one and notifies the listeners.
  void increment() {
    value++;
    notifyListeners();
  }
}

/// A plain class that gains the same ability: notifies on every change of [title].
class Document with Observable {
  String _title = '';

  String get title => _title;

  /// Notifies only when the title actually changes. The initial title is empty.
  set title(String value) {
    if (value == _title) return;
    _title = value;
    notifyListeners();
  }
}
