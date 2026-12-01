// Exercise 2: a value class with == and hashCode.

/// An amount of money in minor units (cents) of one currency.
///
/// Make it a value: two `Money` with the same amount and currency are equal
/// and have the same [hashCode], so they work in sets and as map keys. Add
/// `==`, `hashCode` and `toString` (`'12.34 EUR'`, `'-0.05 USD'`).
final class Money {
  const Money(this.cents, this.currency);

  /// The amount in minor units: 1234 is 12.34.
  final int cents;

  /// An ISO 4217 code such as `'EUR'`.
  final String currency;

  /// The sum of two amounts. Different currencies throw an [ArgumentError].
  Money operator +(Money other) =>
      throw UnimplementedError('lesson 15, exercise 2');

  /// This amount multiplied by [factor], rounded to whole cents.
  Money operator *(num factor) =>
      throw UnimplementedError('lesson 15, exercise 2');
}
