// Exercise 2: predict, then check. Read the code below without running it, write what each
// entry of `actual()` holds into `expected()`, and only then run the tests. Do not change
// anything above the line with the answers.

class Widget {
  String build() => 'Widget';
}

mixin Padding on Widget {
  @override
  String build() => 'Padding(${super.build()})';
}

mixin Border on Widget {
  @override
  String build() => 'Border(${super.build()})';
}

class Card extends Widget with Padding, Border {}

class Tile extends Widget with Border, Padding {
  @override
  String build() => 'Tile(${super.build()})';
}

mixin Greeting {
  String greet() => 'mixin';
}

class Host with Greeting {
  @override
  String greet() => 'class';
}

class Animal {}

class Dog extends Animal {}

extension on Animal {
  String get kind => 'animal';
}

extension on Dog {
  String get kind => 'dog';
}

class Robot {
  String describe() => 'Robot.describe';
}

extension RobotX on Robot {
  String describe() => 'RobotX.describe';
}

extension Shout on String {
  String shout() => '${toUpperCase()}!';
}

/// Nine results, each turned into a string.
List<String> actual() {
  final Animal animal = Dog();
  final Widget card = Card();
  final dynamic text = 'hi';
  String viaDynamic;
  try {
    viaDynamic = text.shout() as String;
  } on NoSuchMethodError {
    viaDynamic = 'NoSuchMethodError';
  }
  return [
    Card().build(),
    Tile().build(),
    Host().greet(),
    '${card is Padding} ${card is Border}',
    animal.kind,
    Dog().kind,
    Robot().describe(),
    RobotX(Robot()).describe(),
    viaDynamic,
  ];
}

// ---- your answers ----

/// Exercise 2: the list [actual] returns.
List<String> expected() => [
  // Card is Widget, then Padding on top, then Border on top: the last mixin is outermost.
  'Border(Padding(Widget))',
  // The class's own body sits above all of its mixins.
  'Tile(Padding(Border(Widget)))',
  // A class member overrides the mixin's.
  'class',
  // Every mixin is a supertype of the class.
  'true true',
  // Extensions are chosen by the static type: Animal.
  'animal',
  // Static type Dog: the more specific extension wins.
  'dog',
  // A real member always wins over an extension member.
  'Robot.describe',
  // An explicit extension override calls the extension.
  'RobotX.describe',
  // dynamic has no static type to pick an extension by.
  'NoSuchMethodError',
];
