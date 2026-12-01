# 08. Класи та конструктори

> **Після уроку ти зможеш:**
> - вибрати потрібний вид конструктора: звичайний (generative), іменований, переспрямувальний,
>   `const` або `factory` — і пояснити вибір;
> - передбачити порядок ініціалізації об'єкта: поля, initializer list, суперклас, тіла;
> - писати незмінні класи з `final`-полями та `const`-конструкторами, ліниві поля з
>   `late final`;
> - пояснити, чому приватність у Dart — на рівні бібліотеки (файлу), а не класу;
> - читати новий синтаксис primary constructors (Dart 3.13) поруч із класичним.
>
> **Треба знати:** уроки 02–05 (типи, null safety, функції), урок 07 (винятки та `assert`).

## Навіщо це

У PHP клас — це поля, методи й один `__construct`. Якщо треба створити об'єкт «з JSON» або
«з рядка», пишуть статичний метод `fromArray()`. У TypeScript те саме: один `constructor`,
решта — статичні фабрики. В обох мовах поле можна оголосити й забути
ініціалізувати: у PHP отримаєш `Error: must not be accessed before initialization`, у
TS — `undefined` (якщо не ввімкнено `strictPropertyInitialization`).

Dart влаштований водночас суворіше й багатше:

- **конструкторів може бути багато**, у кожного своє ім'я (`Point.origin()`,
  `Point.fromJson()`), а не один із перевантаженням: перевантаження в Dart немає взагалі;
- **null safety** вимагає, щоб кожне non-nullable поле отримало значення *до того*, як
  об'єкт стане доступним коду, — тому в конструкторів є окрема фаза, initializer list,
  де `this` ще не можна чіпати;
- **`const`-конструктори** дають змогу створювати об'єкти на етапі компіляції, і однакові
  константи — це той самий об'єкт у пам'яті. На цьому побудована продуктивність Flutter:
  `const Text('Hi')` не створюється заново під час кожного перебудування екрана;
- **`factory`-конструктор** виглядає як конструктор, але може повернути вже наявний об'єкт
  або об'єкт підкласу — те, що в PHP роблять статичним методом.

Цей урок — про те, як об'єкт з'являється на світ і що йому дозволено в кожен момент.

## Клас, поля, методи

```dart
class Point {
  double x;
  double y;

  Point(this.x, this.y);

  double squaredDistanceTo(Point other) {
    final dx = x - other.x;
    final dy = y - other.y;
    return dx * dx + dy * dy;
  }
}

void main() {
  final p = Point(1, 2);
  p.x = 10;
  print(p.x);
}
```

```
10.0
```

Що тут відбувається:

- `double x;` — поле екземпляра (instance variable). Для кожного поля Dart неявно створює
  **getter** `x`, а для не-`final` поля ще й **setter** `x=`. Ззовні `p.x` — це виклик
  getter'а, а не прямий доступ до пам'яті. Це важливо: поле пізніше можна замінити парою
  getter/setter, і код, що його викликає, не зміниться.
- `Point(this.x, this.y);` — конструктор з **initializing formals** (`this.x`): параметр одразу
  записується в поле. Це короткий запис для `Point(double x, double y) : x = x, y = y;`.
- `Point(1, 2)` — створення об'єкта. Ключове слово `new` у Dart 2+ необов'язкове і в
  сучасному коді не пишеться.
- Усередині методу `x` — це `this.x`. Писати `this.` треба лише за конфлікту імен.

> 🔁 **У PHP:** `public function __construct(public float $x, public float $y) {}` (constructor
> property promotion) — найближчий аналог `Point(this.x, this.y)`. Але в PHP поле без значення
> можна оголосити й не заповнити, а Dart такий клас не скомпілює (див. нижче).

> 🔁 **У TS:** `constructor(public x: number, public y: number) {}` — теж promotion. Різниця:
> у TS поля — це властивості JS-об'єкта, їх можна додати на льоту й видалити через `delete`. У
> Dart набір полів класу фіксований під час компіляції; об'єкт — не «мішок із властивостями».

### Non-nullable поле мусить отримати значення

```dart
class A {
  int x;
}
```

Це помилка компіляції:

```
error - Non-nullable instance field 'x' must be initialized. Try adding an initializer
expression, or a generative constructor that initializes it, or mark it 'late'.
```

Способів дати полю значення рівно чотири: ініціалізатор в оголошенні (`int x = 0;`), параметр
`this.x`, initializer list (`: x = 0`) або `late` (обіцянка «заповню пізніше»). Присвоєння в
*тілі* конструктора не рахується — на момент тіла об'єкт уже існує, і поле не може
побути `null` навіть на мить.

## Конструктори

### Generative-конструктор та initializer list

Звичайний конструктор називається **generative**: він створює новий екземпляр. У нього три частини:

```dart
class Rect {
  final double width;
  final double height;
  final double area;

  Rect(this.width, this.height)        // 1. parameters, this.x included
      : area = width * height,         // 2. initializer list
        assert(width >= 0) {           //    (asserts too)
    print('created $width x $height'); // 3. body
  }
}
```

