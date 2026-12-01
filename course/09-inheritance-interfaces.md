# 09. Успадкування та інтерфейси

> **Після уроку ти зможеш:**
> - успадковувати клас через `extends`, перевизначати методи, getter'и та поля, викликати
>   реалізацію батьківського класу через `super`;
> - пояснити, чому в Dart немає ключового слова `interface` для звичайних класів, і
>   реалізувати будь-який клас через `implements`;
> - проєктувати абстрактні класи з абстрактними та готовими методами;
> - правильно перевизначати `==` і `hashCode` та пояснити, що зламається, якщо забути одне
>   з них;
> - обрати між успадкуванням і композицією та пояснити, чим небезпечний крихкий базовий клас.
>
> **Треба знати:** урок 08 (класи, конструктори, `@override` у `toString`), урок 06
> (`Set`, `Map`).

## Навіщо це

У PHP є `extends` (один батьківський клас), `implements` (скільки завгодно інтерфейсів,
оголошених словом `interface`), `abstract class` і трейти. У TypeScript — `extends`,
`implements` і структурна типізація: об'єкт підходить під інтерфейс, якщо в нього є потрібні
поля, навіть без `implements`.

У Dart:

- `extends` — як у PHP: один суперклас, успадковується реалізація;
- **окремого `interface` для звичайного коду немає**: *кожен* клас автоматично оголошує
  інтерфейс зі своїх публічних членів, і будь-який клас можна `implements`;
- типізація **номінальна**, як у PHP, а не структурна, як у TS: об'єкт підходить під тип,
  лише якщо клас явно оголосив `extends`/`implements`/`with`;
- перевизначення перевіряє компілятор, зокрема типи параметрів, і в цього правила є
  свідома лазівка — `covariant`;
- `==` перевизначається як оператор, і разом з ним обов'язково має змінюватися `hashCode` — інакше `Set`
  і `Map` мовчки ламаються.

Успадкування в Dart влаштоване просто; складність — у тому, *коли* його використовувати. Друга
половина уроку — про це.

## `extends`: успадкування реалізації

```dart
class Animal {
  final String name;
  Animal(this.name);

  String speak() => '...';
  String describe() => '$name says ${speak()}';
}

class Dog extends Animal {
  Dog(super.name);

  @override
  String speak() => 'Woof';
}

class Puppy extends Dog {
  Puppy(super.name);

  @override
  String speak() => '${super.speak()}!';
}

void main() {
  final List<Animal> animals = [Animal('Generic'), Dog('Rex'), Puppy('Bit')];
  for (final a in animals) {
    print(a.describe());
  }
  Animal a = Puppy('Bit');
  print(a.runtimeType);
  print(a is Dog);
}
```

```
Generic says ...
Rex says Woof
Bit says Woof!
Puppy
true
```

Що тут важливо:

- **Методи завжди віртуальні.** `describe()` написаний в `Animal`, але викликає `speak()` того
  класу, яким об'єкт *є* (runtime type), а не того, в якому написано код. У Dart
  немає `virtual`/`final` у методів, як у C#: будь-який метод екземпляра можна перевизначити.
- **`super.speak()`** викликає реалізацію батьківського класу напряму, в обхід диспетчеризації. Це
  звичайний виклик у будь-якому місці методу, не обов'язково першим рядком.
- **Конструктори не успадковуються.** `Dog` мусить оголосити свій конструктор і передати `name`
  батьківському класу. Без нього:

  ```
  error - The superclass 'Animal' doesn't have a zero argument constructor. Try declaring a
  zero argument constructor in 'Animal', or declaring a constructor in Dog that explicitly
  invokes a constructor in 'Animal'. - no_default_super_constructor
  ```

- **Статичний тип і тип об'єкта — різні речі.** У змінної `a` статичний тип
  `Animal` (що дозволяє компілятор), runtime type `Puppy` (що виконається).

> 🔁 **У PHP:** те саме, тільки `parent::speak()` замість `super.speak()`, а конструктор
> батьківського класу успадковується, якщо не оголошено свій. **У TS:** теж схоже, але в TS
> `class Dog extends Animal {}` без конструктора успадковує конструктор батьківського класу — у Dart ні.

### `@override`

`@override` — анотація, не ключове слово: код без неї теж скомпілюється. Але вона каже
аналізатору «я перевизначаю», і він перевірить:

