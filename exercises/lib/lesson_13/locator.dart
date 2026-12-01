// Exercise 4: an API that uses type arguments as runtime keys.

/// A minimal service locator: one instance per type.
///
/// Design it around reified type arguments: `register<Logger>(...)` and
/// `get<Logger>()` must find the same entry, and the key is the type argument,
/// not the instance's runtime type. So after `register<Logger>(ConsoleLogger())`,
/// `get<Logger>()` works and `get<ConsoleLogger>()` throws.
class ServiceLocator {
  /// Registers [instance] under [T]. Registering [T] again throws a
  /// [StateError]; use [replace] for that.
  void register<T extends Object>(T instance) =>
      throw UnimplementedError('lesson 13, exercise 4');

  /// Registers [instance] under [T], replacing a previous one if any.
  void replace<T extends Object>(T instance) =>
      throw UnimplementedError('lesson 13, exercise 4');

  /// The instance registered under [T]. Throws a [StateError] that names [T]
  /// when there is none.
  T get<T extends Object>() =>
      throw UnimplementedError('lesson 13, exercise 4');

  /// The instance registered under [T], or null.
  T? maybeGet<T extends Object>() =>
      throw UnimplementedError('lesson 13, exercise 4');

  /// Whether an instance is registered under [T].
  bool has<T extends Object>() =>
      throw UnimplementedError('lesson 13, exercise 4');
}
