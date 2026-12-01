// Exercise 4: an API that uses type arguments as runtime keys.

/// A minimal service locator: one instance per type.
///
/// Design it around reified type arguments: `register<Logger>(...)` and
/// `get<Logger>()` must find the same entry, and the key is the type argument,
/// not the instance's runtime type. So after `register<Logger>(ConsoleLogger())`,
/// `get<Logger>()` works and `get<ConsoleLogger>()` throws.
class ServiceLocator {
  // T is a real type at runtime, so it can be a map key. The cast in get is
  // safe: only register and replace write, and they store a T under T.
  final _instances = <Type, Object>{};

  /// Registers [instance] under [T]. Registering [T] again throws a
  /// [StateError]; use [replace] for that.
  void register<T extends Object>(T instance) {
    if (_instances.containsKey(T)) {
      throw StateError('$T is already registered');
    }
    _instances[T] = instance;
  }

  /// Registers [instance] under [T], replacing a previous one if any.
  void replace<T extends Object>(T instance) => _instances[T] = instance;

  /// The instance registered under [T]. Throws a [StateError] that names [T]
  /// when there is none.
  T get<T extends Object>() =>
      maybeGet<T>() ?? (throw StateError('No instance registered for $T'));

  /// The instance registered under [T], or null.
  T? maybeGet<T extends Object>() => _instances[T] as T?;

  /// Whether an instance is registered under [T].
  bool has<T extends Object>() => _instances.containsKey(T);
}
