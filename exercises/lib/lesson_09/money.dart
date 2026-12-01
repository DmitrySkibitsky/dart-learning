/// Exercise 3: an amount of money that behaves as a value.
///
/// - Two [Money] are equal when both [cents] and [currency] are equal; [hashCode] keeps the
///   `==`/`hashCode` contract, so [Money] works in a `Set` and as a `Map` key.
/// - [Money] implements `Comparable<Money>`: [compareTo] orders by [cents], and `List.sort()`
///   works without a comparator. Comparing or adding different currencies throws an
///   [ArgumentError].
/// - [toString] gives `1.50 EUR`, `-0.05 USD`.
class Money implements Comparable<Money> {
  final int cents;
  final String currency;

  const Money(this.cents, this.currency);

  @override
  bool operator ==(Object other) =>
      throw UnimplementedError('lesson 09, exercise 3');

  @override
  int get hashCode => throw UnimplementedError('lesson 09, exercise 3');

  @override
  int compareTo(Money other) =>
      throw UnimplementedError('lesson 09, exercise 3');

  Money operator +(Money other) =>
      throw UnimplementedError('lesson 09, exercise 3');

  @override
  String toString() => throw UnimplementedError('lesson 09, exercise 3');
}
