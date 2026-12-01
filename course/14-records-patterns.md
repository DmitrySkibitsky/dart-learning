# 14. Записи та патерни

> **Після уроку ти зможеш:**
> - повертати кілька значень записом (record) і розбирати його деструктуризацією;
> - писати `switch`-вирази з усіма видами патернів (patterns): константи, змінні, списки, мапи,
>   записи, об'єкти, `?`, `!`, `as`, `||`, `&&`, порівняння та `when`;
> - перевіряти форму даних із JSON одним патерном замість десятка `is` і `containsKey`;
> - спиратися на перевірку вичерпності для enum, `bool` і sealed-класів.
>
> **Треба знати:** null safety (урок 04), колекції (06), sealed (11), enums (12), дженерики (13).

Записи й патерни з'явилися в **Dart 3.0** (травень 2023). Туторіали, старші за цю версію, пишуть
`Map<String, dynamic>` з ручними `if (json['name'] is String)` і класи-обгортки заради повернення
двох значень — тепер це зайве.

## Навіщо це

Дві задачі, які в будь-якій мові розв'язуються незграбно.

**Повернути кілька значень.** У PHP повертають масив `['min' => 1, 'max' => 5]` або `[$min,
$max]` і розбирають `[$min, $max] = f()`; типів немає. У JS/TS — об'єкт або кортеж
`[number, number]`, розбір `const { min, max } = f()`. У Dart до 3.0 доводилося заводити клас
заради кожної пари. Тепер — запис `(int, int)` або `({int min, int max})` зі статичними типами.

**Розібрати дані за формою.** «Якщо це мапа, у ній `name` — рядок, `tags` — список, і його перший
елемент…» У PHP і JS це драбинка з `isset`/`typeof`/`Array.isArray`. Патерн описує очікувану
форму цілком, перевіряє її і відразу дістає значення у змінні:

```dart
Object json = {'name': 'Ann', 'tags': ['a', 'b']};
if (json case {'name': String n, 'tags': [String first, ...]}) {
  print('$n $first');
}
```

```
Ann a
```

> 🔁 **У JS/PHP/Vue:** деструктуризація в JS (`const [a, b] = arr`, `const {x} = obj`) — лише
> мала частина патернів Dart. Найближче до патернів — `match` у PHP 8, але `match` порівнює тільки
> значення. Патерн у Dart водночас **перевіряє** тип і форму та **зв'язує** змінні; якщо значення
> не підходить, він просто не спрацьовує (у `switch`, `if-case`), а не мовчки дає `undefined`.

## Записи

```dart
void main() {
  final r = (1, 'a', flag: true);
  print(r);
  print(r.$1);
  print(r.$2);
  print(r.flag);
  print(r.runtimeType);
}
```

```
(1, a, flag: true)
1
a
true
(int, String, {bool flag})
```

- Запис — **анонімний незмінний набір** значень. Поля бувають позиційні (`$1`, `$2`, … з одиниці)
  та іменовані.
- Тип запису пишеться так само, як літерал: `(int, String, {bool flag})`. Іменовані поля — у
  фігурних дужках.
- Запис з одним позиційним полем потребує коми: `(1,)` — запис типу `(int)`, а `(1)` — просто
  число в дужках.
- Поля запису змінити не можна, методів додати не можна. Це дані, а не об'єкт із поведінкою.
- Звернення до неіснуючого поля — помилка компіляції: `The getter '$3' isn't defined for the
  type '(int, int)'.`

### Структурна типізація та рівність

Тип запису визначається **формою**: кількістю позиційних полів, їхніми типами, іменами й типами
іменованих. Два записи `(int, int)`, створені в різних бібліотеках, мають один тип. Оголошувати
його не треба; якщо форма довга, дай їй ім'я через `typedef`:

```dart
typedef User = ({String name, int age, List<String> tags});
```

Рівність записів — **за значенням**, поле за полем:

```dart
void main() {
  print((1, 2) == (1, 2));
  print((x: 1, y: 2) == (y: 2, x: 1));
  print((1, 2).hashCode == (1, 2).hashCode);
  print(([1], 2) == ([1], 2));
  final list = [1];
  print((list, 2) == (list, 2));
}
```

```
true
true
true
false
true
```

Порядок іменованих полів не має значення. А от поле-список порівнюється **своїм** `==`, і для
`List` це порівняння посилань: два різні літерали `[1]` не рівні. Запис не порівнює глибоко — він
лише застосовує `==` до кожного поля.

