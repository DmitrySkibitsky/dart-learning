# 05. Функції й замикання

> **Після уроку ти зможеш:** оголошувати функції з обов'язковими, необов'язковими
> позиційними та іменованими параметрами й обирати між ними; записувати типи функцій і
> давати їм імена через `typedef`; передавати функції як значення, зокрема tear-off
> методів і конструкторів; передбачити, що побачить замикання, створене в циклі; написати
> лінивий генератор `sync*` і пояснити, коли виконується його тіло.
> **Треба знати:** уроки 02–04 (типи, оператори, null safety).

## Навіщо це

У JS функції — значення першого класу, і ти постійно передаєш їх у `map`, `filter`,
обробники подій і `computed`. У PHP те саме з'явилося пізніше (`Closure`, `fn () =>`,
`callable`), з особливостями на кшталт `use ($x)` для захоплення змінних.

У Dart функції теж значення, і на цьому побудовано весь Flutter: `onPressed: () {...}`,
`builder: (context) => ...`, `itemBuilder: (context, index) => ...`. Відмінностей від JS три:

1. **Функції мають типи**, і вони перевіряються: `int Function(String)` не можна передати туди, де
   чекають `void Function(int)`.
2. **Параметри багатші**: іменовані параметри вбудовані в мову (у JS їх імітують об'єктом
   `{ a, b }`), з `required` і значеннями за замовчуванням.
3. **Замикання захоплюють змінні, а не значення**, і в `for` на кожній ітерації створюється
   нова змінна, — як `let` у JS, але без пастки старого `var`.

## Оголошення функції

```dart
int add(int a, int b) {
  return a + b;
}

int addShort(int a, int b) => a + b;
```

`=> вираз` — скорочення для `{ return вираз; }`. Лише для **одного виразу**:
`if`, `for` і кілька інструкцій після `=>` не пишуть (а `?:`, `switch`-вираз і
каскади — можна, це вирази).

Тип результату можна не писати, але у функції верхнього рівня він тоді буде `dynamic`, і
виклик `foo().anything` скомпілюється, а впаде під час роботи. Набір `recommended` позначає
такі функції: `Missing type annotation. - strict_top_level_inference`. Функція, яка нічого не повертає, —
`void`.

## Параметри

Три види параметрів:

```dart
String describe(String name, [int? age, String country = 'unknown']) =>
    '$name, ${age ?? '?'}, $country';

String connect(String host, {int port = 80, bool secure = false, required String user}) =>
    '$user@$host:$port secure=$secure';

void main() {
  print(describe('Ann'));
  print(describe('Ann', 30));
  print(describe('Ann', 30, 'NL'));
  print(connect('db', user: 'ann'));
  print(connect(user: 'bob', 'db', secure: true));
}
```

```text
Ann, ?, unknown
Ann, 30, unknown
Ann, 30, NL
ann@db:80 secure=false
bob@db:80 secure=true
```

| Вид | Синтаксис | Під час виклику |
|-----|-----------|------------|
| обов'язковий позиційний | `String name` | завжди, за порядком |
| необов'язковий позиційний | `[int? age, String country = 'unknown']` | можна пропустити з кінця |
| іменований | `{int port = 80, required String user}` | за іменем, у будь-якому порядку |

- Необов'язковий параметр має бути nullable або мати значення за замовчуванням (урок 04).
- `required` робить іменований параметр обов'язковим.
- Іменовані аргументи можна писати в будь-якому місці виклику, навіть перед позиційними
  (`connect(user: 'bob', 'db', ...)`, з Dart 2.17).
- **Не можна** змішувати `[...]` і `{...}` в одній функції:

```dart
void a(int x, [int y = 0], {int z = 0}) {}
```

```text
error - errs.dart:1:26 - Expected to find ')'. - expected_token
```

Як обирати:

- Обов'язкові позиційні — для одного-двох параметрів, зміст яких очевидний з імені
  функції: `add(a, b)`, `max(x, y)`.
- Іменовані — для всього іншого, особливо для прапорців. `connect('db', secure: true)`
  читається, `connect('db', 80, true)` — ні: що означає `true`?
- Необов'язкові позиційні — рідко; здебільшого в старому API (`substring(start, [end])`).