```dart
class Dog extends Animal {
  @override
  String speek() => 'Woof'; // typo
}
```

```
warning - The method doesn't override an inherited method. Try updating this class to match
the superclass, or removing the override annotation. - override_on_non_overriding_member
```

Без анотації одрук тихо створив би новий метод, а `describe()` і далі викликав би
батьківський `speak()`. Зворотну перевірку робить lint `annotate_overrides` з рекомендованого
набору (`package:lints/recommended.yaml`): `The member 'fly' overrides an inherited member but
isn't annotated with '@override'.` Пиши `@override` завжди.

### Getter'и та поля теж перевизначаються

Поле — це getter (і setter), тому поле можна перевизначити getter'ом і навпаки:

```dart
class Shape {
  String get name => 'shape';
  double area = 0;
}

class Square extends Shape {
  final double side;
  Square(this.side);

  @override
  String name = 'square';

  @override
  double get area => side * side;

  @override
  set area(double value) => throw UnsupportedError('area is derived from side');
}

void main() {
  final Shape s = Square(3);
  print('${s.name} ${s.area}');
  try {
    s.area = 1;
  } catch (e) {
    print(e);
  }
}
```

```
square 9.0
Unsupported operation: area is derived from side
```

Для коду, що викликає, `s.name` і `s.area` — однакові звернення, байдуже, поле там чи
обчислення. Це прямий наслідок уроку 08: доступ до поля — завжди виклик getter'а.

> ⚠️ **Нюанс.** Поле батьківського класу не зникає, коли його перевизначають: `double area = 0` з
> `Shape` і далі займає місце в кожному `Square`, просто дістатися до нього можна лише через
> `super.area`. Якщо перевизначити поле *полем*, в об'єкті буде два сховища з одним
> іменем, і код батьківського класу через `super` побачить старе. Це майже ніколи не потрібно; lint
> `overridden_fields` з суворіших наборів таке ловить.

### Правила перевизначення: що можна змінювати

Компілятор перевіряє, що перевизначення **сумісне**: скрізь, де чекають батьківський клас, можна
підставити нащадка. Звідси правила:

- тип результату можна **звузити** (батьківський клас повертає `Object`, нащадок — `String`): хто
  чекав `Object`, отримає `String` і не помітить;
- тип параметра можна **розширити** (батьківський клас приймає `int`, нащадок — `num`): хто
  передає `int`, як і раніше влучає;
- тип параметра **звузити не можна**:

```dart
class Animal {
  void feed(num grams) {}
  Object get id => 'x';
}

class Cat extends Animal {
  @override
  void feed(int grams) {}      // error
  @override
  String get id => 'cat';      // ok: narrower return type
}
```

```
error - 'Cat.feed' ('void Function(int)') isn't a valid override of 'Animal.feed'
('void Function(num)'). - invalid_override
```

Чому: код `Animal a = Cat(); a.feed(2.5);` за типами коректний, а `Cat.feed` отримав би
`double` замість `int`. Компілятор не дає написати те, що порушить типи.

### `covariant`: свідоме звуження параметра

Іноді звуження — саме те, що задумано: кіт їсть рибу, а не будь-яку їжу.

```dart
class Food {}
class Fish extends Food {}
class Grass extends Food {}

class Animal {
  void eat(Food food) => print('$runtimeType eats ${food.runtimeType}');
}

class Cat extends Animal {
  @override
  void eat(covariant Fish food) => print('Cat eats fish');
}

void main() {
  Cat().eat(Fish());
  Animal a = Cat();
  a.eat(Fish());
  a.eat(Grass());
}
```

```
Cat eats fish
Cat eats fish
Unhandled exception:
type 'Grass' is not a subtype of type 'Fish' of 'food'
```

`covariant` каже: «я знаю, що звужую; перевір тип під час виконання». Статично
`a.eat(Grass())` дозволений (тип `a` — `Animal`), тому перевірка переходить у рантайм і кидає
`TypeError`. Це компроміс: зручність моделювання ціною перевірки під час виклику.