> ⚠️ **Нюанс.** Ідентичність записів (`identical`) не гарантована: середовище може копіювати й
> перепаковувати записи як завгодно. `identical((1, 2), (1, 2))` у VM дає `false`. Порівнюй записи
> тільки через `==`.

Оскільки рівність і `hashCode` — за значенням, записи зручні як **складені ключі**:

```dart
final counts = <(int, int), String>{(0, 0): 'origin'};
print(counts[(0, 0)]);
```

```
origin
```

### Повернення кількох значень

```dart
(int, int) minMax(List<int> xs) {
  var lo = xs.first, hi = xs.first;
  for (final x in xs) {
    if (x < lo) lo = x;
    if (x > hi) hi = x;
  }
  return (lo, hi);
}

({String name, int age}) parseUser(String s) {
  final parts = s.split(':');
  return (name: parts[0], age: int.parse(parts[1]));
}

void main() {
  final (lo, hi) = minMax([3, 1, 4, 1, 5]);
  print('$lo $hi');
  final (:name, :age) = parseUser('Ann:31');
  print('$name $age');
}
```

```
1 5
Ann 31
```

Коли обирати запис, а коли клас:

| Запис | Клас |
|--------|-------|
| Короткоживучий результат функції, ключ мапи, пара значень усередині модуля | Поняття предметної області, яке живе довго й передається між шарами |
| Потрібні лише форма й рівність за значенням | Потрібні методи, інваріанти в конструкторі, `toJson`, документація полів |
| Позиційні поля, коли зміст очевидний (`(lo, hi)`) | Ім'я типу допомагає читати код і шукати використання |

Якщо запис із позиційними полями починає читатися як `result.$3`, час дати полям імена або
зробити клас.

## Деструктуризація

Патерн ліворуч від `=` розбирає значення праворуч і оголошує змінні:

```dart
void main() {
  final (first, _) = (10, 20);           // _ ignores a field
  print(first);
  final (:x, :y) = (x: 1, y: 2);         // :x is short for x: x
  print(x + y);
  final [a, b, ...rest] = [1, 2, 3, 4];
  print('$a $b $rest');
  final DateTime(:year, :month) = DateTime(2026, 12, 1);
  print('$year-$month');
}
```

```
10
3
1 2 [3, 4]
2026-12
```

Деструктурувальне **присвоєння** (без `final`/`var`) змінює наявні змінні. Права частина
обчислюється повністю до присвоєння, тому обмін значеннями пишеться без тимчасової змінної:

```dart
var a = 1, b = 2;
(a, b) = (b, a);
print('$a $b');
```

```
2 1
```

І в циклах `for-in`:

```dart
final map = {'a': 1, 'b': 2};
for (final MapEntry(:key, :value) in map.entries) {
  print('$key=$value');
}
for (final (index, value) in ['x', 'y'].indexed) {
  print('$index: $value');
}
```

```
a=1
b=2
0: x
1: y
```

> ⚠️ **Нюанс.** В оголошенні патерн зобов'язаний збігтися: гілки «інакше» тут немає. Невідповідність
> типів — помилка компіляції:
>
> ```dart
> final (x, y) = (1, 2, 3); // error on purpose
> ```
>
> ```
> Error: The matched value of type '(int, int, int)' isn't assignable to the required type
> '(Object?, Object?)'.
> ```
>
> Але довжини списку компілятор не знає, тож `final [c, d] = [1, 2, 3];` компілюється, а під час
> виконання падає: `StateError: Bad state: Pattern matching error`. Для даних, форма яких не
> гарантована, використовуй `if-case` або `switch`, а не оголошення.

## `switch`-вираз

```dart
sealed class Shape {}

class Circle extends Shape {
  Circle(this.r);
  final double r;
}

class Rect extends Shape {
  Rect(this.w, this.h);
  final double w, h;
}

double area(Shape s) => switch (s) {
  Circle(r: final r) => 3.14 * r * r,
  Rect(:final w, :final h) => w * h,
};

void main() {
  print(area(Circle(1)));
  print(area(Rect(2, 3)));
}
```

```
3.14
6.0
```

- `switch (x) { pattern => value, ... }` — **вираз**: дає значення, ставиться праворуч від `=>`,
  в аргумент, в інтерполяцію.