У Flutter майже всі параметри віджетів іменовані: `Padding(padding: ..., child: ...)`.

> 🔁 **У JS/PHP/Vue:** іменовані параметри Dart — це деструктуризація об'єкта в JS
> (`function connect(host, { port = 80, secure = false })`), але з перевіркою імен і типів
> компілятором. У PHP 8 є іменовані аргументи, але будь-який параметр можна передати і за
> іменем, і за позицією; у Dart вид параметра обирає автор функції.

### Значення за замовчуванням — лише константи

```dart
void b({List<int> items = []}) {}
void c({DateTime at = DateTime.now()}) {}
```

```text
error - errs.dart:2:27 - The default value of an optional parameter must be constant. - non_constant_default_value
error - errs.dart:3:23 - The default value of an optional parameter must be constant. - non_constant_default_value
```

Значення за замовчуванням обчислюється під час компіляції і одне на всі виклики. Тому
`items = const []` допустимо (незмінний список не зіпсуєш), а змінний `[]` — ні. Це
захищає від пастки Python, де змінний аргумент за замовчуванням спільний для всіх викликів.
Для «поточного часу за замовчуванням» роблять параметр nullable: `{DateTime? at}` і всередині
`final time = at ?? DateTime.now();`.

## Функції як значення

```dart
typedef IntOp = int Function(int);

int twice(int x) => x * 2;

int applyTo(IntOp f, int value) => f(value);

void main() {
  IntOp f = twice;
  print(f(21));
  print(applyTo((x) => x + 1, 41));
  print(applyTo(twice, 5));
  print(f.runtimeType);
  final words = ['b', 'a', 'c'];
  words.forEach(print);
  final upper = words.map((w) => w.toUpperCase()).toList();
  print(upper);
}
```

```text
42
42
10
(int) => int
b
a
c
[B, A, C]
```

- `(x) => x + 1` і `(x) { return x + 1; }` — **анонімні функції** (лямбди). Тип параметра
  виводиться з контексту: `applyTo` чекає `int Function(int)`, отже `x` — `int`.
- `twice` без дужок — сама функція як значення.

### Типи функцій і `typedef`

Тип функції записується як `ТипРезультату Function(ТипиПараметрів)`:

```dart
int Function(int)                      // один int на вході, int на виході
void Function()                        // без параметрів, без результату
bool Function(String, {int max})       // позиційний та іменований
String? Function(String value)         // ім'я параметра — лише для читабельності
```

`typedef` дає типу ім'я: `typedef Validator = String? Function(String value);`. Це просто
синонім, а не новий тип: будь-яка функція з відповідною сигнатурою — `Validator`.

Сумісність типів функцій перевіряється за правилом: функцію можна підставити, якщо вона
приймає **не менше** (параметри того самого типу або ширші) і повертає **не більше** (той самий
тип або підтип).

```dart
void Function(String) printer = (Object o) => print('object: $o'); // OK
printer('hi');
```

```text
object: hi
```

Функція, що приймає будь-який `Object`, впорається і з рядком. Навпаки — ні:

```dart
void Function(Object) handler = (String s) => print(s);
```

```text
error - A value of type 'void Function(String)' can't be assigned to a variable of type 'void Function(Object)'. ... - invalid_assignment
```

`handler(42)` передав би число функції, яка чекає рядок. Це називається
**контраваріантністю параметрів**, докладніше — в уроці 13.

> ⚠️ **Нюанс.** Тип `Function` (без сигнатури) — функція «будь-яка». Виклик через нього
> не перевіряється компілятором, як із `dynamic`:

```dart
void main() {
  Function loose = (int x) => x * 2;
  print(loose(2));
  print(loose('oops'));
}
```

```text
4
Unhandled exception:
type 'String' is not a subtype of type 'int' of 'x'
```

Пиши повний тип функції.

### Tear-off: метод або конструктор як значення

**Tear-off** («відривання») — посилання на наявну функцію, метод або конструктор без виклику.

