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
Set<OrderStatus> nextStatuses(OrderStatus from) =>
    throw UnimplementedError('lesson 12, exercise 4');

/// Whether no status can follow [status].
bool isFinal(OrderStatus status) =>
    throw UnimplementedError('lesson 12, exercise 4');

/// Whether [history] is a possible life of an order: it is not empty, starts
/// at [OrderStatus.pending], and every step is allowed by [nextStatuses].
bool isValidHistory(List<OrderStatus> history) =>
    throw UnimplementedError('lesson 12, exercise 4');
