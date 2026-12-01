// Exercise 2: predict, then check. Read the code below without running it, write what each
// entry of `actual()` holds into `expected()`, and only then run the tests. Do not change
// anything above the line with the answers.

class Base {
  String who() => 'base';
  String hello() => 'hello from ${who()}';
  String get tag => 'B';
}

class Derived extends Base {
  @override
  String who() => 'derived';

  @override
  String get tag => 'D';

  String superWho() => super.who();
}

class EqualsOnly {
  final int value;
  EqualsOnly(this.value);

  // hashCode is deliberately not overridden, which the lint `hash_and_equals` flags.
  @override
  // ignore: hash_and_equals
  bool operator ==(Object other) => other is EqualsOnly && other.value == value;
}

class Point {
  final int x;
  const Point(this.x);

  @override
  bool operator ==(Object other) => other is Point && other.x == x;

  @override
  int get hashCode => x.hashCode;
}

class NamedPoint extends Point {
  final String name;
  const NamedPoint(super.x, this.name);

  @override
  bool operator ==(Object other) =>
      other is NamedPoint && other.x == x && other.name == name;

  @override
  int get hashCode => Object.hash(x, name);
}

class Food {}

class Fish extends Food {}

class Animal {
  String eat(Food food) => 'animal eats';
}

class Cat extends Animal {
  @override
  String eat(covariant Fish food) => 'cat eats fish';
}

String _attempt(String Function() body) {
  try {
    return body();
  } on TypeError {
    return 'TypeError';
  }
}

/// Seven results, each turned into a string.
List<String> actual() {
  final Base b = Derived();
  const p = Point(1);
  const n = NamedPoint(1, 'a');
  final Animal a = Cat();
  return [
    b.hello(),
    b.tag,
    Derived().superWho(),
    '${EqualsOnly(1) == EqualsOnly(1)}',
    '${{EqualsOnly(1), EqualsOnly(1)}.length}',
    '${p == n} ${n == p}',
    _attempt(() => a.eat(Food())),
  ];
}

// ---- your answers ----

/// Exercise 2: the list [actual] returns.
List<String> expected() {
  throw UnimplementedError('lesson 09, exercise 2');
}