```dart
class Point {
  Point(this.x, this.y);
  final int x;
  final int y;
  @override
  String toString() => 'Point($x, $y)';
}

void main() {
  final makePoint = Point.new;
  print(makePoint(1, 2));
  print(['1', '2'].map(int.parse).toList());
  final s = 'abc';
  final up = s.toUpperCase;
  print(up());
  print(identical(twice, twice));
  print(s.toUpperCase == s.toUpperCase);
  print(identical(s.toUpperCase, s.toUpperCase));
}
```

```text
Point(1, 2)
[1, 2]
ABC
true
true
false
```

- `int.parse` — статичний метод як функція: `map(int.parse)` замість `map((s) =>
  int.parse(s))`.
- `Point.new` — tear-off конструктора (з Dart 2.15). Іменований конструктор —
  `Point.origin`.
- `s.toUpperCase` — метод, прив'язаний до об'єкта `s` (bound method). У JS таке посилання
  втрачає `this`; у Dart об'єкт запам'ятовується.
- Tear-off функції верхнього рівня — той самий об'єкт. Tear-off методу створює новий об'єкт
  під час кожного звернення: два такі об'єкти **рівні** (`==`), але не **ідентичні**. Це важливо,
  коли функцію треба потім видалити зі списку слухачів: видалення шукає за `==`, тому
  `removeListener(onChange)` знайде `addListener(onChange)`, а от лямбду з
  `addListener(() => ...)` потім видалити нічим.

Лінтер `unnecessary_lambdas` пропонує tear-off замість лямбди, яка лише передає
аргументи далі: `words.forEach(print)` замість `words.forEach((w) => print(w))`.

## Лексична область видимості

Змінна видна в блоці `{ }`, де оголошена, і у вкладених блоках. Внутрішнє оголошення
приховує зовнішнє:

```dart
var level = 'top';

void main() {
  var level = 'main';
  {
    var level = 'block';
    print(level);
  }
  print(level);
  void inner() {
    print(level);
  }
  inner();
}
```

```text
block
main
main
```

Область видимості визначається **текстом програми**, а не місцем виклику: `inner` бачить
`level` з `main`, бо оголошена всередині `main`. Функції можна оголошувати всередині функцій
(локальні функції) — так ховають допоміжний код поряд із місцем використання.

На відміну від JS, немає «підняття» (hoisting) змінних: звернутися до локальної змінної до її
оголошення не можна.

## Замикання

**Замикання** (closure) — функція, яка користується змінними з навколишньої області
видимості й продовжує їх бачити, навіть коли ця область уже закінчилася.

```dart
int Function() makeCounter() {
  var count = 0;
  return () => ++count;
}

void main() {
  final a = makeCounter();
  final b = makeCounter();
  print(a());
  print(a());
  print(b());
}
```

```text
1
2
1
```

`makeCounter` завершилася, а `count` живе далі, бо на неї посилається повернена
функція. Кожен виклик `makeCounter` створює нову `count`, тому `a` і `b` незалежні.

Замикання захоплює **змінну**, а не її значення в момент створення:

```dart
void main() {
  var message = 'before';
  void show() => print(message);
  message = 'after';
  show();
}
```

```text
after
```

> 🔁 **У JS/PHP/Vue:** у JS так само. У PHP `function () use ($message)` копіює значення в
> момент створення, і тут надрукувалося б `before`; захоплення за посиланням — `use (&$message)`.
> Стрілкові функції PHP (`fn`) теж захоплюють за значенням.

### Замикання в циклах

```dart
void main() {
  final callbacks = <void Function()>[];
  for (var i = 0; i < 3; i++) {
    callbacks.add(() => print('for i = $i'));
  }
  for (final c in callbacks) {
    c();
  }

  final shared = <void Function()>[];
  var j = 0;
  while (j < 3) {
    shared.add(() => print('while j = $j'));
    j++;
  }
  for (final c in shared) {
    c();
  }
}
```

```text
for i = 0
for i = 1
for i = 2
while j = 3
while j = 3
while j = 3
```

У `for (var i = ...; ...; ...)` **на кожній ітерації створюється нова змінна `i`**
(ініціалізована значенням попередньої), і кожне замикання тримає свою. Так само поводиться
`for (final x in items)`. А `j` у `while` оголошена один раз, до циклу; усі три замикання тримають
ту саму змінну й читають її після циклу, коли вона вже 3.