Ти вже зустрічав covariant неявно: параметри методів дженерик-класів коваріантні
автоматично. `List<int>` — підтип `List<Object>`, тому `(<int>[] as List<Object>).add('x')`
компілюється і падає в рантаймі з `type 'String' is not a subtype of type 'int' of
'value'` (урок 13). У Flutter `covariant` трапляється в
`updateRenderObject(BuildContext context, covariant RenderFoo renderObject)`.

## Кожен клас — неявний інтерфейс

У Dart немає ключового слова `interface` для оголошення «чистого» контракту (модифікатор
`interface class` — інше, урок 11). Натомість: **будь-який клас оголошує інтерфейс**,
що складається з його публічних методів, getter'ів і setter'ів (зокрема неявних у полів), і будь-який
клас можна реалізувати через `implements`:

```dart
class Animal {
  final String name;
  Animal(this.name);
  String speak() => '...';
  void feed(num grams) {}
  Object get id => name;
}

class Robot implements Animal {
  @override
  String speak() => 'beep';
}
```

```
error - Missing concrete implementations of 'Animal.feed', 'getter Animal.id', and 'getter
Animal.name'. Try implementing the missing methods, or make the class abstract.
```

`implements` бере **лише контракт**, жодної реалізації: кожен член треба написати
наново, зокрема `name` (поле в інтерфейсі — це getter). Конструктори до інтерфейсу не входять.

Навіщо так: у Java/PHP часто є пара `interface UserRepository` + `class
DbUserRepository`, і інтерфейс пишуть заздалегідь «про всяк випадок» — заради тестів. У Dart
можна взяти будь-який готовий клас і підмінити його в тесті, нічого не плануючи заздалегідь:

```dart
class HttpClient {
  Future<String> get(String url) async { /* real network */ return ''; }
}

class FakeHttpClient implements HttpClient {
  @override
  Future<String> get(String url) async => '{"ok": true}';
}
```

Так працюють mock-бібліотеки (`mocktail`, `mockito`).

Клас може `extends` одного батьківського класу та `implements` скільки завгодно:

```dart
abstract class Flyer {
  String fly();
}

abstract class Swimmer {
  String swim() => 'swims';
}

class Animal {
  String describe() => 'animal';
}

class Duck extends Animal implements Flyer, Swimmer {
  @override
  String fly() => 'flies';
  @override
  String swim() => 'paddles';
  @override
  String describe() => '${super.describe()}: ${fly()}, ${swim()}';
}

void main() {
  final d = Duck();
  print(d.describe());
  Swimmer s = d;
  print(s.swim());
}
```

```
animal: flies, paddles
paddles
```

У `Swimmer.swim` є тіло, але `Duck` однаково мусить написати свій `swim`: `implements` не
успадковує реалізацію. Якщо потрібні і реалізація, і множинність — це mixins (урок 10).

> 🔁 **У TS:** структурна типізація — об'єкт `{ swim() {} }` підходить під `Swimmer` без
> оголошення. У Dart ні: `Duck` підходить під `Swimmer` лише тому, що написав
> `implements Swimmer`. Плюс: перейменування методу в інтерфейсі одразу підсвічує всі
> реалізації; випадкових збігів немає. **У PHP:** номінально, як у Dart, але `implements`
> можливий лише для `interface`, а не для класу.

> ⚠️ **Нюанс.** Приватні члени (`_x`) входять до інтерфейсу класу, але лише для своєї
> бібліотеки. Якщо реалізувати клас з *іншої* бібліотеки, його `_`-членів у тебе не буде — і
> код тієї бібліотеки, який викличе `_x` на твоєму об'єкті, впаде з `NoSuchMethodError`.
> Саме цю діру закривають модифікатори `base` і `final` (урок 11).

## Абстрактні класи

`abstract class` не можна створити напряму, і в ньому можна оголосити **абстрактні члени** —
без тіла:

```dart
abstract class Shape {
  double get area;        // abstract getter
  String get name;        // abstract getter

  String describe() => '$name: ${area.toStringAsFixed(2)}'; // implemented method
}

void main() {
  Shape();
}
```

```
error - Abstract classes can't be instantiated. Try creating an instance of a concrete
subtype. - instantiate_abstract_class
```

Відмінність від «просто інтерфейсу»: абстрактний клас може нести **спільну реалізацію** (тут
`describe`), поля та конструктори для нащадків. Це патерн **template method**: базовий
клас задає алгоритм (`describe`), нащадки заповнюють кроки (`area`, `name`).

