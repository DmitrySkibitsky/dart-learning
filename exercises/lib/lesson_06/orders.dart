/// An order of [cents] by [customer].
class Order {
  const Order(this.customer, this.cents);

  final String customer;
  final int cents;

  @override
  String toString() => 'Order($customer, $cents)';
}

/// Exercise 3a: the sum of the orders of every customer, customers in the order of their
/// first order.
Map<String, int> totalsByCustomer(Iterable<Order> orders) {
  throw UnimplementedError('lesson 06, exercise 3');
}

/// Exercise 3b: the customers sorted by their total, highest first; equal totals
/// alphabetically.
List<String> customersByTotal(Iterable<Order> orders) {
  throw UnimplementedError('lesson 06, exercise 3');
}

/// Exercise 3c: the order with the most cents, the earliest one when several tie; `null`
/// when there are no orders.
Order? largestOrder(Iterable<Order> orders) {
  throw UnimplementedError('lesson 06, exercise 3');
}