> 🔁 **У JS/PHP/Vue:** `for (let i ...)` у JS працює як `for` у Dart. Знаменита пастка
> «усі обробники друкують 3» — це `for (var i ...)` у JS, де `var` одна на всю функцію.
> У Dart ця пастка можлива лише зі змінною, оголошеною поза циклом, як `j` вище.

У Flutter це трапляється постійно: `for (final item in items) ListTile(onTap: () =>
open(item))` — кожен обробник відкриє свій `item`.

## Рекурсія

```dart
int factorial(int n) => n <= 1 ? 1 : n * factorial(n - 1);

int depth(int n) => n == 0 ? 0 : 1 + depth(n - 1);

void main() {
  print(factorial(20));
  print(factorial(21));
  print(depth(10000));
  try {
    print(depth(100000000));
  } on StackOverflowError catch (e) {
    print(e);
  }
}
```

```text
2432902008176640000
-4249290049419214848
10000
Stack Overflow
```

- `factorial(21)` не вміщується в 64-бітний `int` і мовчки переповнюється (урок 02). Для великих
  чисел є `BigInt`.
- Dart **не оптимізує хвостову рекурсію**: кожен виклик займає місце в стеку, і глибока
  рекурсія закінчується `StackOverflowError`. Десятки тисяч рівнів — нормально, мільйони — ні.
  Обхід довгого списку або глибокої вкладеності пиши циклом.

## Генератори `sync*`

Функція з `sync*` повертає `Iterable`, а значення віддає по одному через `yield`. Тіло
виконується **ліниво**: шматками, коли споживач просить наступний елемент.

```dart
Iterable<int> countTo(int n) sync* {
  print('start');
  for (var i = 1; i <= n; i++) {
    print('yield $i');
    yield i;
  }
  print('end');
}

void main() {
  final numbers = countTo(3);
  print('created');
  for (final n in numbers) {
    print('got $n');
    if (n == 2) break;
  }
  print(numbers.first);
}
```

```text
created
start
yield 1
got 1
yield 2
got 2
start
yield 1
1
```

Що видно з виводу:

1. Виклик `countTo(3)` не виконав жодного рядка тіла: `created` надруковано до `start`.
2. Тіло йде до `yield`, віддає значення і **завмирає** до наступного запиту.
3. Після `break` тіло так і не дійшло до `end`.
4. Кожен новий перебір (`numbers.first`) **запускає тіло заново**: знову `start`. Результат
   генератора — не список, а рецепт. Якщо перебирати його кілька разів, а тіло дороге або з
   побічними ефектами, збережи результат: `.toList()` (урок 06).

Лінивість дає змогу описувати нескінченні послідовності; `yield*` віддає всі елементи
іншого `Iterable`:

```dart
Iterable<int> naturals() sync* {
  var n = 0;
  while (true) {
    yield n++;
  }
}

Iterable<int> withZeros(Iterable<int> xs) sync* {
  yield 0;
  yield* xs;
  yield 0;
}

void main() {
  print(naturals().skip(5).take(3).toList());
  print(withZeros([1, 2]).toList());
}
```

```text
[5, 6, 7]
[0, 1, 2, 0]
```

> ⚠️ **Нюанс.** Перевірки аргументів у тілі генератора теж ліниві:

```dart
Iterable<int> repeatValue(int value, int times) sync* {
  if (times < 0) throw ArgumentError.value(times, 'times', 'must not be negative');
  for (var i = 0; i < times; i++) {
    yield value;
  }
}

Iterable<int> repeatChecked(int value, int times) {
  if (times < 0) throw ArgumentError.value(times, 'times', 'must not be negative');
  return _repeat(value, times);
}

Iterable<int> _repeat(int value, int times) sync* {
  for (var i = 0; i < times; i++) {
    yield value;
  }
}

void main() {
  final lazy = repeatValue(1, -1);
  print('no error yet');
  try {
    lazy.toList();
  } catch (e) {
    print('on iteration: $e');
  }
  try {
    repeatChecked(1, -1);
  } catch (e) {
    print('on call: $e');
  }
}
```

```text
no error yet
on iteration: Invalid argument (times): must not be negative: -1
on call: Invalid argument (times): must not be negative: -1
```