Абстрактний член пишеться без слова `abstract` перед ним: метод без тіла в абстрактному класі і є
абстрактним. У неабстрактному класі метод без тіла — помилка. Нащадок через `extends`
мусить реалізувати всі абстрактні члени, інакше сам має бути `abstract`
(`Missing concrete implementations of ...`).

Що обрати, `abstract class` чи звичайний клас як інтерфейс?

- Чистий контракт без реалізації — `abstract class` лише з абстрактними членами (у Dart 3
  ще точніше: `abstract interface class`, урок 11).
- Контракт плюс спільна логіка для нащадків — `abstract class`.
- Готова корисна реалізація, яку *іноді* підмінюють у тестах — звичайний клас; його
  неявного інтерфейсу достатньо.

> 🔁 **У PHP:** `abstract class` і `abstract function` — те саме. У PHP
> `abstract protected function` буває захищеною; у Dart `protected` немає (урок 08).

## `Object`: корінь ієрархії

Кожен клас без `extends` успадковує `Object`. Звідти в будь-якого об'єкта п'ять членів:
`==`, `hashCode`, `toString()`, `noSuchMethod()` і `runtimeType`. Перші чотири
перевизначають; `runtimeType` перевизначати не варто (він для налагодження, не для логіки).

`null` — не `Object`: тип `Object` не включає `null`, а `Object?` включає (урок 04).

## Контракт `==` і `hashCode`

За замовчуванням `==` — це `identical`: рівні лише посилання на той самий об'єкт. Для класів-значень
(точки, гроші, ідентифікатори) потрібна рівність за полями:

```dart
class NoEq {
  final int x;
  final int y;
  NoEq(this.x, this.y);
}

class Point {
  final int x;
  final int y;
  const Point(this.x, this.y);

  @override
  bool operator ==(Object other) =>
      other is Point && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);
}

class EqOnly {
  final int x;
  EqOnly(this.x);
  @override
  bool operator ==(Object other) => other is EqOnly && other.x == x;
}

void main() {
  print(NoEq(1, 2) == NoEq(1, 2));
  print({NoEq(1, 2), NoEq(1, 2)}.length);
  print(Point(1, 2) == Point(1, 2));
  print({Point(1, 2), Point(1, 2)}.length);
  print({Point(1, 2): 'a'}[Point(1, 2)]);
  print([Point(1, 2)].contains(Point(1, 2)));
  print(EqOnly(1) == EqOnly(1));
  print({EqOnly(1), EqOnly(1)}.length);
  print({EqOnly(1)}.contains(EqOnly(1)));
}
```

```
false
2
true
1
a
true
true
2
false
```

Останні три рядки — головна пастка. `EqOnly(1) == EqOnly(1)` — `true`, але множина
містить два «рівні» елементи й не знаходить третій. Причина в тому, як влаштовані `Set` і `Map`
(хеш-таблиці):

1. за `hashCode` обирається кошик (bucket);
2. лише всередині кошика елементи порівнюються через `==`.

У `EqOnly` `hashCode` успадкований від `Object` — у кожного об'єкта він свій. Два рівні об'єкти
потрапляють у різні кошики, і `==` навіть не викликається. `List.contains` перебирає все через
`==`, тому там усе «працює» — і баг не видно, доки об'єкт не потрапить у `Set` або не стане
ключем `Map`.

**Контракт:**

1. якщо `a == b`, то `a.hashCode == b.hashCode` (зворотне не вимагається: колізії допустимі);
2. `==` рефлексивне (`a == a`), симетричне (`a == b` ⇔ `b == a`), транзитивне;
3. `hashCode` не змінюється, поки об'єкт лежить у `Set`/`Map` — тому поля, які беруть участь у
   рівності, мають бути `final`.

Аналізатор допомагає: lint `hash_and_equals` з рекомендованого набору —
`Missing a corresponding override of 'hashCode'. Try overriding 'hashCode' or removing '=='.`

Як писати:

- параметр `==` — `Object other` (не `Point other`: це було б звуження параметра, див.
  вище);
- `other is Point &&` — перевірка типу, після якої `other` просувається (promotion) до
  `Point`;
