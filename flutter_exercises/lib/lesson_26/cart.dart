import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// An immutable shopping cart: quantities by product name, and a coupon.
class Cart {
  const Cart({this.items = const {}, this.coupon});

  final Map<String, int> items;
  final String? coupon;

  /// Exercise 4. The sum of all quantities.
  int get totalCount => throw UnimplementedError('lesson 26, exercise 4');
}

/// Exercise 4. The cart, empty at first. Every change replaces [state].
class CartNotifier extends Notifier<Cart> {
  @override
  Cart build() => throw UnimplementedError('lesson 26, exercise 4');

  /// Adds one [product].
  void add(String product) => throw UnimplementedError('lesson 26, exercise 4');

  /// Sets or clears the coupon; quantities stay.
  void applyCoupon(String? coupon) =>
      throw UnimplementedError('lesson 26, exercise 4');
}

final cartProvider = NotifierProvider<CartNotifier, Cart>(CartNotifier.new);

/// Exercise 4. Shows `Text('N items')` with the cart's total count and is
/// rebuilt only when that number changes, not on any other cart change.
/// [onBuild] is called on every build (tests count builds with it).
class CartBadge extends ConsumerWidget {
  const CartBadge({super.key, this.onBuild});

  final VoidCallback? onBuild;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    throw UnimplementedError('lesson 26, exercise 4');
  }
}

/// Exercise 4. Shows [child] and calls [onLimitReached] once each time the
/// cart's total count goes from below [limit] to [limit] or more. It is a
/// side effect: the widget itself must not rebuild when the cart changes.
class CartLimitWatcher extends ConsumerWidget {
  const CartLimitWatcher({
    super.key,
    required this.limit,
    required this.onLimitReached,
    required this.child,
    this.onBuild,
  });

  final int limit;
  final VoidCallback onLimitReached;
  final Widget child;
  final VoidCallback? onBuild;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    throw UnimplementedError('lesson 26, exercise 4');
  }
}