**Initializer list** — частина після двокрапки. Там можна присвоювати поля, викликати `assert` і
(останнім пунктом) `super(...)` або `this(...)`. Там **не можна звертатися до `this`**: ні до
полів, ні до методів екземпляра. Праворуч від `=` доступні лише параметри, статичні члени й
глобальні функції.

```dart
class B {
  final int x;
  final int y;
  B(this.x) : y = x * 2;           // ok: x is the parameter here, not the field
  B.bad() : x = 1, y = twice();    // error
  int twice() => 2;
}
```

```
error - The instance member 'twice' can't be accessed in an initializer. Try replacing the
reference to the instance member with a different expression - implicit_this_reference_in_initializer
```

> ⚠️ **Нюанс.** У `B(this.x) : y = x * 2` праворуч стоїть **параметр** `x`, який `this.x`
> теж оголошує. Тому це працює. А в ініціалізаторі поля (`final int y = x * 2;`)
> жодного параметра немає — і це та сама помилка: `The instance member 'x' can't be accessed in an
> initializer`.

Чому така суворість? Поки виконується initializer list, частина `final`-полів ще не
заповнена. Якби метод міг прочитати `this`, він побачив би non-nullable поле без значення —
дірка в null safety. Dart закриває її на рівні граматики: до тіла конструктора `this`
недоступний узагалі.

`final`-поле не можна присвоїти в тілі:

```dart
class C {
  final int x;
  C(int x) {
    this.x = x;
  }
}
```

```
error - All final variables must be initialized, but 'x' isn't. Try adding an initializer for the field.
error - 'x' can't be used as a setter because it's final. Try finding a different setter, or making 'x' non-final.
```

### Порядок ініціалізації

Запусти й подивися на порядок:

```dart
String log(String s) {
  print(s);
  return s;
}

class Base {
  final String a = log('Base: field initializer');
  final String b;
  Base() : b = log('Base: initializer list') {
    log('Base: body');
  }
}

class Child extends Base {
  final String c = log('Child: field initializer');
  final String d;
  Child() : d = log('Child: initializer list'), super() {
    log('Child: body');
  }
}

void main() {
  Child();
}
```

```
Child: field initializer
Child: initializer list
Base: field initializer
Base: initializer list
Base: body
Child: body
```

Правило: спочатку **вся фаза ініціалізації** знизу вгору ієрархією — ініціалізатори полів
класу, його initializer list, потім те саме в суперкласу (і так до `Object`). Потім
**тіла** конструкторів згори вниз: спочатку `Base`, потім `Child`. На момент першого тіла
кожне поле кожного рівня вже заповнене, тому в тілі `this` безпечний.

Виклик `super(...)` в initializer list стоїть **останнім** (це вимога мови), а його
аргументи обчислюються разом з рештою списку, до ініціалізаторів полів суперкласу.

> 🔁 **У PHP/TS:** `parent::__construct()` / `super()` — звичайний виклик у тілі, його можна
> поставити будь-де (у TS — до звернення до `this`) або забути (у PHP). Тому в PHP
> конструктор батька може викликати перевизначений метод, який прочитає ще не
> заповнене поле нащадка. У Dart поля обох рівнів заповнені до будь-якого коду в тілах.

> ⚠️ **Нюанс.** Якщо не написати `super(...)`, Dart вставить `super()` — виклик безіменного
> конструктора без аргументів. Якщо в суперкласу його немає:
> `The implicitly invoked unnamed constructor from 'Base' has required parameters.`

### Іменовані конструктори

Перевантаження немає: два конструктори з одним ім'ям — помилка
(`The unnamed constructor is already defined. Try giving one of the constructors a name.`).
Замість перевантаження — імена:

```dart
class Point {
  final double x;
  final double y;

  Point(this.x, this.y);
  Point.origin() : this(0, 0);
  Point.onXAxis(double x) : this(x, 0);
  Point.fromJson(Map<String, Object?> json)
      : x = (json['x'] as num).toDouble(),
        y = (json['y'] as num).toDouble();

  @override
  String toString() => 'Point($x, $y)';
}

void main() {
  print(Point.origin());
  print(Point.onXAxis(3));
  print(Point.fromJson({'x': 1, 'y': 2.5}));
  final make = Point.new;
  print(make(5, 6));
  print([1.0, 2.0].map(Point.onXAxis).toList());
}
```

```
Point(0.0, 0.0)
Point(3.0, 0.0)
Point(1.0, 2.5)
Point(5.0, 6.0)
[Point(1.0, 0.0), Point(2.0, 0.0)]
```

Ім'я робить намір зрозумілим: `Duration.zero`, `DateTime.now()`, `DateTime.utc(...)`,
`List.filled(...)`, `Uri.parse(...)`. Конструктор — це ще й функція: `Point.onXAxis` і
`Point.new` (безіменний) можна передати як значення (constructor tear-off, Dart 2.15).

