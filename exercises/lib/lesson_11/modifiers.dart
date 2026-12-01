/// Exercise 1: the class modifier table, from memory.
///
/// Fill in both functions without looking at the lesson's table, run the tests, and only then
/// compare. Each answer is about code in *another* library than the class itself.
library;

/// How a class is declared.
enum Modifier {
  /// `class C`
  plain,

  /// `abstract class C`
  abstractClass,

  /// `base class C`
  baseClass,

  /// `interface class C`
  interfaceClass,

  /// `final class C`
  finalClass,

  /// `sealed class C`
  sealedClass,

  /// `abstract interface class C`
  abstractInterfaceClass,

  /// `mixin class C`
  mixinClass,
}

/// What code outside the class's library tries to do with it.
enum Use {
  /// `C()`
  construct,

  /// `class D extends C`
  extend,

  /// `class D implements C`
  implement,

  /// `class D with C`
  mixIn,
}

/// Exercise 1a: the uses another library is allowed for a class declared with [modifier].
Set<Use> allowedOutside(Modifier modifier) {
  throw UnimplementedError('lesson 11, exercise 1');
}

/// Exercise 1b: whether every subtype of such a class, in any library, must itself be
/// declared `base`, `final` or `sealed`.
bool subtypesMustBeRestricted(Modifier modifier) {
  throw UnimplementedError('lesson 11, exercise 1');
}