Помилку в `repeatValue` побачить той, хто почне перебір, — можливо, далеко від місця виклику. Якщо
важливо повідомити про помилку одразу, перевіряй у звичайній функції й віддавай роботу генератору, як
`repeatChecked`.

Є й асинхронні генератори `async*`, вони повертають `Stream` — урок 18.

## Як це влаштовано всередині

- **Функція — об'єкт.** Кожна функція має клас (його показує `runtimeType`: `(int) =>
  int`) і метод `call`. Тому функції можна зберігати в змінних, колекціях і полях, а
  об'єкт із методом `call` можна викликати як функцію.
- **Замикання — це функція плюс посилання на «контекст»**: об'єкт у купі, де лежать захоплені
  змінні. Змінні, які ніхто не захоплює, живуть у стеку або регістрах; захоплені
  компілятор переносить у контекст. Нова ітерація `for` — новий контекст, тому кожне
  замикання бачить свою `i`. Ціна: захоплення змінної в гарячому циклі — виділення пам'яті на
  кожній ітерації.
- **Tear-off методу** — невеликий об'єкт «метод + отримувач». Тому два tear-off одного
  методу — різні об'єкти, але рівні за `==` (той самий метод, той самий отримувач).
- **Генератор `sync*`** компілюється в об'єкт-ітератор, який зберігає, на якому `yield`
  зупинилося тіло, і значення локальних змінних. `moveNext()` продовжує виконання з
  цього місця до наступного `yield`. Кожен новий `iterator` — новий такий об'єкт, тому
  повторний перебір запускає тіло заново.
- **Хвостові виклики не оптимізуються**: кожен виклик — кадр стека. Розмір стека
  обмежений, звідси `StackOverflowError`.

## Типові помилки

**Позиційні прапорці.** `send(message, true, false)` — за місяць ніхто не пам'ятає, що означають
`true` і `false`. Роби прапорці іменованими: `send(message, urgent: true)`.

**Змінне значення за замовчуванням.** `{List<int> items = []}` не скомпілюється; правильно —
`const []` або nullable-параметр з `??` усередині.

**Тип `Function` замість сигнатури.** Вимикає перевірку аргументів, помилка проявиться під час
виклику. Пиши `void Function(String)` або `typedef`.

**Лямбда замість tear-off — і навпаки.** `list.forEach((x) => print(x))` — зайва обгортка,
`forEach(print)` коротше. Але якщо треба потім зняти обробник, збережи посилання в змінну:
друга лямбда з тим самим текстом — інша функція, і `removeListener` її не знайде.

**Спільна змінна, захоплена в циклі.** Змінна, оголошена до `while`, одна на всі
ітерації. Оголоси її всередині тіла циклу, і в кожного замикання буде своя.

**Багаторазовий перебір генератора.** `final items = loadItems();` (функція `sync*`), а потім
`items.length` і `for (final i in items)` — тіло виконається двічі. Збережи `toList()`.

**Глибока рекурсія за даними користувача.** Обхід вкладених коментарів рекурсією впаде на
досить глибокому дереві. Для даних необмеженої глибини — цикл і явний стек.

## Контрольні запитання

1. Чим відрізняються `void f(int a, [int b = 0])` і `void f(int a, {int b = 0})` для коду, що
   викликає? Який обрати для прапорця `verbose`?
2. Чому значення параметра за замовчуванням має бути константою? Як зробити «за замовчуванням —
   поточний час»?
3. Чи можна присвоїти `int Function(Object)` змінній типу `num Function(String)`? А
   навпаки? Поясни через «приймає не менше, повертає не більше».
4. Що таке tear-off? Перепиши `names.map((n) => n.trim())` і `values.map((s) =>
   int.parse(s))` з tear-off там, де це можливо.
5. Чому `button.removeListener(() => save())` не зніме обробник, доданий через
   `button.addListener(() => save())`? Як зробити правильно?
6. Що надрукує код?

   ```dart
   var x = 1;
   final f = () => x;
   x = 2;
   print(f());
   ```

7. Що надрукує код і чому?

   ```dart
   final fns = <int Function()>[];
   for (var i = 0; i < 3; i++) {
     fns.add(() => i * 10);
   }
   print(fns.map((f) => f()).toList());
   ```

8. Перепиши цикл із запитання 7 через `while` так, щоб результат лишився тим самим.
9. Що надрукує код?

   ```dart
   Iterable<int> gen() sync* {
     print('a');
     yield 1;
     print('b');
     yield 2;
   }
   final g = gen();
   print(g.first);
   print(g.length);
   ```

10. Чому перевірка аргументу на початку функції `sync*` спрацьовує не під час виклику? Як
    зробити, щоб вона спрацьовувала одразу?
11. Чи оптимізує Dart хвостову рекурсію? Що з цього випливає для обходу довгого
    зв'язного списку?
12. Чим `Function` відрізняється від `void Function()` як тип параметра? Що втратить код,
    що викликає?
13. Що робить `typedef`? Чи створює він новий тип, несумісний з іншими функціями тієї самої
    сигнатури?

## Вправи

Файли — в `exercises/lib/lesson_05/`, тести — `exercises/test/lesson_05_test.dart`.

### Вправа 1 ★ — передбач

Файл `predictions.dart`: чотири запитання про те, що надрукує код у тому самому файлі (замикання в
`for` і `while`, лічильники, генератор). Не змінюй код запитань.

```bash
dart test test/lesson_05_test.dart --name "exercise 1"
```

Підказки: розділи «Замикання в циклах», «Замикання», «Генератори `sync*`».

### Вправа 2 ★ — композиція

Файл `compose.dart`: `compose(List<IntFn>)` і `repeat(IntFn, int)`. Результат — функція.

```bash
dart test test/lesson_05_test.dart --name "exercise 2"
```

Підказки: функція, яка повертає лямбду, що захопила список. Що буде, якщо код, що викликає,
змінить список після `compose`? Для `repeat` згадай, що в тебе вже є `compose`.

### Вправа 3 ★★ — лічильник і мемоізація

Файл `counter.dart`: `makeCounter({start, step})` і `memoize(f)`.

```bash
dart test test/lesson_05_test.dart --name "exercise 3"
```

Підказки: стан лічильника — захоплена локальна змінна. Кеш `memoize` — `Map<int,
int>`, створений під час виклику `memoize` (тоді в кожної мемоізованої функції він свій); у `Map`
є `putIfAbsent`.

### Вправа 4 ★★ — генератори

Файл `sequences.dart`: `range`, `fibonacci`, `collatz` — усі через `sync*`.

```bash
dart test test/lesson_05_test.dart --name "exercise 4"
```

Підказки: `range` з від'ємним кроком іде вниз, умова циклу інша. `range(0, 1 << 62)`
не повинен будувати список. `fibonacci` — нескінченний цикл із двома змінними. У `collatz`
обійдися циклом, а не `yield*` з рекурсією: кожен рівень вкладених генераторів — зайвий
прошарок, через який проходить кожне значення.

### Вправа 5 ★★★ — валідатори (проєктування)

Файл `validators.dart`. Валідатор поля форми — функція `String? Function(String value)`:
`null`, якщо значення підходить, інакше текст помилки (так влаштовані валідатори `TextFormField` у
Flutter). Напиши фабрики `required`, `minLength`, `matchesPattern`, комбінатор `all` і обгортку
`optional`. Кожна повертає функцію, жодних класів.

```bash
dart test test/lesson_05_test.dart --name "exercise 5"
```

Підказки: параметри фабрики (повідомлення, довжина, шаблон) — захоплені змінні. «Збігається
повністю» — не те саме, що `hasMatch`: подивися `matchAsPrefix` і довжину збігу. `minLength`
рахує runes (урок 02).

## Далі

- [Functions](https://dart.dev/language/functions)
- [Typedefs](https://dart.dev/language/typedefs)
- [Generators](https://dart.dev/language/functions#generators)

Перед наступним уроком перевір, що ти:

- [ ] обираєш іменовані параметри для прапорців і всього неочевидного;
- [ ] записуєш тип функції повністю, а не `Function`;
- [ ] користуєшся tear-off і знаєш, коли лямбду треба зберегти в змінну;
- [ ] передбачаєш, що побачить замикання, створене у `for` і у `while`;
- [ ] розумієш, що тіло `sync*` виконується ліниво й заново під час кожного перебору.