> ⚠️ **Нюанс.** Варто оголосити бодай один конструктор — неявний `Point()` без аргументів
> зникає. `class D { D.named(this.x); }` і виклик `D(1)`:
> `The class 'D' doesn't have an unnamed constructor.`

### Переспрямувальні (redirecting) конструктори

`Point.origin() : this(0, 0);` — **redirecting**: він нічого не робить сам, а передає роботу
іншому конструктору того самого класу. Тіла в нього бути не може
(`Redirecting constructors can't have a body.`), інших ініціалізаторів теж. Сенс —
перевірки й обчислення живуть в одному конструкторі, решта зводиться до нього.

### Іменовані параметри та значення за замовчуванням

Усе з уроку 05 працює і в конструкторах:

```dart
class Rect {
  final double width;
  final double height;
  Rect({required this.width, this.height = 1}) : assert(width >= 0);
  @override
  String toString() => 'Rect(${width}x$height)';
}

void main() {
  print(Rect(width: 2));
  Rect(width: -1);
}
```

З `dart run --enable-asserts`:

```
Rect(2.0x1.0)
Unhandled exception:
'file:///.../named.dart': Failed assertion: line 19 pos 57: 'width >= 0': is not true.
```

Без прапорця `assert` не виконується, і `Rect(width: -1)` мовчки створюється. `dart test` і debug-
збірка Flutter вмикають assert'и, release-збірка їх вирізає (урок 07). Тому `assert` у
конструкторі — для помилок програміста, а для даних ззовні (введення користувача, JSON) потрібна
справжня перевірка з винятком.

Зверни увагу: у `Rect(width: 2)` цілий літерал `2` став `2.0`. Літерал у контексті типу `double`
компілятор сам робить `double`; змінна типу `int` так не перетвориться.

### Super-параметри (`super.x`, Dart 2.17)

Нащадок часто просто передає параметри батькові. Раніше це виглядало так:

```dart
class Person {
  final String name;
  final int age;
  Person(this.name, {this.age = 0});
}

class OldStyleEmployee extends Person {
  final String company;
  OldStyleEmployee(String name, this.company, {int age = 0})
      : super(name, age: age);
}
```

Із **super-параметрами**:

```dart
class Employee extends Person {
  final String company;
  Employee(super.name, this.company, {super.age});
}

void main() {
  final e = Employee('Ann', 'ACME', age: 30);
  print('${e.name} ${e.age} ${e.company}');
}
```

```
Ann 30 ACME
```

`super.name` — позиційний параметр, який іде в позиційний параметр `super(...)`;
`super.age` — іменований іде в іменований, а тип і значення за замовчуванням (`= 0`) беруться в батька.
У Flutter це скрізь: `const MyWidget({super.key});`.

### `const`-конструктори

Якщо всі поля `final` і конструктор позначено `const`, об'єкт можна створити **на етапі
компіляції**:

```dart
class Point {
  final int x;
  final int y;
  const Point(this.x, this.y);
}

void main() {
  const a = Point(1, 2);
  const b = Point(1, 2);
  final c = Point(1, 2);
  final d = const Point(1, 2);
  print(identical(a, b));
  print(identical(a, c));
  print(identical(a, d));
  print(a == b);
  print(a == c);
}
```

```
true
false
true
true
false
```

Константи **канонізуються**: усі `const Point(1, 2)` у програмі — один об'єкт. Тому
`identical(a, b)` і навіть `a == b` (за замовчуванням `==` — це `identical`) дають `true`. `c`
створено без `const` — це звичайний новий об'єкт, хоча конструктор константний. `const`
вказують під час *виклику*: `const`-конструктор лише *дозволяє* константне створення.

Вимоги:

- усі поля класу `final` (інакше
  `Can't define a const constructor for a class with non-final fields.`);
- аргументи під час константного виклику — константи
  (`Arguments of a constant creation must be constant expressions.`);
- в initializer list лише константні вирази й `assert`;
- тіла немає.

Чому це важливо на практиці:

- **Пам'ять і швидкість.** Константа створюється один раз (її значення кладеться в снапшот
  програми), а не під час кожного виклику. У Flutter `const SizedBox(height: 8)` у методі `build`,
  який викликається 60 разів на секунду, не алокується жодного разу.
- **Швидке порівняння.** Flutter порівнює старий і новий віджет; якщо це `identical`
  об'єкт, піддерево не перебудовується взагалі (урок 22).
- **Значення за замовчуванням.** Default-значення параметра мусить бути константою:
  `{this.padding = const EdgeInsets.all(8)}` можливе лише з `const`-конструктором.

> ⚠️ **Нюанс.** `const` проникає всередину: у `const [Point(1, 2)]` слово `const` у `Point`
> можна не писати, увесь літерал константний. А `const` у змінної — `const a = Point(1, 2);`
> — теж робить константним вираз праворуч.