- Гілки через кому, без `case` і `break`.
- Мусить бути **вичерпним** (exhaustive): для будь-якого значення має знайтися гілка. Інакше —
  помилка компіляції (докладніше нижче).
- Гілки перевіряються **по черзі**; спрацьовує перша, що підходить.

`switch`-**інструкція** (statement) у Dart 3 теж приймає патерни і теж обходиться без `break`:
гілка не «проскакує» в наступну. Порожній `case` об'єднується з наступним:

```dart
void st(int n) {
  switch (n) {
    case 1:
    case 2:
      print('one or two');
    case 3:
      print('three');
  }
}
```

`st(1)` друкує `one or two`, `st(5)` — нічого: інструкція за `int` не зобов'язана бути повною, а
вираз — зобов'язаний.

## Усі види патернів

Одна функція, що показує майже всі:

```dart
String classify(Object? v) => switch (v) {
  null => 'null',
  0 => 'zero',
  int n when n < 0 => 'negative int $n',
  int() => 'positive int',
  double() && >= 0.0 && < 1.0 => 'unit double',
  double d => 'double $d',
  String(isEmpty: true) => 'empty string',
  String s => 'string "$s"',
  [] => 'empty list',
  [final only] => 'one: $only',
  [final first, ..., final last] => 'list $first..$last',
  {'type': 'user', 'name': String name} => 'user $name',
  (final a, final b) => 'pair $a $b',
  _ => 'other ${v.runtimeType}',
};
```

Для значень `null, 0, -5, 7, 0.5, 2.5, '', 'hi', [], [9], [1, 2, 3], {'type': 'user', 'name':
'Bo'}, (1, 2), {1}`:

```
null
zero
negative int -5
positive int
unit double
double 2.5
empty string
string "hi"
empty list
one: 9
list 1..3
user Bo
pair 1 2
other _Set<int>
```

Розберімо за видами.

### Константний патерн

`null`, `0`, `'user'`, `Status.draft`, `const [1, 2]` — збігається, якщо значення `==` константі.

> ⚠️ **Нюанс.** Голе ім'я в `case` — це **константа**, а не нова змінна. Якщо `limit` — звичайна
> змінна, буде помилка:
>
> ```dart
> var limit = 10;
> switch (n) {
>   case limit: // error on purpose
> }
> ```
>
> ```
> Error: Not a constant expression.
> ```
>
> Щоб порівняти зі змінною, використай guard: `case final x when x == limit`, або зроби її
> `const`. Щоб **зв'язати** значення з новою змінною, потрібен `final`, `var` або тип: `case
> final x`, `case int x`.

### Патерн змінної та wildcard

`int n`, `final n`, `var n`, `String s` — збігається, якщо значення має відповідний тип (без типу
— завжди), і зв'язує його зі змінною. Усередині гілки `n` уже має потрібний тип — перевірка й
приведення зроблені однією дією.

`_` — wildcard: збігається з усім, нічого не зв'язує. `int _` перевіряє тип, не зв'язуючи.

### Патерн об'єкта

`Circle(r: final r)`, `String(isEmpty: true)`, `DateTime(:year)` — перевіряє тип, а потім
зіставляє **гетери** об'єкта з вкладеними патернами. `:year` — скорочення для `year: var year`.
Підходить для будь-якого класу, не лише sealed: патерн викликає звичайні гетери.

`int()` — патерн об'єкта без полів, тобто просто перевірка типу.

Гетери викликаються не більше одного разу на весь `switch`, навіть якщо їх згадують кілька гілок:

```dart
class Noisy {
  int get value {
    print('value read');
    return 5;
  }
}

void main() {
  final r = switch (Noisy()) {
    Noisy(value: 1) => 'one',
    Noisy(value: 2) => 'two',
    Noisy(value: final v) => 'other $v',
  };
  print(r);
}
```

```
value read
other 5
```

### Патерн списку

`[]`, `[final only]`, `[a, b]`, `[first, ...]`, `[first, ..., last]`, `[_, ...final rest]`.

- Без `...` довжина має збігтися **точно**: `[_, _]` не збіжиться зі списком із трьох елементів.
- `...` (rest) — «скільки завгодно елементів»; `...final rest` збирає їх у список. Rest може бути
  лише один, у будь-якому місці.
- Перевіряється тип `List`, потім довжина, потім елементи.

### Патерн мапи

`{'type': 'user', 'name': String name}` — значення має бути `Map`, містити **ці** ключі, а значення
мають збігтися з вкладеними патернами.

- **Решта ключів ігнорується.** Мапа із зайвими полями збігається. Для JSON це саме те, що треба.
- Ключі — константи.
- Якщо ключа немає, патерн не збігається, навіть якщо вкладений патерн приймає `null`. Якщо ключ
  є зі значенням `null`, збігається `_`, але не `String name`:

```dart
String m(Map<String, Object?> j) => switch (j) {
  {'a': _} => 'has a',
  _ => 'no a',
};

