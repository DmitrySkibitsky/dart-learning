/// The outcome of a payment: exactly one of the classes below, and no other library can add
/// a fourth. Given code for exercise 2; write the two functions at the end.
sealed class PaymentResult {
  const PaymentResult();
}

final class Paid extends PaymentResult {
  final int cents;
  final String receipt;
  const Paid(this.cents, this.receipt);
}

final class Declined extends PaymentResult {
  final String reason;
  const Declined(this.reason);
}

final class Pending extends PaymentResult {
  final Duration retryAfter;
  const Pending(this.retryAfter);
}

/// Exercise 2a: a message for the user, from one exhaustive `switch` expression (no
/// `default`, no `_`):
///
/// - `Paid` of 0 cents: `Nothing to pay`;
/// - other `Paid`: `Paid 12.50 (receipt R-1)`;
/// - `Declined`: `Declined: <reason>`;
/// - `Pending` with less than a minute to wait: `Pending, retry in 30 s`;
/// - other `Pending`: `Pending, retry in 5 min` (whole minutes, rounded down).
String describe(PaymentResult result) {
  throw UnimplementedError('lesson 11, exercise 2');
}

/// Exercise 2b: whether the result will not change any more (`Paid` and `Declined`).
bool isSettled(PaymentResult result) {
  throw UnimplementedError('lesson 11, exercise 2');
}