> 🔁 **У PHP/TS:** близьких аналогів немає. `readonly` у PHP і TS забороняє перезапис, але
> кожен `new` створює новий об'єкт. Канонізація в Dart схожа на інтернування рядків, тільки
> для будь-яких незмінних об'єктів.

### `factory`-конструктори

`factory` — конструктор, який **не зобов'язаний створювати новий екземпляр**. Це звичайна функція
з тілом і `return`:

```dart
class Logger {
  static final Map<String, Logger> _cache = {};
  final String name;

  factory Logger(String name) => _cache.putIfAbsent(name, () => Logger._(name));

  Logger._(this.name) {
    print('created $name');
  }
}

void main() {
  final a = Logger('db');
  final b = Logger('db');
  final c = Logger('ui');
  print(identical(a, b));
  print(identical(a, c));
}
```

```
created db
created ui
true
false
```

Для коду, що його викликає, `Logger('db')` не відрізнити від звичайного конструктора, але всередині — кеш.
Типові застосування:

- **кеш/синглтон** (як вище);
- **повернути підклас**: `factory Shape.parse(String s)` повертає `Circle` або `Square` —
  так влаштовані `List()` і `Map()` в SDK (повертають внутрішні реалізації);
- **складна підготовка перед створенням**: розпарсити рядок, перевірити дані, кинути
  `FormatException` і лише потім викликати справжній generative-конструктор.

