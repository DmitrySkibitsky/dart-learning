// Exercise 2: a value class with == and hashCode.

/// An amount of money in minor units (cents) of one currency.
final class Money {
  const Money(this.cents, this.currency);

  /// The amount in minor units: 1234 is 12.34.
  final int cents;

  /// An ISO 4217 code such as `'EUR'`.
  final String currency;

  /// The sum of two amounts. Different currencies throw an [ArgumentError].
  Money operator +(Money other) {
    if (other.currency != currency) {
      throw ArgumentError('Cannot add $other to $this');
    }
    return Money(cents + other.cents, currency);
  }

  /// This amount multiplied by [factor], rounded to whole cents.
  Money operator *(num factor) => Money((cents * factor).round(), currency);

  @override
  bool operator ==(Object other) =>
      other is Money && other.cents == cents && other.currency == currency;

  @override
  int get hashCode => Object.hash(cents, currency);

  @override
  String toString() {
    final sign = cents < 0 ? '-' : '';
    final abs = cents.abs();
    final fraction = (abs % 100).toString().padLeft(2, '0');
    return '$sign${abs ~/ 100}.$fraction $currency';
  }
}
