/// The largest integer a JavaScript number holds exactly: 2^53 - 1.
const maxSafeWebInt = 9007199254740991;

/// Exercise 4a: whether [a] and [b] are equal up to rounding errors.
///
/// True when they are `==` (this covers equal infinities), or when the difference is at
/// most [absolute] or at most [relative] times the larger magnitude of the two. NaN is close
/// to nothing, not even to NaN.
bool nearlyEqual(
  double a,
  double b, {
  double relative = 1e-9,
  double absolute = 1e-12,
}) {
  if (a == b) return true;
  // With an infinity the scale below is infinite too, and `inf <= inf` would call infinity
  // close to any finite number. NaN is not finite either.
  if (!a.isFinite || !b.isFinite) return false;
  final difference = (a - b).abs();
  final scale = a.abs() > b.abs() ? a.abs() : b.abs();
  return difference <= absolute || difference <= relative * scale;
}

/// Exercise 4b: whether [n] survives compilation to JavaScript unchanged, that is
/// `-maxSafeWebInt <= n <= maxSafeWebInt`. Must be right for every native int.
// Not `n.abs() <= maxSafeWebInt`: the smallest int has no positive counterpart, and its abs()
// wraps around to itself, a negative number.
bool isSafeOnWeb(int n) => n >= -maxSafeWebInt && n <= maxSafeWebInt;
