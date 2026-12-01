# 10. Mixins, extensions і extension types

> **Після уроку ти зможеш:**
> - підмішувати поведінку в класи через `mixin` і `with`, обмежувати mixin через `on`;
> - передбачити порядок викликів у ланцюжку `super` за кількох mixins (лінеаризація);
> - додавати методи до чужих типів через extension methods і пояснити, чому вони не
>   працюють через `dynamic`;
> - обгортати значення в extension types (Dart 3.3) без витрат у рантаймі й розуміти, чим
>   вони відрізняються від класів-обгорток;
> - обрати між наслідуванням, mixin, extension і extension type для конкретної задачі.
>
> **Треба знати:** урок 09 (`extends`, `implements`, `super`, абстрактні класи).

## Навіщо це

Три задачі, які в PHP і TS розв'язують по-різному:

1. **Спільна поведінка для непов'язаних класів.** У PHP — `trait` і `use`. У Vue 2 — mixins
   компонентів, у Vue 3 — composables. У Dart — `mixin` і `with`.
2. **Додати метод до чужого типу** (`String`, `List`, класу з пакета). У JS можна було б
   дописати `String.prototype` (і всі знають, що так не можна). У PHP — лише функція-хелпер
   `str_snake()`. У Dart — extension methods: `'userId'.toSnakeCase()` без зміни `String`.
3. **Окремий тип для значення**, щоб не сплутати `userId` і `orderId`, обидва `int`. У
   TS — branded types (`number & { __brand: 'UserId' }`), у PHP — клас-обгортка (об'єкт на
   кожне значення). У Dart — extension types: перевірка типів як в окремого класу, а в
   рантаймі це голий `int`.

Спільне в усіх трьох: вони дають перевикористання *без* глибокої ієрархії `extends` (урок 09:
композиція замість наслідування).

## Mixins

### `mixin` і `with`

```dart
mixin Walker {
  int steps = 0;
  String walk() {
    steps++;
    return '$name walks ($steps)';
  }

  String get name; // abstract: the class that mixes this in must provide it
}

mixin Swimmer {
  String swim() => '$runtimeType swims';
}

class Animal {
  final String name;
  Animal(this.name);
}

class Duck extends Animal with Walker, Swimmer {
  Duck(super.name);
}

class Fish with Swimmer {}

void main() {
  final d = Duck('Donald');
  print(d.walk());
  print(d.walk());
  print(d.swim());
  print(Fish().swim());
  Swimmer s = Fish();
  print(s.swim());
}
```

```
Donald walks (1)
Donald walks (2)
Duck swims
Fish swims
Fish swims
```