- `hashCode` — `Object.hash(a, b, ...)` для полів, `Object.hashAll(list)` для колекції.
  Комбінувати вручну (`x ^ y`) не треба: у `x ^ y` усі точки на діагоналі дають `0`.

> ⚠️ **Нюанс.** `null` не потрапляє у твій `==`: вираз `a == b` у Dart спочатку сам перевіряє
> `null` (`null == null` — `true`, `x == null` — `false` без виклику `x.==`). Тому
> параметр — `Object`, а не `Object?`.

### Симетрія та успадкування

```dart
class ColorPoint extends Point {
  final String color;
  const ColorPoint(super.x, super.y, this.color);

  @override
  bool operator ==(Object other) =>
      other is ColorPoint && super == other && other.color == color;

  @override
  int get hashCode => Object.hash(super.hashCode, color);
}

void main() {
  const p = Point(1, 2);
  const c = ColorPoint(1, 2, 'red');
  print(p == c);
  print(c == p);
}
```

```
true
false
```

`Point.==` питає «ти `Point`?» — `ColorPoint` теж `Point`, рівні. `ColorPoint.==`
питає «ти `ColorPoint`?» — ні. Симетрію порушено, і `Set` з такими об'єктами поводиться
залежно від порядку вставлення. Варіанти:

- порівнювати точний тип: `other.runtimeType == runtimeType && other is Point && ...` —
  об'єкти різних класів ніколи не рівні;
- заборонити успадкування класу-значення (`final class`, урок 11) — найчистіший шлях;
- не успадковувати значення взагалі: `ColorPoint` *містить* `Point` (композиція, нижче).

Писати `==`/`hashCode` вручну втомливо й небезпечно; в уроці 15 — записи (records), у
яких рівність за значенням вбудована, і генератори коду.

> 🔁 **У PHP:** `==` порівнює об'єкти за полями автоматично, `===` — за посиланням; для
> масивів-ключів є `SplObjectStorage`. **У JS/TS:** `===` завжди за посиланням, і
> перевизначити його не можна; `Set` і `Map` шукають за посиланням. Dart ближчий до Java/Python: рівність
> визначає клас.

## `noSuchMethod`

Коли викликається член, якого в об'єкта немає, Dart викликає `noSuchMethod(Invocation)`.
Статично такий виклик можливий лише через `dynamic`:

```dart
class Plain {}

void main() {
  dynamic p = Plain();
  p.fly(1);
}
```

```
NoSuchMethodError: Class 'Plain' has no instance method 'fly'.
Receiver: Instance of 'Plain'
Tried calling: fly(1)
```

Його можна перевизначити. Тоді клас, що оголосив `implements`, може не реалізовувати
члени — відсутні підуть у `noSuchMethod`:

```dart
abstract class Greeter {
  String greet(String name);
  int get calls;
}

class Recorder implements Greeter {
  final List<String> log = [];

  @override
  dynamic noSuchMethod(Invocation invocation) {
    log.add('${invocation.memberName} ${invocation.positionalArguments}');
    return invocation.isGetter ? 0 : 'recorded';
  }
}

void main() {
  final Greeter g = Recorder();
  print(g.greet('Ann'));
  print(g.calls);
  print((g as Recorder).log);
}
```

```
recorded
0
[Symbol("greet") [Ann], Symbol("calls") []]
```

Це механізм mock-бібліотек: `class MockApi extends Mock implements Api {}` — у `Mock` свій
`noSuchMethod`, який записує виклики й повертає налаштовані відповіді. У прикладному
коді `noSuchMethod` майже не потрібен: він вимикає перевірки компілятора, а в AOT-збірці
(Flutter) рефлексії немає, і магії «як `__call` у PHP» на ньому не побудуєш.

> 🔁 **У PHP:** `__call` і `__get` — схожа ідея, але в PHP на ній будують звичайний код
> (фасади Laravel, ActiveRecord). У Dart так не роблять: типи перевіряються статично, а
> `noSuchMethod` — інструмент для тестів і проксі.

## Композиція замість успадкування

`extends` пов'язує нащадка з **реалізацією** батьківського класу, а не лише з його контрактом.
Класичний приклад — крихкий базовий клас:

