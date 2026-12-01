// Exercise 4: an exhaustive switch over an enum in another layer.

import 'parse.dart';

/// The statuses an order may move to from [from]:
///
/// - pending → paid or cancelled;
/// - paid → shipped or cancelled;
/// - shipped → delivered;
/// - delivered and cancelled are final: nothing.
///
/// Write it as a switch expression with one case per value and no `_`, so that
/// a new status added to [OrderStatus] fails to compile here.
Set<OrderStatus> nextStatuses(OrderStatus from) => switch (from) {
  OrderStatus.pending => {OrderStatus.paid, OrderStatus.cancelled},
  OrderStatus.paid => {OrderStatus.shipped, OrderStatus.cancelled},
  OrderStatus.shipped => {OrderStatus.delivered},
  OrderStatus.delivered || OrderStatus.cancelled => {},
};

/// Whether no status can follow [status].
bool isFinal(OrderStatus status) => nextStatuses(status).isEmpty;

/// Whether [history] is a possible life of an order: it is not empty, starts
/// at [OrderStatus.pending], and every step is allowed by [nextStatuses].
bool isValidHistory(List<OrderStatus> history) {
  if (history.isEmpty || history.first != OrderStatus.pending) return false;
  for (var i = 1; i < history.length; i++) {
    if (!nextStatuses(history[i - 1]).contains(history[i])) return false;
  }
  return true;
}
