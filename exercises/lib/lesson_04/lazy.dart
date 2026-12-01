/// Exercise 4: a value computed on first use, at most once.
///
/// Creating a [Lazy] must not call the computation; reading [value] calls it the first time
/// and returns the stored result afterwards. [isComputed] tells whether that has happened.
///
/// Change the declarations as you need; keep the constructor's signature and the members'
/// names and types.
class Lazy<T> {
  Lazy(this._compute);

  // ignore: unused_field (you will use it)
  final T Function() _compute;

  T get value => throw UnimplementedError('lesson 04, exercise 4');

  bool get isComputed => throw UnimplementedError('lesson 04, exercise 4');
}