void main() {
  print(m({'a': null}));
  print(m({'b': 1}));
  print(m({'a': 1, 'b': 2}));
}
```

```
has a
no a
has a
```

### Патерн запису

`(final a, final b)`, `(int x, String y)`, `(:final name, :final age)`, `(x: 0, y: _)`. Форма має
збігтися точно: кількість позиційних полів і набір імен.

Запис — зручний спосіб зробити `switch` **за кількома значеннями одразу**:

```dart
enum Light { red, amber, green }

String action(Light light, bool pedestrian) => switch ((light, pedestrian)) {
  (Light.green, false) => 'go',
  (Light.green, true) => 'wait for pedestrian',
  (Light.amber, _) => 'slow down',
  (Light.red, _) => 'stop',
};
```

Компілятор перевірить, що покрито всі 3 × 2 комбінації.

### `?` — null-check і `!` — null-assert

`final s?` збігається, якщо значення не `null`, і зв'язує його вже з не-nullable типом:

```dart
int? maybe = 3;
if (maybe case final m?) print('got $m');

final items = ['a', null, 'b'];
final present = [
  for (final item in items)
    if (item case final s?) s.toUpperCase(),
];
print(present);
```

```
got 3
[A, B]
```

`x!` у патерні означає «я певен, що тут не `null`»: на `null` він кидає виняток, а не пропускає
гілку. Як оператор `!` з уроку 04:

```
_TypeError: Null check operator used on a null value
```

Використовуй `?` у `switch`/`if-case`, де є інші гілки; `!` — в оголошеннях, де `null` означає
помилку програми.

### `as` — приведення

`(n as int, s as String)` — приводить значення і **кидає** виняток, якщо тип не той. Це не
перевірка, а твердження:

```dart
(Object, Object) pair = (1, 'a');
final (n as int, s as String) = pair;
print('$n $s');
final (k as String, _) = pair; // throws
```

```
1 a
_TypeError: type 'int' is not a subtype of type 'String' in type cast
```

У `switch` замість `as` майже завжди потрібен патерн змінної з типом (`int n`): він не кидає
винятку, а просто не збігається.

### `||` і `&&`

- `p1 || p2` — збігається, якщо збігся будь-який. Обидві сторони мусять зв'язувати **ті самі**
  змінні одного типу:

  ```dart
  int i || double i when i > 100 => 'big', // error on purpose
  ```

  ```
  Error: Variable pattern 'i' doesn't have the same type or finality in all cases.
  ```

- `p1 && p2` — збігається, якщо збіглися обидва; доступні змінні з обох сторін.
  `Move() && final move` перевіряє тип і заразом зв'язує все значення.

### Порівняння (relational)

`< 0`, `>= 0 && < 1`, `== 'x'`, `!= null`. Порівняння викликає оператор значення, тож статичний
тип мусить мати цей оператор:

```dart
String h(double v) => switch (v) {
  < 0 => 'neg',
  >= 0 && < 1 => 'unit',
  _ => 'big',
};
```

Якщо значення має тип `Object?`, спершу звуж тип: `double() && >= 0.0 && < 1.0`. Без цього —
помилка `The method '>=' isn't defined for the type 'Object'.`

### Guard: `when`

`int n when n < 0` — патерн збігся, **і** умова істинна. Умова — звичайний вираз, у ньому видно
зв'язані змінні. Якщо умова хибна, перевіряється наступна гілка.

> ⚠️ **Нюанс.** Guard не бере участі в перевірці вичерпності: компілятор не аналізує довільні
> умови.
>
> ```dart
> String sign(int n) => switch (n) {
>   int x when x > 0 => 'positive',
>   int x when x <= 0 => 'not positive', // error on purpose: not exhaustive
> };
> ```
>
> ```
> Error: The type 'int' is not exhaustively matched by the switch cases since it doesn't
> match 'int()'.
> ```
>
> Останню гілку пиши без guard'а: `_ => 'not positive'`.

