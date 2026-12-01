// Exercise 4: an exhaustive switch over a sealed hierarchy.

/// An arithmetic expression over integers.
sealed class Expr {
  const Expr();
}

final class Num extends Expr {
  const Num(this.value);
  final int value;

  @override
  bool operator ==(Object other) => other is Num && other.value == value;
  @override
  int get hashCode => value.hashCode;
  @override
  String toString() => 'Num($value)';
}

final class Add extends Expr {
  const Add(this.left, this.right);
  final Expr left;
  final Expr right;

  @override
  bool operator ==(Object other) =>
      other is Add && other.left == left && other.right == right;
  @override
  int get hashCode => Object.hash(Add, left, right);
  @override
  String toString() => 'Add($left, $right)';
}

final class Mul extends Expr {
  const Mul(this.left, this.right);
  final Expr left;
  final Expr right;

  @override
  bool operator ==(Object other) =>
      other is Mul && other.left == left && other.right == right;
  @override
  int get hashCode => Object.hash(Mul, left, right);
  @override
  String toString() => 'Mul($left, $right)';
}

final class Neg extends Expr {
  const Neg(this.operand);
  final Expr operand;

  @override
  bool operator ==(Object other) => other is Neg && other.operand == operand;
  @override
  int get hashCode => Object.hash(Neg, operand);
  @override
  String toString() => 'Neg($operand)';
}

/// The value of [expr].
int evaluate(Expr expr) => switch (expr) {
  Num(:final value) => value,
  Add(:final left, :final right) => evaluate(left) + evaluate(right),
  Mul(:final left, :final right) => evaluate(left) * evaluate(right),
  Neg(:final operand) => -evaluate(operand),
};

/// [expr] as text with the fewest parentheses:
///
/// - `Add` is `left + right`, `Mul` is `left * right`, `Neg` is `-operand`;
/// - an `Add` inside a `Mul` is wrapped in parentheses: `(1 + 2) * 3`;
/// - the operand of `Neg` is wrapped when it is an `Add` or a `Mul`:
///   `-(2 * 3)`, but `-5` and `--5`.
String show(Expr expr) => switch (expr) {
  Num(:final value) => '$value',
  Add(:final left, :final right) => '${show(left)} + ${show(right)}',
  Mul(:final left, :final right) => '${_factor(left)} * ${_factor(right)}',
  Neg(operand: final o && (Add() || Mul())) => '-(${show(o)})',
  Neg(:final operand) => '-${show(operand)}',
};

String _factor(Expr e) => e is Add ? '(${show(e)})' : show(e);

/// [expr] simplified bottom-up: children first, then these rules, until none
/// applies at the top:
///
/// - `Num a + Num b` → `Num(a + b)`, `Num a * Num b` → `Num(a * b)`;
/// - `x + 0` and `0 + x` → `x`;
/// - `x * 1` and `1 * x` → `x`;
/// - `x * 0` and `0 * x` → `Num(0)`;
/// - `-Num(a)` → `Num(-a)`, `--x` → `x`.
Expr simplify(Expr expr) => switch (expr) {
  Num() => expr,
  Add(:final left, :final right) => _rule(Add(simplify(left), simplify(right))),
  Mul(:final left, :final right) => _rule(Mul(simplify(left), simplify(right))),
  Neg(:final operand) => _rule(Neg(simplify(operand))),
};

// Children are already simple here; a rule's result is simple too, so one
// pass at the top is enough.
Expr _rule(Expr e) => switch (e) {
  Add(left: Num(value: final a), right: Num(value: final b)) => Num(a + b),
  Mul(left: Num(value: final a), right: Num(value: final b)) => Num(a * b),
  Add(left: final x, right: Num(value: 0)) ||
  Add(left: Num(value: 0), right: final x) => x,
  Mul(left: final x, right: Num(value: 1)) ||
  Mul(left: Num(value: 1), right: final x) => x,
  Mul(right: Num(value: 0)) || Mul(left: Num(value: 0)) => const Num(0),
  Neg(operand: Num(:final value)) => Num(-value),
  Neg(operand: Neg(:final operand)) => operand,
  _ => e,
};
