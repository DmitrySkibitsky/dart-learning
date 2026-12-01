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
      other is Money && other.cents == cents && other.currency == currency;

  @override
  int get hashCode => Object.hash(cents, currency);

  @override
  int compareTo(Money other) {
    _checkSameCurrency(other);
    return cents.compareTo(other.cents);
  }

  Money operator +(Money other) {
    _checkSameCurrency(other);
    return Money(cents + other.cents, currency);
  }

  void _checkSameCurrency(Money other) {
    if (other.currency != currency) {
      throw ArgumentError('cannot mix $currency and ${other.currency}');
    }
  }

  @override
  String toString() {
    final sign = cents < 0 ? '-' : '';
    final abs = cents.abs();
    final fraction = (abs % 100).toString().padLeft(2, '0');
    return '$sign${abs ~/ 100}.$fraction $currency';
  }
}