## `if-case`

Коли гілка одна, `switch` громіздкий. `if (value case pattern)` перевіряє один патерн і зв'язує
змінні лише всередині `if`:

```dart
Object v = 'text';
if (v case String s when s.length > 3) print('long string $s');
```

```
long string text
```

`case` — не вираз: не можна написати `print(x case [_, _])` чи `final ok = x case ...`. Він живе
тільки в `if (... case ...)`, в елементах колекцій (`if (item case final s?)`) і в `switch`.

Де взагалі можна писати патерни: гілки `switch`-інструкції та виразу, `if-case`, оголошення змінних
(`final (a, b) = ...`), деструктурувальне присвоєння, `for-in`, `if-case` усередині літералів
колекцій. Параметри функцій патернами не розбираються.

## Вичерпність

`switch`-вираз зобов'язаний бути повним. `switch`-інструкція зобов'язана бути повною, якщо тип
значення **вичерпний**:

- `bool` (`true`, `false`);
- enum (усі значення, урок 12);
- sealed-клас (усі прямі підтипи, урок 11);
- `T?` — `T` плюс `null`;
- запис і `FutureOr<T>` з вичерпних частин.

Для `int`, `String`, `Object` перелічити значення неможливо, потрібен `_` або `default`.

Додамо до `Shape` третій підтип і залишимо `area` як була:

```dart
class Square extends Shape {
  Square(this.side);
  final double side;
}

double area(Shape s) => switch (s) { // error on purpose
  Circle(:final r) => 3.14 * r * r,
  Rect(:final w, :final h) => w * h,
};
```

```
Error: The type 'Shape' is not exhaustively matched by the switch cases since it doesn't
match 'Square()'.
```

Компілятор повідомляє **приклад** непокритого значення: `Square()`, `Status.archived`, `int()`.
Саме заради цього й пишуть `sealed`: додав підтип — отримав список місць, де його треба обробити.

Вичерпність враховує вкладеність. Для узагальненого sealed-класу:

```dart
sealed class Result<T> {}
final class Ok<T> extends Result<T> {
  Ok(this.value);
  final T value;
}
final class Err<T> extends Result<T> {
  Err(this.message);
  final String message;
}

String describe(Result<int> r) => switch (r) {
  Ok(value: 0) => 'zero',
  Ok(:final value) when value < 0 => 'negative $value',
  Ok(:final value) => 'ok $value',
  Err(:final message) => 'error: $message',
};
```

`Ok(value: 0)` покриває не всі `Ok`, гілка з guard'ом не рахується, і лише `Ok(:final value)`
закриває `Ok` повністю. Якщо її прибрати, компілятор точно назве непокрите значення:

```
Error: The type 'Result<int>' is not exhaustively matched by the switch cases since it
doesn't match 'Ok<int>(value: int())'.
```

Є й зворотна перевірка: гілку, яку вже покрили попередні (наприклад, `int n when n < 0` після
`int()`), аналізатор позначає попередженням `This case is covered by the previous cases.`

> 🔁 **У JS/PHP/Vue:** у TypeScript перевірку повноти роблять трюком з `never` у `default`
> (`const _exhaustive: never = x`), і працює вона лише для union-типів. У PHP `match` кидає
> `UnhandledMatchError` під час виконання. У Dart це вбудовано й працює з вкладеними патернами.

## Як це влаштовано всередині

**Запис** — значення зі статично відомою формою. Компілятор знає кількість і типи полів, тому
`r.$1` — пряме звернення, а не пошук за іменем, як у JS-об'єкті. Тип запису ні від чого не
успадковується, крім `Record` (і `Object`), і порівнюється структурно. Специфікація навмисно не
визначає ідентичність записів: так компілятор може не виділяти під запис об'єкт у купі, а
передавати поля напряму (наприклад, при `return (a, b)` з негайною деструктуризацією). Тому
`identical` для записів нічого не гарантує.

**Патерн** — це водночас перевірка і зв'язування. Компілятор перетворює `switch` на послідовність
перевірок: тип (`is`), довжина списку, наявність ключа, виклик гетера, порівняння. Проміжні
результати (значення гетера, `list.length`, `map[key]`) кешуються на весь `switch` — звідси один
виклик `value` у прикладі з `Noisy`.