```dart
class Inventory {
  final List<String> _items = [];

  void add(String item) => _items.add(item);

  void addAll(Iterable<String> items) {
    for (final item in items) {
      add(item);
    }
  }

  int get length => _items.length;
}

class CountingInventory extends Inventory {
  int added = 0;

  @override
  void add(String item) {
    added++;
    super.add(item);
  }

  @override
  void addAll(Iterable<String> items) {
    added += items.length;
    super.addAll(items);
  }
}

class AuditedInventory {
  final Inventory _inner;
  int added = 0;
  AuditedInventory(this._inner);

  void add(String item) {
    added++;
    _inner.add(item);
  }

  void addAll(Iterable<String> items) {
    final list = items.toList();
    added += list.length;
    _inner.addAll(list);
  }

  int get length => _inner.length;
}

void main() {
  final c = CountingInventory()..addAll(['a', 'b', 'c']);
  print('extends: added=${c.added}, length=${c.length}');
  final a = AuditedInventory(Inventory())..addAll(['a', 'b', 'c']);
  print('composition: added=${a.added}, length=${a.length}');
}
```

```
extends: added=6, length=3
composition: added=3, length=3
```

`CountingInventory` нарахував 6: `addAll` додав 3, потім `super.addAll` викликав `add` (уже
перевизначений!) ще тричі. Щоб написати правильного нащадка, треба знати, що
`addAll` всередині викликає `add` — деталь реалізації, якої немає в сигнатурі. А якщо наступна
версія `Inventory` перестане так робити, «виправлений» нащадок зламається в інший бік.

**Композиція** — тримати об'єкт у полі й делегувати йому — залежить лише від публічного
контракту. Щоб обгортку можна було передати туди, де чекають `Inventory`, додай
`implements Inventory`: інтерфейс без реалізації. Це патерн декоратор.

Коли `extends` доречний:

- відношення «є» справжнє, і батьківський клас **спроєктований для успадкування**
  (задокументовано, які методи перевизначати і що вони викликають): `StatelessWidget`,
  `State<T>`, `CustomPainter` у Flutter;
- потрібна спільна реалізація в ієрархії, яку ти повністю контролюєш (свій `sealed`-набір
  класів, урок 11).

Коли композиція:

- треба додати поведінку до чужого класу (логування, кеш, підрахунок);
- потрібна поведінка з кількох джерел (mixin — теж варіант, урок 10);
- ти не контролюєш базовий клас.

> 🔁 **У Vue:** composables замість mixins — той самий зсув. Mixins у Vue 2 зливали стан
> з кількох місць неявно; Vue 3 перейшов до явного виклику функцій, які повертають потрібне.
> Flutter побудований на композиції: `Container` — не нащадок `Padding` і `DecoratedBox`, а
> віджет, який їх *містить*.

## Як це влаштовано всередині

**Таблиця методів.** У кожного класу є таблиця реалізацій його членів (vtable або її
аналог). Нащадок копіює таблицю батьківського класу й замінює перевизначені рядки. Виклик
`a.speak()` — знайти клас об'єкта, взяти рядок `speak`, викликати. Тому `describe()` з
`Animal` потрапляє в `Dog.speak`: пошук іде за об'єктом, а не за місцем коду. `super.speak()` —
прямий виклик рядка батьківського класу, без пошуку. AOT-компілятор, якщо бачить, що в методу немає
перевизначень у всій програмі (він бачить програму цілком), замінює віртуальний виклик
прямим і може його вбудувати.

**Інтерфейс — це тип, а не код.** `implements` додає клас до списку підтипів: перевірки
`is`, присвоєння та виклики на статичному типі розв'язує компілятор, а таблиця
методів будується лише з того, що клас сам написав або успадкував через `extends`/`with`.

**Номінальна підтипізація.** `A` — підтип `B`, якщо `B` є серед суперкласів,
інтерфейсів або mixin'ів `A` (транзитивно). Збіг членів нічого не означає. Це робить
перевірку `is` швидкою (порівняння за таблицею підтипів, а не перебір членів) і захищає від
випадкового збігу імен.

**Чому параметри не можна звужувати.** Підстановка: скрізь, де чекають `Animal`, можна підставити
`Cat`. Компілятор перевіряє виклики за статичним типом (`Animal.feed(num)`), отже,
реалізація мусить прийняти все, що приймає батьківський клас. `covariant` (і дженерики) — місце,
де Dart обирає зручність і переносить перевірку в рантайм; тому там можливий `TypeError`
без жодного `as` у коді.