Обмеження: у `factory` немає `this` (об'єкта ще немає), немає initializer list, не можна
писати `this.x` у параметрах, і такий конструктор не годиться як `super(...)` для нащадка.

> ⚠️ **Нюанс.** Прийом `Logger._(...)` — **приватний іменований конструктор**. Ззовні
> бібліотеки його не викликати, тож єдиний шлях створити `Logger` — через фабрику.
> Конструктор з ім'ям `_` — стандартний спосіб закрити створення об'єктів.

Є й **redirecting factory**: `factory Shape.circle(double r) = Circle;` — без тіла, просто
переспрямовує на конструктор іншого (сумісного) класу. Такий factory може бути
`const`, якщо ціль `const`.

### Primary constructors (Dart 3.13)

Від Dart 3.13 поля можна оголосити просто в заголовку класу — **primary constructor**:

```dart
class const Point(final int x, final int y) {
  this : assert(x >= 0, 'x must not be negative');

  Point.origin() : this(0, 0);

  @override
  String toString() => 'Point($x, $y)';
}

class Counter(var int value);

void main() {
  Point p = .origin();
  print(p);
  final c = Counter(1)..value += 1;
  print(c.value);
  print(Point(-1, 0));
}
```

З `--enable-asserts`:

```
Point(0, 0)
2
Unhandled exception:
'file:///.../primary.dart': Failed assertion: line 2 pos 17: 'x >= 0': x must not be negative
```

Як це читати:

- `(final int x, final int y)` після імені класу — це водночас конструктор і
  оголошення полів: `final` дає `final`-поле, `var` — змінне. Параметр без `final`/`var`
  (`class Plain(int seed)`) — просто параметр, доступний в ініціалізаторах полів.
- `class const Point(...)` — константний primary constructor (`const` після `class`; якщо
  написати `const class Point`, компілятор відповість `Classes can't be declared to be 'const'`).
- `this : assert(...)` у тілі — initializer list і тіло primary-конструктора.
- `class Counter(var int value);` — клас повністю, з крапкою з комою замість тіла.
- `Point p = .origin();` — **dot shorthand** (Dart 3.10): коли тип відомий з контексту,
  ім'я класу перед `.` можна пропустити. Працює для конструкторів, статичних членів і
  значень enum (`Alignment a = .center;`).

Старі туторіали й майже весь код Flutter-пакетів використовують класичну форму, і в цьому
курсі вона основна: її треба вміти читати в будь-якому разі, а primary constructor — скорочення
для частого випадку «клас-носій даних». Якщо в `pubspec.yaml` мінімальна версія SDK нижча за
3.13, аналізатор скаже: `This requires the 'primary-constructors' language feature to be
enabled. Try updating your pubspec.yaml to set the minimum SDK constraint to 3.13.0 or higher`.

## `late` і `late final`

`late` каже компілятору: «поле буде заповнене до першого читання, перевіряй під час
виконання». Два сценарії:

```dart
int computations = 0;

int expensive() {
  computations++;
  print('computing');
  return 42;
}

class Report {
  late final int total = expensive(); // lazy: computed on the first read
  late final String title;            // assigned later, once
}

void main() {
  final r = Report();
  print('created, computations = $computations');
  print(r.total);
  print(r.total);
  print('computations = $computations');
  r.title = 'Q1';
  print(r.title);
  try {
    r.title = 'Q2';
  } catch (e) {
    print(e);
  }
  final r2 = Report();
  try {
    print(r2.title);
  } catch (e) {
    print(e);
  }
}
```

```
created, computations = 0
computing
42
42
computations = 1
Q1
LateInitializationError: Field 'title' has already been initialized.
LateInitializationError: Field 'title' has not been initialized.
```

1. **`late` з ініціалізатором** — ліниве обчислення: ініціалізатор виконується під час першого
   читання, результат запам'ятовується. Бонус: у такому ініціалізаторі **можна** звертатися до `this`,
   адже на момент читання об'єкт давно побудований:

   ```dart
   class Box {
     final int a;
     late final int doubled = a * 2; // ok
     Box(this.a);
   }
   ```

   Без `late` той самий рядок — помилка `The instance member 'a' can't be accessed in an
   initializer`.

2. **`late final` без ініціалізатора** — «присвою рівно один раз, пізніше». Читання до
   присвоєння й повторне присвоєння — помилки під час виконання (`LateInitializationError`).
   У Flutter так часто оголошують поля `State`, які заповнюються в `initState`.

> ⚠️ **Нюанс.** `late` вимикає перевірку компілятора й переносить її в runtime. Помилка
> «забув заповнити» перетворюється з червоного рядка в редакторі на падіння в користувача.
> Використовуй `late` для лінивості або коли порядок ініціалізації справді не виразити
> конструктором, а не щоб «заткнути» помилку `must be initialized`. Часто правильніше зробити
> поле nullable або передати значення в конструктор.

Під капотом `late`-поле зберігається разом з ознакою «ще не заповнено», і кожен неявний
getter її перевіряє. Це невелика ціна за кожне читання, якої звичайне поле не платить.

Якщо лінивий ініціалізатор кинув виняток, поле лишається незаповненим, і наступне читання
знову запустить ініціалізатор:

```dart
int attempts = 0;
class Flaky {
  late final int v = _load();
  int _load() {
    attempts++;
    if (attempts == 1) throw StateError('first');
    return attempts;
  }
}

void main() {
  final f = Flaky();
  try { f.v; } catch (e) { print(e); }
  print(f.v);
}
```

```
Bad state: first
2
```

## Getters і setters

Getter і setter — методи, які виглядають як поле:

```dart
class Temperature {
  double _celsius;
  Temperature(this._celsius);

  double get fahrenheit => _celsius * 9 / 5 + 32;
  set fahrenheit(double value) => _celsius = (value - 32) * 5 / 9;

  double get celsius => _celsius;
}

void main() {
  final t = Temperature(100);
  print(t.fahrenheit);
  t.fahrenheit = 32;
  print(t.celsius);
}
```

```
212.0
0.0
```

Головна думка: **поле — це вже getter (і setter)**. Тому в Dart не пишуть Java-style
`getX()`/`setX()` «на майбутнє». Почни з публічного поля; знадобиться перевірка чи
обчислення — заміни поле парою `get`/`set`, і жоден рядок коду, що його викликає, не зміниться.

> 🔁 **У PHP:** публічну властивість не можна згодом непомітно перетворити на метод — звідси
> звичка до `getX()`. PHP 8.4 додав property hooks — це те саме, що Dart умів завжди.
> **У TS/Vue:** `get`/`set` у класах працюють так само; `computed` у Vue — getter з кешем.

> ⚠️ **Нюанс.** Getter без параметрів і без дужок під час виклику має бути дешевим і без
> побічних ефектів: той, хто читає `t.fahrenheit`, очікує поле. Важке обчислення — або метод
> (`computeStats()`), або `late final` з кешуванням.

## Статичні члени

`static` належить класу, а не екземпляру:

```dart
class Counter {
  static int instances = 0;
  static const int limit = 3;
  Counter() {
    instances++;
  }
  static Counter? tryCreate() => instances < limit ? Counter() : null;
}

void main() {
  for (var i = 0; i < 5; i++) {
    print(Counter.tryCreate());
  }
  print(Counter.instances);
}
```

```
Instance of 'Counter'
Instance of 'Counter'
Instance of 'Counter'
null
null
3
```

- Звертатися — лише через ім'я класу: `Counter.instances`. Через екземпляр не можна, на
  відміну від PHP: `Counter().instances` — помилка `The static getter 'instances' can't be
  accessed through an instance.`
- Зі `static`-методу немає `this`: `Instance members can't be accessed from a static method.`
- Статичні поля **ліниві**: ініціалізатор `static final x = compute();` виконається під час
  першого звернення, а не на старті програми. Те саме стосується глобальних змінних:

  ```dart
  String n(String s) { print(s); return s; }
  class Stats {
    static final int start = n('static init').length;
  }
  void main() {
    print('before static');
    print(Stats.start);
  }
  ```

  ```
  before static
  static init
  11
  ```

  Навіщо: програма не платить на старті за те, що, можливо, ніколи не знадобиться, і
  порядок ініціалізації глобальних об'єктів не залежить від порядку файлів.
- Статичні члени **не успадковуються**: за `class Sub extends Counter {}` вираз
  `Sub.instances` — помилка `The getter 'instances' isn't defined for the type 'Sub'.`

Часто замість класу лише зі статичними членами в Dart пишуть просто функції та
змінні верхнього рівня (top-level): у Dart, на відміну від Java, функції не мусять жити
в класі. «Утилітний клас» з самими `static` — запах звички з PHP/Java.

## Приватність — на рівні бібліотеки

Модифікаторів `private`/`protected`/`public` у Dart немає. Ім'я, що починається з `_`, видно
лише **всередині своєї бібліотеки** (за замовчуванням бібліотека = файл). Усередині файлу приватне
поле доступне *будь-якому* коду: іншому екземпляру того самого класу, іншому класу, функції
верхнього рівня.

```dart
class Account {
  int _balance = 0;
  int get balance => _balance;

  void transferTo(Account other, int amount) {
    _balance -= amount;
    other._balance += amount; // another instance: allowed
  }
}

class Auditor {
  int peek(Account a) => a._balance; // another class in the same file: allowed too
}

void main() {
  final a = Account().._balance = 100;
  final b = Account();
  a.transferTo(b, 30);
  print('${a.balance} ${b.balance} ${Auditor().peek(b)}');
}
```

```
70 30 30
```

А з іншого файлу, який імпортує `account.dart`:

```dart
import 'account.dart';

void main() {
  final a = Account()..deposit(10);
  print(a._balance);
}
```

```
error - The getter '_balance' isn't defined for the type 'Account'. Try importing the library
that defines '_balance', correcting the name to the name of an existing getter, or defining a
getter or field named '_balance'. - undefined_getter
```

Компілятор навіть не каже «приватне» — для чужої бібліотеки такого імені просто немає. Два
`_balance` у різних бібліотеках — узагалі різні імена, навіть в одній ієрархії класів.

Чому так: Dart проєктували з розрахунком на швидку компіляцію й просту модель. Бібліотека —
одиниця інкапсуляції: якщо класи тісно пов'язані й мають бачити нутрощі одне одного, їх кладуть в
один файл (або в один файл через `part`). `protected` у Dart немає зовсім; анотація
`@protected` з `package:meta` — підказка аналізатору, а не правило мови.

> 🔁 **У PHP/TS:** `private` у PHP — на рівні класу (інший екземпляр того самого класу теж
> бачить, а інший клас — ні). `private` у TS перевіряє лише компілятор, і в JS він зникає;
> `#field` — справжня приватність на рівні класу. У Dart межа — файл.

> ⚠️ **Нюанс.** Тому тест, що лежить у `test/`, не бачить `_`-членів з `lib/`. Тестуй
> публічну поведінку; якщо дуже треба — анотація `@visibleForTesting` на публічному члені.

## `toString`

`print(obj)` та інтерполяція `'$obj'` викликають `toString()`. За замовчуванням він марний:

```dart
class User {
  final String name;
  User(this.name);
}

class Product {
  final String title;
  Product(this.title);
  @override
  String toString() => 'Product($title)';
}

void main() {
  print(User('Ann'));
  print(Product('Book'));
  print('list: ${[Product('A'), Product('B')]}');
  print(User('Ann') == User('Ann'));
}
```

```
Instance of 'User'
Product(Book)
list: [Product(A), Product(B)]
false
```

`@override` — анотація «цей метод перевизначає метод суперкласу» (тут — `Object`;
докладно в уроці 09). Останній рядок — нагадування, що `==` за замовчуванням порівнює
ідентичність, а не поля. Рівність значень — урок 09 (контракт `==`/`hashCode`) і урок 15.

> ⚠️ **Нюанс.** `toString` — для налагодження й логів. Не будуй на ньому логіку й не показуй його
> користувачеві: для цього є окремий метод (`format()`, `label`), який можна
> локалізувати. У release-збірці Flutter `toString` деяких класів фреймворку навмисно
> урізаний.

## Як це влаштовано всередині

**Об'єкт — фіксована структура.** Клас компілюється в опис розкладки: заголовок
(вказівник на клас, службові біти) і слоти полів у порядку оголошення, суперклас першим.
Додати поле в рантаймі не можна, звернення `p.x` в AOT-збірці — читання за зміщенням (коли
компілятор знає, що getter не перевизначено) або віртуальний виклик getter'а.

**Дві фази створення.** Виділення пам'яті, потім:

1. фаза ініціалізації: для класу й усіх його предків знизу вгору — ініціалізатори полів,
   initializer list, аргументи `super(...)`; коду з доступом до `this` немає;
2. фаза тіл: тіла конструкторів згори вниз, від `Object` до самого класу.

Цього досить, щоб передбачити будь-який порядок виводу й зрозуміти, чому в initializer list
немає `this`: об'єкт у цей момент «не доскладений».

**`const` — значення компілятора.** Константний вираз обчислюється під час компіляції, і
компілятор тримає таблицю вже створених констант: однаковий клас з однаковими аргументами
(рекурсивно канонізованими) дає той самий об'єкт. У рантаймі `const Point(1, 2)` — просто
посилання на готовий об'єкт у снапшоті. Тому в `const`-конструктора не може бути тіла
(довільний код не виконати під час компіляції) і всі поля `final` (інакше одну на всіх
константу можна було б змінити).

**`factory` — статична функція із синтаксисом конструктора.** Компілятор перетворює її на
функцію, яка повертає значення; вона не бере участі у двофазному створенні. Тому в неї
немає `this` та initializer list, і нащадок не може викликати її через `super`.

**Приватність — перейменування.** `_balance` у бібліотеці A і `_balance` у бібліотеці B —
різні ідентифікатори для компілятора (ім'я пов'язане з бібліотекою). Перевірки в рантаймі немає;
обійти її з іншої бібліотеки не можна навіть через `dynamic`: імені там просто не існує.

## Типові помилки

**1. Присвоювати `final`-поле в тілі конструктора.**

```dart
class User {
  final String name;
  User(String name) {
    this.name = name;
  }
}
```

Помилки `All final variables must be initialized` і `'name' can't be used as a setter because
it's final`. Виправлення: `User(this.name);` або `User(String name) : name = name.trim();`.

**2. Викликати метод екземпляра в initializer list.**

```dart
class Slug {
  final String value;
  Slug(String text) : value = normalize(text);
  String normalize(String s) => s.toLowerCase();
}
```

`The instance member 'normalize' can't be accessed in an initializer.` Виправлення: зробити
`normalize` статичним (`static String normalize(...)`) або функцією верхнього рівня — їй
не потрібен `this`.

**3. `late` замість нормальної ініціалізації.**

```dart
class Api {
  late String token;
}
```

Компілятор задоволений, а перший `api.token` до присвоєння кидає
`LateInitializationError: Field 'token' has not been initialized.` Виправлення: передати
`token` у конструктор (`Api(this.token)`) або `String? token` з явною перевіркою.

**4. Чекати, що `const`-конструктор завжди дає константу.**

```dart
final a = Point(1, 2);
final b = Point(1, 2);
print(identical(a, b)); // false
```

Без `const` під час виклику (або константного контексту) створюється новий об'єкт. У Flutter
лінтер `prefer_const_constructors` підказує, де `const` пропущено.

**5. Забути, що оголошення конструктора прибирає конструктор за замовчуванням.**

```dart
class Config {
  final int port;
  Config.fromEnv() : port = 8080;
}
final c = Config(); // The class 'Config' doesn't have an unnamed constructor.
```

**6. Робити `factory` там, де нащадку потрібен generative-конструктор.**

```dart
class Base {
  factory Base() => Base._();
  Base._();
}
class Child extends Base {
  Child() : super();
}
```

```
error - The generative constructor 'Base()' is expected, but a factory was found. Try calling a
different constructor of the superclass, or making the called constructor not be a factory
constructor. - non_generative_constructor
```

Нащадок має викликати generative-конструктор: `Child() : super._();` (якщо він доступний
у цій бібліотеці).

**7. Чекати, що `_` захищає від сусіднього класу в тому самому файлі.** Не захищає: межа —
бібліотека. Якщо два класи не мають бачити одне одного, рознеси їх по файлах.

## Контрольні запитання

1. Чим `Point(this.x, this.y);` відрізняється від `Point(double x, double y) { this.x = x; this.y
   = y; }` для `final`-полів? Чому другий варіант не компілюється?
2. Чому в initializer list не можна викликати метод екземпляра, а в тілі конструктора можна?
3. Що надрукує програма?

   ```dart
   String n(String s) { print(s); return s; }
   class A { final a = n('A.field'); A() : super() { n('A.body'); } }
   class B extends A { final b = n('B.field'); B() : super() { n('B.body'); } }
   void main() => B();
   ```

4. Що надрукує `print(identical(const [1, 2], const [1, 2]));` і
   `print(identical([1, 2], [1, 2]));`? Чому?
5. Чим `factory`-конструктор відрізняється від статичного методу `static Logger create(...)`?
   Коли що вибрати?
6. У класі є `final List<int> items;` і `const`-конструктор. Чи можна зробити
   `const Bag([1, 2])`? А додати елемент до `items` такого об'єкта?
7. Знайди помилку:

   ```dart
   class Circle {
     final double radius;
     final double area = 3.14 * radius * radius;
     Circle(this.radius);
   }
   ```

   Запропонуй два виправлення.
8. Що станеться під час другого присвоєння `late final`-поля? А під час читання `late final`-поля
   з ініціалізатором, якщо ініціалізатор кинув виняток?
9. Клас `Account` з полем `_balance` лежить в `account.dart`. Чи може метод
   `Account.merge(Account other)` читати `other._balance`? А функція в `bank.dart`, яка
   імпортує `account.dart`?
10. Чому в Dart не заведено писати `getName()`/`setName()`? Що робити, якщо згодом
    знадобиться перевірка під час запису?
11. `class Employee extends Person { Employee(super.name, {super.age}); }` — у що
    розкриваються `super.name` і `super.age`?
12. Вибери: `Temperature.fahrenheit(double f) : this.celsius((f - 32) * 5 / 9);` або
    `Temperature.fahrenheit(double f) : _celsius = (f - 32) * 5 / 9;` Чим перший кращий?
13. Прочитай `class const Size(final double width, final double height);` — які поля,
    які конструктори є в класу? З якої версії Dart це компілюється?
14. Чому `static final` поле не обчислюється на старті програми? Чим це корисно?

## Вправи

Заготовки — у `exercises/lib/lesson_08/`, тести — `exercises/test/lesson_08_test.dart`.
Запуск усіх: `dart test test/lesson_08_test.dart` з теки `exercises`.

### 1. ★ Температура — `temperature.dart`

Клас `Temperature` з конструкторами `Temperature.celsius` і `Temperature.fahrenheit`,
getter'ами й setter'ами в обох шкалах і перевіркою «не нижче абсолютного нуля» за *будь-якого*
способу запису. `toString` — `21.5 °C`.

```bash
dart test test/lesson_08_test.dart --name "exercise 1"
```

Підказки:
- зберігай одне значення в приватному полі; друга шкала — обчислюваний getter (розділ «Getters і
  setters»);
- перевірку треба викликати в initializer list, де немає `this`: який член класу можна викликати
  звідти? (розділ «Generative-конструктор та initializer list»);
- конструктор Фаренгейта не повторює перевірку, а переспрямовує (розділ «Переспрямувальні
  конструктори»).

### 2. ★ Передбач — `predict.dart`

У файлі готові класи й функції `actual...()`, які їх виконують. Не запускаючи код, впиши
відповіді в `expectedCarLog`, `expectedLazyLog` і `expectedIdentity`, потім перевір.

```bash
dart test test/lesson_08_test.dart --name "exercise 2"
```

Підказки: розділ «Порядок ініціалізації» (а де обчислюються аргументи `super(...)`?), розділ
«`late` і `late final`», розділ «`const`-конструктори».

### 3. ★★ Колір із кешем — `color.dart`

`const`-конструктор `Rgb` з перевіркою діапазону через `assert`, `factory Rgb.hex('#ff8800')`,
який повертає той самий екземпляр для одного кольору в будь-якому регістрі, лічильник
`cachedCount`, `toHex()` і `toString()`.

```bash
dart test test/lesson_08_test.dart --name "exercise 3"
```

Підказки: `assert` пишеться в initializer list і дозволений у `const`-конструкторі; кеш — 
`static final Map` (приклад `Logger`), зручний метод — `putIfAbsent`; розбір двох
hex-символів — `int.parse(..., radix: 16)`, назад — `toRadixString(16)` і `padLeft`.

### 4. ★★ Лінивий звіт — `report.dart`

`summary` обчислюється під час першого читання і лише один раз; `title` можна записати рівно
один раз, а читання до запису — помилка. Getter'и й setter'и заготовки можна замінити полями.

```bash
dart test test/lesson_08_test.dart --name "exercise 4"
```

Підказки: розділ «`late` і `late final`» — обидва сценарії; у лінивому ініціалізаторі можна
викликати приватний метод екземпляра.

### 5. ★★★ Спроєктуй `IntRange` — `int_range.dart`

Незмінний напіввідкритий діапазон `[start, end)`. Публічні імена задано тестами, але рішення
твої: який конструктор `const`, де живе перевірка, який конструктор redirecting, а який
мусить бути `factory`, чому `IntRange.empty` — той самий об'єкт, що й `const IntRange(0, 0)`.
Вимоги — у doc-коментарі класу.

```bash
dart test test/lesson_08_test.dart --name "exercise 5"
```

Підказки:
- `assert` у `const`-конструкторі перевірить програміста, але не рядок ззовні: у `parse`
  потрібна справжня перевірка (розділ «Іменовані параметри та значення за замовчуванням»);
- чому `parse` не може бути redirecting-конструктором? (йому потрібне тіло);
- `static const` + канонізація констант дають «єдиний» порожній діапазон безкоштовно.

Після свого розв'язку порівняй з `solutions/exercises/lib/lesson_08/`.

## Далі

- [Classes](https://dart.dev/language/classes)
- [Constructors](https://dart.dev/language/constructors)
- [Methods: getters and setters](https://dart.dev/language/methods)
- [Libraries & imports: privacy](https://dart.dev/language/libraries)

Перед уроком 09 переконайся, що можеш:

- [ ] перелічити чотири способи дати значення non-nullable полю й пояснити, чому тіло
      конструктора не серед них;
- [ ] передбачити порядок виводу для класу з нащадком, полями та initializer list;
- [ ] пояснити різницю між `const Point(1, 2)` і `Point(1, 2)` у `const`-конструктора;
- [ ] вибрати між redirecting, `factory` і статичним методом;
- [ ] сказати, хто бачить `_`-член і чому тест у `test/` його не бачить.