**Вичерпність** обчислюється над «просторами» значень. Тип `Shape` — це об'єднання
`Circle | Rect | Square` (завдяки `sealed` компілятор знає їх усі в бібліотеці). Кожна гілка без
guard'а віднімає з простору те, що покриває. Якщо наприкінці щось лишилося, компілятор будує
приклад залишку й видає помилку. Гілки з `when` нічого не віднімають. Тому:

- `bool`, enum, sealed, `null` — скінченні об'єднання, їх можна вичерпати переліком;
- `int` і `String` — нескінченні, вичерпати їх може лише патерн типу цілком (`int()`, `_`);
- запис — добуток: `(Light, bool)` містить 6 комбінацій, і `(Light.amber, _)` віднімає дві з них.

**Refutable та irrefutable.** У `switch` і `if-case` патерн може не збігтися (refutable) — тоді
пробується наступна гілка. В оголошенні (`final (a, b) = ...`) гілки «інакше» немає, тому
компілятор вимагає, щоб патерн збігався за типом; решта перевірок під час виконання (довжина
списку) кидає `StateError`.

## Типові помилки

**1. Голе ім'я в `case` замість змінної.**

```dart
case limit:      // compares with a constant named limit
case final x:    // binds any value to x
```

Не-константна змінна в `case` — помилка `Not a constant expression.` Порівняння зі змінною — через
`when`.

**2. Guard в останній гілці.** `switch` перестає бути вичерпним, помилка `The type 'int' is not
exhaustively matched...`. Остання гілка — без `when`.

**3. `_` у `switch` за sealed чи enum «про всяк випадок».** Новий підтип мовчки потрапляє в `_`.
Перелічуй усі варіанти.

**4. Очікувати глибокої рівності записів.** `(name: 'Ann', tags: ['a']) == (name: 'Ann', tags:
['a'])` — `false`: списки порівнюються за посиланням. У тестах порівнюй поля окремо або
використовуй клас із власним `==` (урок 15).

**5. Деструктуризація неперевірених даних оголошенням.** `final [a, b] = parts;` за трьох частин
падає з `Bad state: Pattern matching error`. Використовуй `if (parts case [final a, final b])` або
`switch` із гілкою для помилки.

**6. `as` у патерні замість перевірки типу.** `case final x as String` кидає виняток на не-рядку;
`case String x` просто не збігається.

**7. Порівняння в `Object?`.** `case >= 0` для значення `Object?` не компілюється. Спершу
`int() && >= 0` або `int n when n >= 0`.

**8. Порядок гілок.** Гілки перевіряються згори донизу. `int()` перед `int n when n < 0` робить
другу недосяжною (попередження `This case is covered by the previous cases.`); загальні патерни
став нижче за часткові.

## Контрольні запитання

1. Чим запис відрізняється від класу? Назви два випадки, де краще запис, і два, де краще клас.
2. Що надрукує код?

   ```dart
   print((a: 1, b: 2) == (b: 2, a: 1));
   print((1, [2]) == (1, [2]));
   print((1,).runtimeType);
   ```

3. Чому `final [a, b] = [1, 2, 3];` компілюється, а `final (a, b) = (1, 2, 3);` — ні?
4. Що вийде з `switch (x) { case limit: ... }`, якщо `limit` — `var limit = 10`? А якщо
   `const limit = 10`? Як порівняти з не-константною змінною?
5. Що надрукує код?

   ```dart
   String f(Object? v) => switch (v) {
     [_, _] => 'two',
     [_, ...] => 'many',
     {'id': _} => 'id',
     _ => 'other',
   };
   print(f([1]));
   print(f([1, 2, 3]));
   print(f({'id': null}));
   print(f({'ID': 1}));
   ```

6. Чим відрізняються патерни `final s?`, `final s!` і `final s as String`? Коли який
   використовувати?
7. Чому гілки з `when` не враховуються в перевірці вичерпності? Як виправити switch з уроку, де
   `int x when x > 0` і `int x when x <= 0` не компілюється?
8. Які типи вважаються вичерпними? Чому `switch`-інструкцію за `int` можна писати без `default`, а
   `switch`-вираз — ні?
9. Знайди помилку:

   ```dart
   String size(num n) => switch (n) {
     int i || double i when i > 100 => 'big',
     _ => 'small',
   };
   ```