**Хеш-таблиці.** `Set` і `Map` за замовчуванням — `LinkedHashSet`/`LinkedHashMap`: хеш-таблиця
плюс порядок вставлення. Пошук: `hashCode` → кошик → `==` по елементах кошика. Зламаний
`hashCode` не кидає помилку — елемент просто «не знаходиться».

## Типові помилки

**1. Перевизначити `==` без `hashCode`.**

```dart
class Tag {
  final String name;
  Tag(this.name);
  @override
  bool operator ==(Object other) => other is Tag && other.name == name;
}
```

`{Tag('a'), Tag('a')}.length` — `2`, `map[Tag('a')]` — `null`. Lint: `Missing a
corresponding override of 'hashCode'`. Виправлення: `int get hashCode => name.hashCode;`.

**2. Параметр `==` не того типу.**

```dart
@override
bool operator ==(Tag other) => other.name == name;
```

Це звуження параметра: `'Tag.==' ('bool Function(Tag)') isn't a valid override of
'Object.==' ('bool Function(Object)')`. Параметр завжди `Object other`, тип перевіряється через
`is`.

**3. Змінні поля в рівності.**

```dart
class Key {
  String id;
  Key(this.id);
  @override
  bool operator ==(Object other) => other is Key && other.id == id;
  @override
  int get hashCode => id.hashCode;
}
final k = Key('a');
final set = {k};
k.id = 'b';
print(set.contains(k)); // false: the object sits in the bucket of its old hash
```

Поля, від яких залежить `hashCode`, роби `final`.

**4. Одрук в імені перевизначуваного методу без `@override`.** Метод тихо стає
новим, батьківська реалізація й далі працює. З `@override` аналізатор каже
`The method doesn't override an inherited method`.

**5. Успадкування заради одного методу.** `class UserList extends ListBase<User>` заради
`findById` — тягне весь контракт `List` і його реалізацію. Вистачить функції, extension-методу
(урок 10) або класу, який *містить* список.

**6. Чекати, що `implements` дасть реалізацію.** `class Duck implements Swimmer` не отримує
тіло `swim` від `Swimmer` — його треба написати. Потрібна реалізація — `extends` або mixin.

## Контрольні запитання

1. Чому `describe()`, написаний в `Animal`, викликає `speak()` з `Dog`? Що зміниться,
   якщо в `describe()` написати `super.speak()`… чи можна це взагалі в `Animal`?
2. Чим `implements` відрізняється від `extends`? Що відбувається з полями класу, який
   реалізують через `implements`?
3. Чому в Dart немає окремого ключового слова для звичайного інтерфейсу, і яку проблему
   з Java/PHP-проєктів це знімає?
4. Знайди помилку й поясни, що станеться:

   ```dart
   class Base { void handle(num value) {} }
   class Child extends Base { @override void handle(int value) {} }
   ```

   Як зробити те саме навмисно і що тоді буде при неправильному виклику?
5. Що надрукує код і чому?

   ```dart
   class Id {
     final int v;
     Id(this.v);
     @override
     bool operator ==(Object o) => o is Id && o.v == v;
   }
   void main() {
     print(Id(1) == Id(1));
     print([Id(1)].contains(Id(1)));
     print({Id(1)}.contains(Id(1)));
   }
   ```

6. Сформулюй контракт `==`/`hashCode`. Чому допустимо, що в нерівних об'єктів однаковий
   `hashCode`, а зворотне — ні?
7. Чому параметр `operator ==` — `Object`, а не `Object?`?
8. `Point(1, 2) == ColorPoint(1, 2, 'red')` дає `true`, а навпаки — `false`. Чим це
   небезпечно і які є три способи це виправити?
9. Чи успадковуються конструктори? Що треба написати в нащадку, якщо в батьківського класу лише
   конструктор `Base(this.name)`?
10. Коли клас, що оголосив `implements Api`, може не реалізовувати методи `Api`? Де це
    застосовують?
11. Поясни на прикладі `CountingInventory`, що таке крихкий базовий клас. Чому
    композиція від цього захищена?
12. Обери й обґрунтуй: тобі потрібен `CachedUserRepository`, який кешує відповіді
    `UserRepository` (клас із чужого пакета). `extends UserRepository` чи обгортка з
    `implements UserRepository`?