- `mixin` оголошує набір членів (полів, методів, getter'ів), який можна підмішати в
  клас. На відміну від `implements`, **реалізація підмішується**: `Duck` отримує тіло
  `walk()` і поле `steps`.
- Mixin може оголошувати **абстрактні члени** (`String get name;`) — вимоги до класу.
  `Animal` уже має поле `name`, і цю вимогу виконано.
- Mixin — це ще й **тип**: `Duck` — підтип `Walker` і `Swimmer`, `Swimmer s = Fish()`
  працює.
- У mixin **немає конструкторів** (`Mixins can't declare constructors.`), і його не можна
  створити (`Mixins can't be instantiated.`). Поля mixin ініціалізуються ініціалізаторами в
  оголошенні.

> 🔁 **У PHP:** `trait` дуже схожий: код копіюється в клас. Відмінності: trait — не тип (не можна
> написати `function f(Swimmer $s)`), а конфлікти імен розв'язують вручну через `insteadof`. У
> Dart mixin — повноцінний тип, а конфлікти розв'язує порядок `with` (нижче).
> 🔁 **У Vue 2:** mixins компонентів зливали `data` і хуки за особливими правилами; у Dart правило
> одне — лінеаризація.

### Звичайний клас як mixin — не можна (з Dart 3)

```dart
class Helper {
  String help() => 'help';
}

class Tool with Helper {}
```

```
error - The class 'Helper' can't be used as a mixin because it's neither a mixin class nor a
mixin. - class_used_as_mixin
```

До Dart 3.0 будь-який клас без конструкторів і без `extends` можна було підмішати. Тепер автор
мусить явно дозволити це словом `mixin` або `mixin class` — щоб зміна класу (наприклад,
доданий конструктор) не ламала чужий код, який випадково використовував його як mixin.
Старі туторіали цього не знають.

### `mixin class`: і клас, і mixin

```dart
mixin class Counter {
  int count = 0;
  void increment() => count++;
}

class Clicks extends Counter {}

class Button with Counter {}

void main() {
  final a = Counter()..increment();
  final b = Clicks()..increment();
  final c = Button()..increment()..increment();
  print('${a.count} ${b.count} ${c.count}');
}
```

```
1 1 2
```

`mixin class` можна створити, успадкувати через `extends` і підмішати через `with`. Ціна —
обмеження обох: не можна `extends` іншого класу (`The class 'MC' can't be declared a
mixin because it extends a class other than 'Object'`), не можна `on`, не можна
generative-конструктори з параметрами (`The mixin class 'MC2' can't declare a non-trivial
generative constructor`). Використовують здебільшого для сумісності бібліотек,
які хочуть залишити класу обидва способи застосування. Звичайний `mixin` не можна `extends`
(`Classes can only extend other classes.`).

### `mixin ... on`: mixin із вимогою до суперкласу

Іноді mixin хоче **обгорнути** метод суперкласу — викликати `super.read()` і щось додати.
Для цього він має знати, що такий метод у суперкласу є:

```dart
abstract class Storage {
  String? read(String key);
}

class MemoryStorage extends Storage {
  final Map<String, String> data;
  int reads = 0;
  MemoryStorage(this.data);
  @override
  String? read(String key) {
    reads++;
    return data[key];
  }
}

mixin Caching on Storage {
  final Map<String, String?> _cache = {};
  @override
  String? read(String key) => _cache.putIfAbsent(key, () => super.read(key));
}

class CachedMemoryStorage extends MemoryStorage with Caching {
  CachedMemoryStorage(super.data);
}
```

`on Storage` означає: цей mixin можна підмішати лише в клас, суперклас якого — підтип
`Storage`. Усередині mixin `super.read(key)` дозволено, бо в суперкласу гарантовано
є `read`. Спроба підмішати будь-куди:

```dart
class Unrelated with Caching {}
```

```
error - 'Caching' can't be mixed onto 'Object' because 'Object' doesn't implement 'Storage'.
Try extending the class 'Caching'. - mixin_application_not_implemented_interface
```

Без `on` суперклас mixin'а для компілятора — `Object`, і `super` годиться лише для членів
`Object` (`super.toString()`). Оголосити член абстрактним у самому mixin не допоможе:
`super.foo()` дасть `The method 'foo' isn't defined in a superclass of 'M'`. `on` — це спосіб
сказати «я декоратор для `Storage`».

### Лінеаризація: хто чий `super`

Найважливіше про mixins. Запис `class C extends Base with A, B` створює **ланцюжок класів**:

```
Object ← Base ← Base&A ← Base&A&B ← C
```

Кожен mixin «вдягається» поверх того, що ліворуч від нього, і його `super` — це все, що лівіше.
Останній у списку `with` — найзовнішніший; тіло самого класу — ще вище.

```dart
class Base {
  String hello() => 'Base';
}

mixin A on Base {
  @override
  String hello() => 'A(${super.hello()})';
}

mixin B on Base {
  @override
  String hello() => 'B(${super.hello()})';
}

class C extends Base with A, B {}

class D extends Base with B, A {}

class E extends Base with A, B {
  @override
  String hello() => 'E(${super.hello()})';
}

void main() {
  print(C().hello());
  print(D().hello());
  print(E().hello());
}
```

```
B(A(Base))
A(B(Base))
E(B(A(Base)))
```

Читай справа наліво: у `C` виклик починається з найзовнішнішого шару `B`, його `super` — `A`,
його `super` — `Base`. Порядок у `with` змінює результат (`C` і `D`).

Звідси правило розв'язання конфліктів: якщо два mixin оголошують член з однаковим ім'ям,
**перемагає правий** (він зовнішній), а лівий доступний йому через `super`. Якщо клас сам
оголошує член — перемагає клас. Жодної помилки «конфлікт імен», як у PHP-трейтах, немає:
порядок і є розв'язанням конфлікту.

> ⚠️ **Нюанс.** `super` усередині mixin не означає «суперклас, у якому mixin оголошено»: у
> mixin його немає. `super` визначається в момент застосування — це те, що стоїть лівіше в
> конкретному `with`. Той самий mixin у двох класах викликає через `super` різний код.
> Тому mixins добре складаються в «шари» (кеш поверх логування поверх сховища), і
> тому порядок `with` треба обирати свідомо.

> 🔁 **У Flutter:** `class _MyState extends State<MyWidget> with
> SingleTickerProviderStateMixin` — mixin `on State`, який додає `Ticker` для
> анімацій і через `super.dispose()` вбудовується в життєвий цикл. `WidgetsBindingObserver`,
> `AutomaticKeepAliveClientMixin` — теж mixins.

## Extension methods

### Синтаксис

```dart
extension StringParsing on String {
  int? toIntOrNull() => int.tryParse(trim());
  String get initials =>
      split(' ').where((w) => w.isNotEmpty).map((w) => w[0].toUpperCase()).join();
}

extension NullableStringX on String? {
  bool get isNullOrBlank => this == null || this!.trim().isEmpty;
}

extension SumX on Iterable<int> {
  int get sum => fold(0, (a, b) => a + b);
}

extension<T> on List<T> {
  T? get secondOrNull => length > 1 ? this[1] : null;
}

void main() {
  print(' 42 '.toIntOrNull());
  print('x'.toIntOrNull());
  print('ada lovelace'.initials);
  String? missing;
  print(missing.isNullOrBlank);
  print('  '.isNullOrBlank);
  print([1, 2, 3].sum);
  print({4, 5}.sum);
  print(['a', 'b'].secondOrNull);
}
```

```
42
null
AL
true
true
6
9
b
```

- `extension <Ім'я> on <Тип>` додає методи, getter'и, setter'и й оператори до `Тип`. Усередині
  `this` — значення, на якому викликали; `trim()` означає `this.trim()`.
- Тип може бути **nullable** (`on String?`): тоді метод можна викликати на `null` без `?.` —
  `missing.isNullOrBlank`.
- Extension на `Iterable<int>` працює і для `List<int>`, і для `Set<int>` — для всіх
  підтипів.
- Extension може бути **generic** (`extension<T> on List<T>`) і **безіменним** — тоді його
  видно лише у своєму файлі.
- **Полів не буває**: `Extensions can't declare instance fields. Try replacing the field
  with a getter.` Extension нічого не зберігає в об'єкті — у нього немає свого місця в пам'яті.
- Extension діє там, де **імпортовано** його файл. Не імпортував — методу немає.

### Статична диспетчеризація

Головна відмінність від методів класу: extension-метод обирає **компілятор за статичним
типом виразу**, а не за типом об'єкта в рантаймі.

```dart
class Animal {}
class Dog extends Animal {}

extension on Animal {
  String get kind => 'animal';
}

extension on Dog {
  String get kind => 'dog';
}

class Cat {
  String describe() => 'Cat.describe';
}

extension CatX on Cat {
  String describe() => 'CatX.describe';
}

void main() {
  Animal a = Dog();
  print(a.kind);
  print(Dog().kind);
  print(Cat().describe());
  print(CatX(Cat()).describe());
}
```

```
animal
dog
Cat.describe
CatX.describe
```

- `a.kind`: об'єкт — `Dog`, але статичний тип `a` — `Animal`, і обрано extension на
  `Animal`. Перевизначення немає: extension-методи не віртуальні.
- `Dog().kind`: підходять обидва, обирається **більш специфічний** (`Dog`).
- `Cat().describe()`: **справжній член класу завжди перемагає** extension. Extension не
  може «перевизначити» метод.
- `CatX(Cat()).describe()` — **явне застосування** (extension override): викликати саме цей
  extension. Так само розв'язують конфлікт двох extension з однаковими членами:

  ```dart
  extension A on String {
    String twice() => this + this;
  }
  extension B on String {
    String twice() => '$this$this';
  }
  void main() {
    print('x'.twice());
  }
  ```

  ```
  error - A member named 'twice' is defined in 'extension A on String' and 'extension B on
  String', and neither is more specific. Try using an extension override to specify the
  extension you want to be chosen. - ambiguous_extension_member_access
  ```

  Виправлення: `A('x').twice()` або `import ... hide B`.

### Чому не працює через `dynamic`

```dart
extension Shout on String {
  String shout() => '${toUpperCase()}!';
}

void main() {
  String s = 'hi';
  print(s.shout());
  Object o = 'hi';
  print((o as String).shout());
  dynamic d = 'hi';
  print(Shout(d).shout());
  print(d.shout());
}
```

```
HI!
HI!
HI!
Unhandled exception:
NoSuchMethodError: Class 'String' has no instance method 'shout'.
Receiver: "hi"
Tried calling: shout()
```

Extension-метод — це **статична функція**, яку компілятор підставляє замість виклику:
`s.shout()` компілюється в щось на зразок `Shout.shout(s)`. Для цього компілятор мусить знати
тип `s`. У `dynamic` статичного типу немає — компілятор генерує звичайний динамічний
виклик члена `shout`, а в класу `String` такого члена немає. У рантаймі extensions не
існують: немає таблиці, де їх шукати.

Звідси ж: extension не бере участі в `implements` — `String` від extension не стає
підтипом якогось інтерфейсу; і extension не можна «замокати» в тестах.

> 🔁 **У JS:** `String.prototype.shout = ...` змінює об'єкт-прототип у рантаймі для всього
> застосунку (і всіх бібліотек). Extension у Dart — суто компіляторна підстановка, видима
> лише там, де імпортована, і нічого не змінює в `String`. **У PHP:** найближче до
> звичайної функції-хелпера, лише із синтаксисом виклику через крапку й автодоповненням.
> 🔁 **У Kotlin/C#:** те саме, якщо стикався.

## Extension types (Dart 3.3)

### Навіщо: тип без обгортки

Задача: функція `delete(int userId)` легко отримує `orderId` помилково — обидва `int`. Клас-
обгортка `class UserId { final int value; }` розв'язує проблему ціною об'єкта на кожне значення:
алокація, розіменування, тиск на збирач сміття. У списку з мільйона ID — мільйон
зайвих об'єктів.

**Extension type** (з Dart 3.3; старі туторіали його не знають) дає окремий статичний тип
поверх наявного, який **стирається під час компіляції**:

```dart
extension type UserId(int value) {
  bool get isSystem => value == 0;
}

extension type OrderId(int value) {}

void delete(UserId id) => print('deleting user ${id.value}');

void main() {
  final u = UserId(42);
  delete(u);
  print(u.isSystem);
  print(u);
  print(u.runtimeType);
  Object? o = u;
  print(o is int);
  print(o is UserId);
  print(identical(o, 42));
  final back = 42 as UserId;
  print(back.value);
}
```

```
deleting user 42
false
42
int
true
true
true
42
```

А це не компілюється — заради цього все й затівалося:

```dart
delete(OrderId(1));
delete(42);
final u = UserId(1);
print(u + 1);
```

```
error - The argument type 'OrderId' can't be assigned to the parameter type 'UserId'.
error - The argument type 'int' can't be assigned to the parameter type 'UserId'.
error - The operator '+' isn't defined for the type 'UserId'. Try defining the operator '+'.
```

Як читати вивід:

- `extension type UserId(int value)` — **representation type** `int` і **representation
  field** `value`. Синтаксис — той самий primary constructor, що в уроці 08 (в extension types
  він з'явився першим).
- Для компілятора `UserId` — окремий тип: не можна передати `int` чи `OrderId`, і в нього
  немає членів `int` (немає `+`), лише оголошені (`isSystem`) і `value`.
- У рантаймі `UserId(42)` — це просто `42`: `runtimeType` — `int`, `identical(o, 42)` —
  `true`, жодної алокації.
- Зворотний бік стирання: **перевірки в рантаймі бачать лише `int`**. `o is UserId` — `true`
  для будь-якого `int`; `42 as UserId` проходить без перевірки. Extension type — захист від помилок на
  етапі компіляції, а не межа безпеки.

> ⚠️ **Нюанс.** Extension type без `implements` не є підтипом `Object`: представлення
> може бути nullable, тому `Object o = u;` дає помилку `A value of type 'UserId' can't be
> assigned to a variable of type 'Object'`. `Object? o = u;` працює. Якщо потрібно, оголоси
> `extension type UserId(int value) implements Object` або `implements int` (нижче).

### Конструктори, валідація, `implements`

```dart
extension type Email._(String value) {
  factory Email(String raw) {
    final normalized = raw.trim().toLowerCase();
    if (!normalized.contains('@')) {
      throw FormatException('not an email', raw);
    }
    return Email._(normalized);
  }

  String get domain => value.substring(value.indexOf('@') + 1);
}

extension type Meters(double value) implements double {}

extension type const Celsius(double value) {
  Celsius operator +(Celsius other) => Celsius(value + other.value);
}

void main() {
  final e = Email('  Ann@Example.COM ');
  print(e.value);
  print(e.domain);
  try {
    Email('nope');
  } catch (err) {
    print(err);
  }
  final m = Meters(2.5);
  print(m * 2);
  print(m.round());
  const t = Celsius(20);
  print((t + const Celsius(1.5)).value);
  final list = <Celsius>[Celsius(1), Celsius(2)];
  final raw = list as List<double>;
  print(raw);
}
```

```
ann@example.com
example.com
FormatException: not an email
nope
5.0
3
21.5
[1.0, 2.0]
```

- `Email._(String value)` — приватний конструктор представлення, а публічний — `factory`
  з перевіркою й нормалізацією. Ззовні бібліотеки `Email` можна отримати лише через
  перевірку (якщо не рахувати `as`, див. вище).
- `implements double` відкриває всі члени `double` (`*`, `round()`) і робить `Meters`
  підтипом `double`: `Meters` можна передати туди, де чекають `double`, але не навпаки.
- `extension type const` — константний конструктор.
- Список `List<Celsius>` у рантаймі — `List<double>`: приведення проходить, нічого не
  копіюється. Це головний виграш у продуктивності: колекції «типізованих» значень
  нічого не коштують.
- Полів, крім `value`, немає: `Extension types can't declare instance fields.`

> 🔁 **У TS:** branded types — `type UserId = number & { readonly __brand: unique symbol }`
> — та сама ідея (перевірка лише під час компіляції, у JS — голе число), але без методів і
> конструкторів. Extension type — branded type з методами й валідувальною фабрикою.
> 🔁 **У PHP:** аналога немає; Value Object — це клас, об'єкт у пам'яті на кожне значення.

Де extension types трапляються на практиці: `dart:js_interop` (`JSString`, `JSObject` —
типи поверх JS-значень без обгорток), обгортки над JSON (`extension type User(Map<String,
Object?> json)` з типізованими getter'ами поверх сирого `Map`), ідентифікатори й одиниці
вимірювання.

## Що коли обирати

| Задача | Інструмент |
|--------|------------|
| Відношення «є», спільна реалізація в ієрархії, яку ти контролюєш | `extends` |
| Лише контракт, підміна реалізації (тести, адаптери) | `implements` |
| Однакова поведінка з власним станом для непов'язаних класів | `mixin` + `with` |
| Шар поверх методу суперкласу (кеш, логування, життєвий цикл) | `mixin ... on Base` |
| Зручний метод для чужого типу, без стану, без поліморфізму | extension method |
| Окремий тип для значення без витрат (ID, одиниці, JSON-обгортка) | extension type |
| Окремий тип, який має бути надійним у рантаймі (`is`, поліморфізм, `==`) | клас |

Питання, які допомагають обрати:

- **Потрібен поліморфізм** (виклик має залежати від справжнього типу об'єкта)? Extension не
  підходить: він статичний.
- **Потрібен стан** (поля)? Extension і extension type не підходять: полів у них немає.
- **Потрібна перевірка в рантаймі** (`is`, `switch` за типом)? Extension type не підходить: він
  стирається.
- **Тип чужий** (`String`, клас із пакета)? Mixin у нього не підмішати — extension.

## Як це влаштовано всередині

**Mixin application — справжній клас.** `class C extends Base with A, B` компілятор
розгортає в анонімні класи `Base&A extends Base` і `Base&A&B extends Base&A` (з копіями
членів `A` і `B`), а `C extends Base&A&B`. Тому `super` у mixin — звичайний `super` того
проміжного класу, а `C is A` — звичайна перевірка підтипу. Звідси й правило: у mixin
немає конструкторів — проміжний клас отримує конструктори-«пересилання» від `Base`.

**Extension method — статична функція.** `extension StringParsing on String` з методом
`toIntOrNull` компілюється приблизно в `int? StringParsing_toIntOrNull(String this)`. Виклик
`s.toIntOrNull()` — розв'язання імені компілятором: член класу? ні; доступні extensions
для статичного типу `String`? один, найспецифічніший — підставити. У рантаймі нічого не
лишається, тому `dynamic` і рефлексія його не бачать.

**Extension type — тип лише для компілятора.** Після перевірки типів кожен `UserId`
замінюється на `int`, методи — на статичні функції, як у extensions. Конструктор
`UserId(42)` компілюється в `42` (factory — у виклик функції, що повертає значення).
Перевірки `is`/`as` у рантаймі перевіряють представлення. Звідси й обмеження: немає полів
(зберігати ніде), немає перевизначення (немає віртуальної таблиці), немає надійного `is`.

## Типові помилки

**1. Чекати поліморфізму від extension.**

```dart
extension on Animal { String get sound => '...'; }
extension on Dog { String get sound => 'woof'; }
final List<Animal> zoo = [Dog()];
print(zoo.first.sound); // ...
```

Статичний тип елемента — `Animal`. Потрібен поліморфізм — оголоси метод у класі й
перевизнач у нащадку.

**2. Викликати extension на `dynamic` (часто — на результаті `jsonDecode`).**

```dart
final data = jsonDecode(body); // dynamic
data['name'].capitalize();     // NoSuchMethodError at run time
```

Спершу дай значенню тип: `(data['name'] as String).capitalize()` або патерн з уроку 14.

**3. Сплутати порядок mixins.** `class Repo extends Storage with Logging, Caching`
логує лише промахи кешу, а `with Caching, Logging` — кожен виклик. Помилки компіляції
немає; поведінка різна. Правило: правий mixin — зовнішній шар, його викличуть першим.

**4. Підмішувати звичайний клас.** `class Tool with Helper {}` при `class Helper` — з Dart 3
помилка `can't be used as a mixin because it's neither a mixin class nor a mixin`. Оголоси
`mixin Helper` (або `mixin class`, якщо він потрібен і як клас).

**5. Вважати extension type перевіркою в рантаймі.**

```dart
extension type UserId(int value) {}
void handle(Object? x) {
  if (x is UserId) print('user'); // true for ANY int
}
```

Якщо тип має розрізнятися в рантаймі, потрібен клас.

**6. Зберігати стан в extension.** `Extensions can't declare instance fields`. Якщо
дуже треба прив'язати дані до чужого об'єкта — `Expando` з `dart:core` (рідко), але зазвичай
це знак, що потрібен клас-обгортка.

## Контрольні запитання

1. Чим `class Duck with Swimmer` відрізняється від `class Duck implements Swimmer`?
2. Що надрукує код?

   ```dart
   class Base { String f() => 'Base'; }
   mixin X on Base { @override String f() => 'X>${super.f()}'; }
   mixin Y on Base { @override String f() => 'Y>${super.f()}'; }
   class Z extends Base with Y, X { @override String f() => 'Z>${super.f()}'; }
   void main() => print(Z().f());
   ```

3. Навіщо mixin'у `on`? Що зламається, якщо прибрати `on Storage` у `Caching` з уроку?
4. Чому в Dart 3 звичайний клас більше не можна підмішати через `with`? Що зробити автору
   класу, якщо він хоче це дозволити?
5. Два mixin в одному `with` оголошують метод `save()`. Який викличеться? Як викликати другий?
6. Чому extension-метод не можна викликати на `dynamic`? Як викликати, якщо значення все-таки
   `dynamic`?
7. Що надрукує код?

   ```dart
   class A { String who() => 'A.who'; }
   extension on A { String who() => 'ext'; String hi() => 'ext.hi'; }
   void main() {
     final a = A();
     print(a.who());
     print(a.hi());
   }
   ```

8. Чому в extensions і extension types не буває полів?
9. `extension type UserId(int value) {}`. Що повернуть `UserId(5).runtimeType`,
   `(5 as Object?) is UserId` і чому?
10. Чим extension type з `implements int` відрізняється від extension type без `implements`?
11. Обери інструмент і обґрунтуй: (а) метод `toTitleCase()` для `String`; (б) спільна логіка
    підписників (`addListener`, `notifyListeners`) для десятка непов'язаних класів; (в) тип
    `Price` поверх `int` центів, щоб не додати ціну до кількості; (г) повторюваний кеш
    поверх методів будь-якого `Repository`.
12. Знайди проблему: у бібліотеці оголошено `extension type AdminToken(String value)`, і
    функція `deleteAll(AdminToken t)` вважає, що сам тип гарантує, що токен перевірено.
13. Чому `List<Celsius>` можна привести до `List<double>` без копіювання, а
    `List<UserIdClass>` (клас-обгортку) до `List<int>` — ні?

## Вправи

Заготовки — у `exercises/lib/lesson_10/`, тести — `exercises/test/lesson_10_test.dart`.

### 1. ★ Підписники — `observable.dart`

`mixin Observable` з `addListener`, `removeListener`, `notifyListeners` і два непов'язані
класи, які його використовують: `Counter` і `Document`.

```bash
dart test test/lesson_10_test.dart --name "exercise 1"
```

Підказки: у mixin може бути приватне поле зі списком функцій; слухач може видалити
себе під час розсилки — яким списком тоді йти? (`List.of`).

### 2. ★★ Передбач — `predict.dart`

Порядок шарів за двох mixins, член класу проти mixin, вибір extension за статичним типом,
явне застосування extension і виклик через `dynamic`. Впиши відповіді в `expected()`.

```bash
dart test test/lesson_10_test.dart --name "exercise 2"
```

Підказки: розділи «Лінеаризація», «Статична диспетчеризація», «Чому не працює через
`dynamic`».

### 3. ★★ Extensions — `extensions.dart`

`capitalize` і `toSnakeCase` для `String`, `isNullOrBlank` для `String?`, `sum` і `average`
для `Iterable<int>`, generic `chunked` для `List<T>`.

```bash
dart test test/lesson_10_test.dart --name "exercise 3"
```

Підказки: усередині extension на `String?` `this` не звужується до `String` — скопіюй у
локальну змінну; `replaceAllMapped` з `RegExp('[A-Z]')`; `sublist` і collection `for`
з уроку 06.

### 4. ★★ Extension types — `units.dart`

`Email` з приватним конструктором представлення й валідувальною `factory`, `Meters` з
операторами. Тест перевіряє й те, що в рантаймі `Email` — це рядок.

```bash
dart test test/lesson_10_test.dart --name "exercise 4"
```

Підказки: розділ «Конструктори, валідація, `implements`»; рівно один `@` — порівняй
`indexOf` і `lastIndexOf` або пошукай другий.

### 5. ★★★ Спроєктуй шари сховища — `storage.dart`

Дано `Storage` і `MemoryStorage`. Напиши `mixin Caching on Storage` (кешує результати
`read`, зокрема відсутні ключі; `write` тримає кеш актуальним; `invalidate`)
і `mixin Logging on Storage` (лог викликів, які до нього дійшли). Наприкінці файлу два класи
застосовують їх у різному порядку, і тести чекають різного логу.

```bash
dart test test/lesson_10_test.dart --name "exercise 5"
```

Підказки:
- кожен mixin викликає наступний шар лише через `super` — тоді їх можна переставляти;
- намалюй ланцюжок `MemoryStorage ← ... ← ...` для обох класів (розділ «Лінеаризація»);
- кеш із `null`-значеннями: `Map<String, String?>` і `putIfAbsent` розрізняють «немає ключа» і
  «ключ із `null`».

## Далі

- [Mixins](https://dart.dev/language/mixins)
- [Extension methods](https://dart.dev/language/extension-methods)
- [Extension types](https://dart.dev/language/extension-types)

Перед уроком 11 переконайся, що можеш:

- [ ] намалювати ланцюжок суперкласів для `class C extends B with M1, M2` і передбачити
      результат ланцюжка `super`-викликів;
- [ ] пояснити, навіщо `on` і чому звичайний клас не можна підмішати в Dart 3;
- [ ] пояснити, у що компілюється extension-метод і чому він не працює через
      `dynamic`;
- [ ] сказати, що з extension type лишається в рантаймі і що з цього випливає для `is`;
- [ ] обрати між mixin, extension, extension type і класом для нової задачі.