10. Чому записи придатні як ключі `Map`, а покладатися на `identical` для них не можна?
11. Ти розбираєш JSON-відповідь `{"user": {"name": "Ann", "roles": ["admin"]}}`. Напиши `if-case`,
    який дістає ім'я та першу роль, і поясни, що станеться, якщо в мапі є зайві поля.
12. До sealed `Shape` додали підтип `Triangle`. Що станеться з `switch`-виразами за `Shape` без
    `_`, а що — з виразами з `_`? Який варіант кращий і чому?
13. Де в Dart можна писати патерни? Чи можна розібрати запис просто в параметрі функції?

## Вправи

Усі файли — в `exercises/lib/lesson_14/`, тести — `exercises/test/lesson_14_test.dart`.

### 1. ★ Передбач вивід — `predict.dart`

Функція `kind` — `switch` з патернами різних видів, `demo()` викликає її на різних значеннях і
порівнює записи. Впиши вивід рядок за рядком.

```bash
dart test test/lesson_14_test.dart --name "exercise 1"
```

Підказки: порядок гілок; точна довжина списку без `...`; що патерн мапи робить із зайвими
ключами та зі значенням `null`; як записи порівнюють поля.

### 2. ★ Записи — `records.dart`

`stats` повертає іменований запис, `splitOnce` — позиційний або `null`, `countPairs` використовує
записи як ключі мапи.

```bash
dart test test/lesson_14_test.dart --name "exercise 2"
```

Підказки: `indexOf` і `substring`; літерал запису з іменованими полями; у `countPairs` ключ —
запис із двох сусідів.

### 3. ★★ JSON і патерни — `json_user.dart`

`parseUser` перевіряє форму мапи одним патерном мапи з вкладеними патернами типів і порівнянь та
повертає запис `User` або `null`.

```bash
dart test test/lesson_14_test.dart --name "exercise 3"
```

Підказки: `int age && >= 0 && <= 150`; `when` для непорожнього імені; `tags` необов'язкові —
окремий `switch` за мапою з трьома гілками (є й підходить, є й не підходить, немає); `31.0` — не
`int`; тест перевіряє, що `tags` — справжній `List<String>` (урок 13).

### 4. ★★★ Sealed і вичерпний switch — `expr.dart`

Дерево виразів `Num`, `Add`, `Mul`, `Neg` уже оголошене. Напиши `evaluate`, `show` (мінімум дужок)
і `simplify` (згортання констант і нейтральних елементів знизу вгору) — кожну як `switch` за
`Expr` без `_` на верхньому рівні.

```bash
dart test test/lesson_14_test.dart --name "exercise 4"
```

Підказки: вкладені патерни об'єктів `Add(left: Num(value: 0), right: final x)`; правила з
однаковим результатом об'єднуються через `||` (змінні з обох боків однакові); `simplify` спершу
спрощує дітей, потім застосовує правило до нового вузла — винеси правило в окрему функцію.

### 5. ★★★ Спроєктуй API — `robot.dart`

Тест перевіряє лише `runScript`. Усередині спроєктуй sealed-ієрархію `Command` (які підтипи, які
поля), розбір рядка в команду патерном списку і застосування команди вичерпним `switch`. Подумай,
що зберігати для `undo`.

```bash
dart test test/lesson_14_test.dart --name "exercise 5"
```

Підказки: `line.trim().split(RegExp(r'\s+'))`; `['say', ...final words]`; розбір двох чисел —
`switch` за записом `(int.tryParse(a), int.tryParse(b))` з `(final x?, final y?)`; `lines.indexed`
дає номер рядка.

## Далі

- [Records](https://dart.dev/language/records)
- [Patterns](https://dart.dev/language/patterns) і
  [Pattern types](https://dart.dev/language/pattern-types)
- [Branches: switch і exhaustiveness](https://dart.dev/language/branches)
- [Class modifiers: sealed](https://dart.dev/language/class-modifiers#sealed)

Перед наступним уроком переконайся, що:

- [ ] повертаєш кілька значень записом і знаєш, коли час робити клас;
- [ ] розумієш, що рівність записів — поле за полем, але не глибока;
- [ ] читаєш і пишеш усі види патернів і знаєш, де вони не кидають винятків, а де кидають (`!`,
      `as`, оголошення);
- [ ] знаєш, які типи вичерпні і чому `when` та `_` послаблюють перевірку;
- [ ] перевіряєш форму JSON патерном мапи замість ланцюжка `is`.