13. Абстрактний клас чи звичайний клас у ролі інтерфейсу — коли що?
14. Чи можна перевизначити поле getter'ом? А getter полем? Що побачить код, що викликає?

## Вправи

Заготовки — у `exercises/lib/lesson_09/`, тести — `exercises/test/lesson_09_test.dart`.

### 1. ★ Фігури — `shapes.dart`

Абстрактний `Shape` з абстрактними `name`, `area`, `perimeter` і готовим `describe()`;
`Circle`, `Rectangle`, `Square extends Rectangle` (у квадрата перевизначене лише ім'я);
статичний `Shape.totalArea`.

```bash
dart test test/lesson_09_test.dart --name "exercise 1"
```

Підказки: `describe` пишеться один раз у `Shape` на абстрактних getter'ах (розділ
«Абстрактні класи»); для `Square` подумай, що вже правильно успадковано від `Rectangle`;
`fold` з уроку 06.

### 2. ★ Передбач — `predict.dart`

Сім виразів про диспетчеризацію, `super`, рівність і `covariant`. Впиши відповіді в
`expected()`, не запускаючи код.

```bash
dart test test/lesson_09_test.dart --name "exercise 2"
```

Підказки: розділи «`extends`», «Контракт `==` і `hashCode`», «Симетрія та успадкування»,
«`covariant`».

### 3. ★★ Гроші як значення — `money.dart`

`==` і `hashCode` за сумою та валютою, `implements Comparable<Money>` (тоді `list.sort()`
працює без компаратора), `operator +`, відмова змішувати валюти, `toString` вигляду `-0.05 USD`.

```bash
dart test test/lesson_09_test.dart --name "exercise 3"
```

Підказки: `Comparable` — звичайний абстрактний клас SDK, і `implements` його — приклад
неявного інтерфейсу; `Object.hash`; для `toString` розділи `abs()` на `~/ 100` і `% 100`.

### 4. ★★ Логери — `loggers.dart`

Дано звичайний клас `Logger`. Напиши `MemoryLogger`, `PrefixedLogger` (обгортає будь-який
`Logger`) і `TeeLogger` (розсилає в кілька) через `implements`.

```bash
dart test test/lesson_09_test.dart --name "exercise 4"
```

Підказки: розділ «Кожен клас — неявний інтерфейс»; обгортки — це композиція: тримають
`Logger` і викликають його.

### 5. ★★★ Спроєктуй аудит — `audited_inventory.dart`

Дано `inventory.dart` (не змінюй його): `addAll` всередині викликає `add`, `removeWhere` — `remove`.
Напиши `AuditedInventory`, який обгортає *будь-який* `Inventory` і веде історію `+item` /
`-item` — рівно один запис на кожне справді додане чи видалене значення. Тести
перевіряють і обгортку над нащадком `Inventory`, у якого `addAll` уже *не* викликає `add`.

```bash
dart test test/lesson_09_test.dart --name "exercise 5"
```

Підказки:
- спершу подумки розв'яжи задачу через `extends` і подивися на розділ «Композиція замість
  успадкування»: чому так не вийде?
- від чого твій запис в історії не повинен залежати? Подумай, через які методи — свої чи
  обгорнутого об'єкта — проводити масові операції;
- `remove` повертає `bool` — скористайся цим.

## Далі

- [Extend a class](https://dart.dev/language/extend)
- [Implicit interfaces](https://dart.dev/language/classes#implicit-interfaces)
- [Abstract methods](https://dart.dev/language/methods#abstract-methods)
- [`Object.hash`](https://api.dart.dev/dart-core/Object/hash.html) і
  [`operator ==`](https://api.dart.dev/dart-core/Object/operator_equals.html)

Перед уроком 10 переконайся, що можеш:

- [ ] пояснити різницю між статичним типом змінної та runtime type об'єкта і який з
      них обирає метод;
- [ ] реалізувати будь-який клас через `implements` і сказати, що саме доведеться написати;
- [ ] написати `==` і `hashCode` за полями й пояснити, що зламається без `hashCode`;
- [ ] пояснити, чому параметр не можна звужувати і що робить `covariant`;
- [ ] обрати між `extends` і обгорткою та обґрунтувати вибір крихким базовим класом.
