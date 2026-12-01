// Exercise 2: generic functions whose results keep their element types.

/// Applies [transform] to every item and keeps the non-null results, in order.
///
/// `mapNotNull(['1', 'x', '3'], int.tryParse)` is `[1, 3]`, a `List<int>`.
List<R> mapNotNull<T, R extends Object>(
  Iterable<T> items,
  R? Function(T item) transform,
) => throw UnimplementedError('lesson 13, exercise 2');

/// Groups [items] by [keyOf], keeping the order of items inside each group
/// and the order in which keys first appear.
///
/// The result's runtime type must be `Map<K, List<T>>`: a test checks it with
/// `is`, which sees the real type arguments.
Map<K, List<T>> groupBy<T, K>(Iterable<T> items, K Function(T item) keyOf) =>
    throw UnimplementedError('lesson 13, exercise 2');

/// The first item that satisfies [test], or null when none does.
T? firstWhereOrNull<T>(Iterable<T> items, bool Function(T item) test) =>
    throw UnimplementedError('lesson 13, exercise 2');
