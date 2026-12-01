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
  final totals = <String, int>{};
  for (final order in orders) {
    totals.update(
      order.customer,
      (sum) => sum + order.cents,
      ifAbsent: () => order.cents,
    );
  }
  return totals;
}

/// Exercise 3b: the customers sorted by their total, highest first; equal totals
/// alphabetically.
List<String> customersByTotal(Iterable<Order> orders) {
  final totals = totalsByCustomer(orders);
  // Every sorted key comes from `totals`, so the lookups below cannot miss.
  return totals.keys.toList()..sort((a, b) {
    final byTotal = totals[b]!.compareTo(totals[a]!);
    return byTotal != 0 ? byTotal : a.compareTo(b);
  });
}

/// Exercise 3c: the order with the most cents, the earliest one when several tie; `null`
/// when there are no orders.
Order? largestOrder(Iterable<Order> orders) {
  Order? largest;
  for (final order in orders) {
    if (largest == null || order.cents > largest.cents) largest = order;
  }
  return largest;
}
