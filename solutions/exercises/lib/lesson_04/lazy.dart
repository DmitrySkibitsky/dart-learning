/// Exercise 4: a value computed on first use, at most once.
///
/// Creating a [Lazy] must not call the computation; reading [value] calls it the first time
/// and returns the stored result afterwards. [isComputed] tells whether that has happened.
///
/// Change the declarations as you need; keep the constructor's signature and the members'
/// names and types.
class Lazy<T> {
  Lazy(this._compute);

  final T Function() _compute;

  // A `T?` field plus `!` would break for `Lazy<int?>`, whose value may itself be null;
  // `late final` keeps "not computed yet" separate from the value.
  late final T value = _computeOnce();

  bool _computed = false;

  bool get isComputed => _computed;

  T _computeOnce() {
    final result = _compute();
    _computed = true;
    return result;
  }
}
