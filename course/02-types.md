# 02. Змінні й типи

> **Після уроку ти зможеш:** обрати між `var`, `final`, `const` і `late` та пояснити
> вибір; передбачити, який тип виведе компілятор; порахувати результат цілочисельного ділення й
> остачі для від'ємних чисел; пояснити, чому `'😀'.length` дорівнює 2 і як правильно
> працювати із символами; розрізняти `Object`, `Object?`, `dynamic`, `void` і `Never`; пояснити, що
> дає звукова (sound) система типів.
> **Треба знати:** урок 01 (як запустити файл через `dart run`).

## Навіщо це

У PHP і JS тип живе в значення, а змінна — просто ярлик: `$x = 1; $x = 'a';` — нормально.
TypeScript додає типи поверх JS, але лише на етапі перевірки: у рантаймі їх немає, і `as` нічого
не перевіряє. Можна написати `const n = JSON.parse(s) as number`, і TypeScript повірить.

У Dart типи є і під час компіляції, і під час роботи, і вони **зобов'язані збігатися**. Якщо
змінну оголошено як `int`, у ній під час роботи гарантовано лежить `int` — компілятор
це довів або вставив перевірку. Це називається **звукова система типів** (sound type system).
З неї випливає майже все в уроці: чому не можна покласти `double` в `int`, чому `as`
кидає виняток, чому `dynamic` має особливі права і що таке `Never`.

Друга тема — числа й рядки. Тут Dart ближчий до Java, ніж до JS: `int` і `double` — різні
типи, `7 / 2` дає `3.5`, а не 3, рядки складаються з UTF-16 code units. У вебі частина цього
поводиться інакше, і це треба знати заздалегідь.

## Оголошення: `var`, `final`, `const`, `late`

```dart
void main() {
  var count = 1;
  final name = 'Ann';
  const pi = 3.14159;
  var list = [];
  var ints = [1, 2, 3];
  var mixed = [1, 2.5];
  var anything;
  print(count.runtimeType);
  print(name.runtimeType);
  print(pi.runtimeType);
  print(list.runtimeType);
  print(ints.runtimeType);
  print(mixed.runtimeType);
  anything = 1;
  anything = 'now a string';
  print(anything.runtimeType);
  final items = [1, 2];
  items.add(3);
  print(items);
}
```

```text
int
String
double
List<dynamic>
List<int>
List<num>
String
[1, 2, 3]
```

- **`var`** — змінна, тип якої виводиться з ініціалізатора. `var count = 1;` — це
  `int count = 1;`, і покласти туди рядок уже не можна. `var` — не «будь-який тип», як у JS.
- **`final`** — присвоїти можна один раз. Значення обчислюється під час роботи.
- **`const`** — значення відоме під час компіляції. Докладніше нижче.
- **`late`** — «ініціалізую пізніше» або «обчислю під час першого звернення».
- Явний тип пишуть замість `var` (`int count = 1;`) або разом із `final`
  (`final int count = 1;`).

> ⚠️ **Нюанс.** `var anything;` без ініціалізатора отримує тип `dynamic`, а не тип першого
> присвоєного значення. Це діра в типізації, і `recommended`-лінти її позначають (`An uninitialized variable should
> have an explicit type annotation. - prefer_typing_uninitialized_variables`). Якщо ініціалізувати
> одразу не можна, пиши тип явно: `String anything;` (а компілятор простежить, що до читання в неї
> щось записали — урок 04).

> ⚠️ **Нюанс.** `[]` без контексту — це `List<dynamic>`: елементам нема з чого вивести тип.
> `[1, 2.5]` — `List<num>`: найближчий спільний супертип `int` і `double`. Пиши `<int>[]` або
> оголошуй тип змінної, якщо порожній список має бути типізованим.

> 🔁 **У JS/PHP/Vue:** `final` — це `const` із JS: змінну не можна перепризначити, але об'єкт
> усередині змінювати можна (`items.add(3)` вище працює). А `const` у Dart — це те, чого в JS немає:
> значення повністю обчислене компілятором і незмінне вглиб.

### `final` проти `const`

```dart
const timeoutMs = 30_000;          // відоме під час компіляції
final startedAt = DateTime.now();  // відоме лише під час роботи
```

`const DateTime.now()` не скомпілюється:

```text
error - Const variables must be initialized with a constant value. ... - const_initialized_with_non_constant_value
error - The constructor being called isn't a const constructor. ... - const_with_non_const
```

Константою може бути: літерал числа, рядка, `bool`, `null`; `const`-список, множина або
`Map` з констант; виклик `const`-конструктора з константними аргументами; арифметика і
порівняння над константами. Об'єкт, створений через `const`, незмінний повністю:

```dart
void main() {
  final list = const [1, 2];
  list.add(3);
}
```

```text
Unhandled exception:
Unsupported operation: Cannot add to an unmodifiable list
```

Зверни увагу: це помилка **часу виконання**. Тип `const [1, 2]` — той самий `List<int>`, у
якого є метод `add`, і компілятор не знає, що конкретний об'єкт незмінний.

Підкреслення в числах (`30_000`) допустимі з Dart 3.6: у старих туторіалах їх немає.

### Канонізація констант

Однакові константи — це **той самий об'єкт**:

```dart
void main() {
  const a = [1, 2];
  const b = [1, 2];
  print(identical(a, b));
  final c = [1, 2];
  final e = [1, 2];
  print(identical(c, e));
  print(c == e);
  print(identical(const Point(1, 2), const Point(1, 2)));
  print(identical(Point(1, 2), Point(1, 2)));
}

class Point {
  const Point(this.x, this.y);
  final int x;
  final int y;
}
```

```text
true
false
false
true
false
```

- `identical(a, b)` перевіряє, чи це один об'єкт у пам'яті (як `===` для об'єктів у JS).
- Компілятор складає всі константи програми в таблицю й однакові зберігає один раз
  (канонізація, canonicalization). Тому `const`-об'єкти не створюються заново під час кожного
  виконання рядка, їх можна порівнювати за посиланням.
- `c == e` для двох звичайних списків — `false`: у `List` рівність — це тотожність, вміст
  не порівнюється (урок 06).
- `Point(1, 2)` без `const` створює новий об'єкт, навіть якщо конструктор `const`.

У Flutter це головна причина писати `const` перед віджетами: `const Text('Hi')` — один об'єкт
на весь застосунок, і Flutter, побачивши той самий об'єкт, що й минулого разу, може не перебудовувати
піддерево (урок 22).

### `late`

```dart
int calls = 0;

int expensive() {
  calls++;
  print('computing');
  return 42;
}

class Holder {
  late final int value = expensive();
  late String name;
}

void main() {
  final h = Holder();
  print('created, calls: $calls');
  print(h.value);
  print(h.value);
  print('calls: $calls');
  try {
    print(h.name);
  } catch (e) {
    print(e);
  }
  h.name = 'x';
  print(h.name);
}
```

```text
created, calls: 0
computing
42
42
calls: 1
LateInitializationError: Field 'name' has not been initialized.
x
```

Два режими:

- **`late` з ініціалізатором** — ліниве обчислення: `expensive()` викликано під час першого читання,
  а не під час створення об'єкта, і лише один раз.
- **`late` без ініціалізатора** — обіцянка компілятору «запишу до першого читання». Якщо
  обіцянку порушено, під час роботи кидається `LateInitializationError`.

`late` переносить перевірку з компіляції на виконання, і за це платять: під час кожного читання
перевіряється, чи ініціалізовано поле. Докладно, коли `late` виправданий, — в уроці 04.

## Числа: `int`, `double`, `num`

```text
        num
       /   \
     int   double
```

`num` — спільний супертип. `int` і `double` — різні класи: `1` — це `int`, `1.0` — `double`.

```dart
void main() {
  print(7 / 2);
  print(7 ~/ 2);
  print(-7 ~/ 2);
  print(7 % 3);
  print(-7 % 3);
  print((-7).remainder(3));
  print(6 / 2);
  print((6 / 2).runtimeType);
  print(1 == 1.0);
  print(identical(1, 1.0));
  print(1 is double);
  print(1.0 is int);
}
```

```text
3.5
3
-3
1
2
-1
3.0
double
true
false
false
false
```

- `/` **завжди** повертає `double`, навіть `6 / 2`. У PHP `6 / 2` — `int`, а `7 / 2` — `float`;
  у Dart тип результату не залежить від значень, лише від оператора. Так компілятор знає тип
  виразу заздалегідь.
- `~/` — цілочисельне ділення з відкиданням дробової частини **до нуля**: `-7 ~/ 2` = `-3`
  (як `intdiv` у PHP і `Math.trunc(a / b)` у JS).
- `%` — остача за модулем, **ніколи не від'ємна** за додатного дільника:
  `-7 % 3` = `2`. У JS і PHP `-7 % 3` = `-1`. Остачу зі знаком діленого (як у JS) дає
  `remainder`.
- `1 == 1.0` — `true` (порівнюються числові значення), але це різні об'єкти різних типів.

Чому `%` у Dart математичний: для індексів по колу (`(i - 1) % length`) він одразу дає
правильний невід'ємний індекс, без `+ length`.

Округлення й перетворення:

```dart
void main() {
  print(1.5.round());
  print(2.5.round());
  print((-2.5).round());
  print(2.7.toInt());
  print((-2.7).toInt());
  print((-3.7).floor());
  print(int.parse('42') + 1);
  print(double.parse('1e3'));
  print(int.tryParse('4x2'));
}
```

```text
2
3
-3
2
-2
-4
43
1000.0
null
```

`round()` округлює половину **від нуля** (не «до парного», як у деяких мовах). `toInt()`
відкидає дробову частину. `int.parse` кидає `FormatException` на смітті, `tryParse`
повертає `null`.

> ⚠️ **Нюанс.** `int` не перетворюється на `double` сам. Цілочисельний **літерал** у
> `double`-контексті допустимий (`double d = 1;` — це `1.0`), а змінна — ні:

```dart
int k = 3;
double e = k; // помилка
```

```text
error - A value of type 'int' can't be assigned to a variable of type 'double'. ... - invalid_assignment
```

Пиши `k.toDouble()`. Зворотне (`int i = 1.5;`) теж помилка: втрата точності має бути явною
(`round()`, `toInt()`, `floor()`).

### Розмір `int`: VM проти вебу

На Dart VM і в AOT `int` — 64-бітне ціле зі знаком. Переповнення **загортається**, як у
C, без винятку:

```dart
void main() {
  int max = 9223372036854775807;
  print(max + 1);
}
```

```text
-9223372036854775808
```

У вебі (`dart compile js`, Flutter web) `int` — це JavaScript `number`, тобто `double`. Точно
подати можна цілі лише до 2^53 − 1. Та сама програма у вебі навіть не скомпілюється:

```text
Error: The integer literal 9223372036854775807 can't be represented exactly in JavaScript.
  int max = 9223372036854775807;
            ^^^^^^^^^^^^^^^^^^^
```

Програма, яка компілюється всюди, поводиться по-різному:

```dart
void main() {
  int max = 9007199254740991; // 2^53 - 1
  print(max + 1);
  print(9007199254740992 + 1);
  print(1 is double);
  print(1.0 is int);
  print(3.0.toString());
  print(-1 >>> 1);
  print(1 << 40);
}
```

| Рядок | VM | Веб (dart2js + node) |
|--------|----|----|
| `max + 1` | `9007199254740992` | `9007199254740992` |
| `9007199254740992 + 1` | `9007199254740993` | `9007199254740992` |
| `1 is double` | `false` | `true` |
| `1.0 is int` | `false` | `true` |
| `3.0.toString()` | `3.0` | `3` |
| `-1 >>> 1` | `9223372036854775807` | `2147483647` |
| `1 << 40` | `1099511627776` | `0` |

У вебі немає окремого представлення для цілих, тому `1` і `1.0` — одне значення, а
побітові операції працюють із 32 бітами, як у JS. Звідси практичне правило: ідентифікатори
з бази (64-бітні `BIGINT`) у коді, який може потрапити у веб, зберігай рядками або як
`BigInt`.

> ⚠️ **Нюанс.** У WebAssembly (`dart compile wasm`) `int` знову 64-бітний: та сама програма,
> зібрана у wasm і запущена в node, друкує `9007199254740993` для
> `9007199254740992 + 1` і `false` для `1 is double`. Поведінка залежить від того, яким
> компілятором зібрано веб, тому код, який покладається на переповнення або великі цілі,
> непереносний.

### Точність `double`

`double` — 64-бітне число з рухомою комою IEEE 754, те саме, що `number` у JS і `float` у PHP.

```dart
void main() {
  print(0.1 + 0.2);
  print(0.1 + 0.2 == 0.3);
  print((0.1 + 0.2).toStringAsFixed(2));
  print(0.29 * 100);
  print((0.29 * 100).toInt());
  print(double.nan == double.nan);
  print(1 / 0);
  print(0.0 == -0.0);
}
```

```text
0.30000000000000004
false
0.30
28.999999999999996
28
false
Infinity
true
```

- Десяткові дроби на кшталт 0.1 у двійковому вигляді нескінченні й зберігаються з похибкою. Порівнювати
  `double` через `==` після обчислень не можна: порівнюють із допуском (вправа 4).
- `0.29 * 100` не дорівнює 29, а `toInt()` відкидає дріб — виходить 28. Тому **гроші
  зберігають у цілих копійках** (`int`), а не в `double` (вправа 3).
- `1 / 0` — `Infinity`, не виняток. А от `1 ~/ 0` кидає `IntegerDivisionByZeroException`
  (урок 03).
- `NaN` не дорівнює нічому, навіть собі.

## Рядки

`String` у Dart незмінний і порівнюється за вмістом (`==`). Усередині — послідовність
**UTF-16 code units**, як у JS і Java (у PHP рядок — це байти).

```dart
void main() {
  var s = 'héllo';
  print(s.length);
  var emoji = '😀';
  print(emoji.length);
  print(emoji.codeUnits);
  print(emoji.runes.length);
  print(emoji.runes.first.toRadixString(16));
  var family = '👨‍👩‍👧';
  print(family.length);
  print(family.runes.length);
  var accent = 'e\u0301';
  print(accent);
  print(accent.length);
  print(accent == 'é');
}
```

```text
5
2
[55357, 56832]
1
1f600
8
5
é
2
false
```

Три рівні «символу»:

1. **Code unit** — 16-бітне число. `length`, `s[i]`, `substring`, `codeUnitAt` працюють із ними.
2. **Code point** (у Dart — **rune**) — номер символу в Unicode. Символи за межами перших
   65 536 (емодзі, рідкісні ієрогліфи) займають два code units — **сурогатну пару**: `😀` —
   U+1F600, це `[55357, 56832]`.
3. **Grapheme cluster** — те, що людина бачить як один символ. `👨‍👩‍👧` — це п'ять code
   points (троє людей і два невидимі з'єднувачі ZWJ), вісім code units і **один** видимий
   символ. `é` можна записати одним code point або двома (`e` + комбінований наголос), і
   такі рядки **не рівні** через `==`.

Чому так: UTF-16 — компроміс часів, коли вважали, що 16 біт вистачить на всі символи.
Dart обрав його заради сумісності з JavaScript: рядок Dart у вебі — це рядок JS без
перекодування.

Що з цього випливає:

```dart
void main() {
  print(String.fromCharCodes('ab😀'.runes.toList().reversed));
  print('ab😀'.split('').reversed.join());
}
```

```text
😀ba
��ba
```

`split('')` ріже за code units і розриває сурогатну пару: виходять дві «половинки», які
друкуються як сміття. Розворот за runes працює правильно для емодзі, але все ще ламає
кластери: розворот `'e\u0301'` поставить наголос перед `e`.

Для роботи з видимими символами є пакет `characters` (у Flutter він уже підключений):

```dart
import 'package:characters/characters.dart';

void main() {
  var family = '👨‍👩‍👧';
  print(family.length);
  print(family.runes.length);
  print(family.characters.length);
  var text = 'e\u0301😀ab';
  print(text.characters.length);
  print(text.characters.toList().reversed.join());
  print(text.characters.take(2));
}
```

```text
8
5
1
4
ba😀é
é😀
```

Правило: `length` та індекси годяться для ASCII і технічних рядків (ідентифікатори, ключі,
протоколи). Для тексту, який бачить користувач (обрізання «...», лічильник символів, курсор),
потрібні `characters`.

> 🔁 **У JS/PHP/Vue:** у JS рівно те саме: `'😀'.length === 2`, `[...s]` іде за code points,
> а `Intl.Segmenter` — за кластерами. У PHP `strlen('😀')` = 4 (байти UTF-8), `mb_strlen` = 1
> (code points), `grapheme_strlen` — кластери.

### Інтерполяція, raw і багаторядкові рядки

```dart
void main() {
  var name = 'Dart';
  print('Hello, $name! ${name.length} letters, ${name.toUpperCase()}');
  print(r'C:\new\table $name');
  print('C:\\new\\table \$name');
  var multi = '''
first
  second''';
  print(multi);
  var adjacent = 'one '
      'two';
  print(adjacent);
  print('ab' * 3);
}
```

```text
Hello, Dart! 4 letters, DART
C:\new\table $name
C:\new\table $name
first
  second
one two
ababab
```

- `$name` для імені, `${вираз}` для всього іншого. Одинарні й подвійні лапки
  рівноправні (у PHP інтерполяція лише в подвійних); за домовленістю пишуть одинарні.
- `r'...'` — raw-рядок: ні `\`, ні `$` не обробляються. Зручно для регулярних виразів і
  шляхів Windows.
- `'''...'''` — багаторядковий рядок. Переведення рядка одразу після відкривних лапок
  відкидається.
- Сусідні літерали склеюються під час компіляції: так довгий рядок переносять без `+`.

Інтерполяція викликає `toString()` у значення. Для своїх класів його варто перевизначати,
інакше побачиш `Instance of 'Point'`.

## `bool`

У Dart немає «truthy» і «falsy». Умова зобов'язана мати тип `bool`:

```dart
if (1) print('one');
```

```text
error - Conditions must have a static type of 'bool'. Try changing the condition. - non_bool_condition
```

Порожній рядок, `0`, порожній список, `null` — не `false`. Пиши явно: `if (s.isNotEmpty)`,
`if (count > 0)`, `if (user != null)`. Це дизайн-рішення проти цілого класу помилок JS/PHP,
де `0` і `'0'` раптом виявляються хибністю.

## Верх і низ ієрархії: `Object`, `Object?`, `dynamic`, `void`, `Never`

```text
                Object?            ← будь-яке значення, включно з null
               /       \
          Object       Null        ← будь-яке не-null значення / лише null
        /   |   \
     num  String  ...  ваші класи
      |
    int ...
                Never              ← немає жодного значення; підтип усього
```

`Object?`, `dynamic` і `void` описують одну й ту саму множину значень (усе), але
компілятор поводиться з ними по-різному.

**`Object` / `Object?`** — «що завгодно, але я нічого про це не знаю». Викликати можна лише
методи самого `Object` (`toString`, `==`, `hashCode`, `runtimeType`). Щоб зробити щось іще,
треба перевірити тип:

```dart
Object o = 'text';
print(o.length); // помилка
```

```text
error - The getter 'length' isn't defined for the type 'Object'. ... - undefined_getter
```

```dart
void main() {
  Object o = 'text';
  print((o as String).length);
  if (o is String) print(o.length);
}
```

```text
4
4
```

`as` перевіряє тип під час роботи і кидає помилку, якщо він не той (на відміну від `as` у TS):

```dart
Object o = 1;
print(o as String);
```

```text
type 'int' is not a subtype of type 'String' in type cast
```

Після `if (o is String)` змінна всередині гілки вже вважається `String` — це **просування
типу** (type promotion), докладно в уроці 04.

**`dynamic`** — «вимкни перевірку типів». Компілятор дозволяє будь-який виклик і будь-яке
присвоєння, а перевірка відбувається під час роботи:

```dart
void main() {
  dynamic d = 'text';
  print(d.length);
  try {
    d.fly();
  } catch (e) {
    print(e);
  }
}
```

```text
4
NoSuchMethodError: Class 'String' has no instance method 'fly'.
Receiver: "text"
Tried calling: fly()
```

`dynamic` неявно приводиться до будь-якого типу:

```dart
void main() {
  dynamic value = 42;
  String text = value; // compiles: dynamic is assignable to anything
  print(text);
}
```

```text
Unhandled exception:
type 'int' is not a subtype of type 'String'
```

`dynamic` з'являється сам: `jsonDecode` повертає `dynamic`, `var x;` без ініціалізатора —
`dynamic`, `[]` — `List<dynamic>`. Де можеш, заміняй його на `Object?`: тоді компілятор
змусить перевірити тип явно. Режим аналізатора `strict-casts` (урок 01) забороняє неявне
приведення `dynamic`.

> 🔁 **У JS/PHP/Vue:** `dynamic` — це `any` у TypeScript, а `Object?` — `unknown`. Різниця
> в тому, що в Dart помилку з `dynamic` однаково буде спіймано — під час роботи, винятком, а
> не перетвориться на `undefined`.

**`void`** — «значення є, але використовувати його не можна». Це тип результату функцій, які
нічого корисного не повертають:

```dart
void log(String s) {}

void main() {
  var v = log('x');
  print(v); // помилка
}
```

```text
error - This expression has a type of 'void' so its value can't be used. ... - use_of_void_result
```

**`Never`** — тип виразу, який ніколи не завершується нормально: `throw`, нескінченний
цикл, виклик функції, яка завжди кидає. Значень типу `Never` немає, тому він підтип усіх
типів і підходить куди завгодно:

```dart
Never fail(String message) => throw StateError(message);

int parsePort(String text) {
  final port = int.tryParse(text);
  if (port == null) fail('not a number: $text');
  return port;
}

void main() {
  print(parsePort('8080'));
  print(parsePort('http'));
}
```

```text
8080
Unhandled exception:
Bad state: not a number: http
```

`return port;` компілюється, хоча `tryParse` повертає `int?`: компілятор знає, що після
`fail(...)` виконання не продовжується, отже нижче `port` не `null`. Без `Never` у типі
`fail` це не працювало б. Докладніше — в уроці 04.

## Звукова система типів

**Звукова** (sound) означає: якщо вираз має статичний тип `T`, то під час роботи його
значення завжди — `T` (або підтип). Не «зазвичай», не «якщо програміст не помилився», а завжди.

Як цього досягають:

1. Більшість помилок ловить компілятор: присвоїти `double` в `int` не можна.
2. Там, де компілятор довести не може, він **вставляє перевірку під час роботи**: `as`,
   неявне приведення `dynamic`, запис у коваріантну колекцію.

Останнє — найнесподіваніший випадок:

```dart
void main() {
  List<Object> objects = <int>[1, 2];
  try {
    objects.add('three');
  } catch (e) {
    print(e);
  }
  print(objects.runtimeType);
}
```

```text
type 'String' is not a subtype of type 'int' of 'value'
List<int>
```

У Dart `List<int>` — підтип `List<Object>` (узагальнені типи **коваріантні**, урок 13).
Компілятор дозволяє `objects.add('three')`, бо статичний тип — `List<Object>`. Але
об'єкт під час роботи знає, що він `List<int>`, і перевіряє кожен елемент, що додається. Список
`int`-ів не може містити рядок — навіть якщо дуже постаратися.

Що дає звуковість:

- **Довіра до типів.** Якщо функція приймає `int`, усередині не треба перевіряти, що прийшло
  число. У TS `function f(n: number)` може отримати рядок з `any` або JSON, і впаде вона
  далеко від місця помилки.
- **Швидкість.** AOT-компілятор знає, що в `int`-змінній лежить `int`, і генерує
  машинну інструкцію додавання без перевірок типу й без пакування. Без звуковості він мусив би
  перевіряти тип перед кожною операцією.
- **Null safety** (урок 04) — окремий випадок: тип `String` гарантує, що там не `null`.

Ціна: перевірки під час роботи в місцях на кшталт коваріантних колекцій і `as`, і строгість
компілятора, до якої треба звикнути.

## Як це влаштовано всередині

- **Виведення типів** працює локально: тип змінної береться з ініціалізатора, тип літерала
  колекції — з елементів або з контексту (`List<double> xs = [1, 2]` — це
  `List<double>` з елементами `1.0`, `2.0`). Виведення «за всіма присвоєннями нижче», як у
  деяких мовах, немає. Тому `var x;` — `dynamic`: ініціалізатора немає, виводити нема з чого.
- **Значення несуть свій тип.** Кожен об'єкт знає свій клас і аргументи дженериків
  (`List<int>` знає, що він `<int>`, — дженерики не стираються, на відміну від TS і Java).
  Тому можливі `is List<int>`, перевірки в коваріантних колекціях і `runtimeType`.
- **Числа на VM.** Невеликі `int` зберігаються просто у вказівнику, без окремого об'єкта в купі
  («Smi», small integer); великі — в окремому об'єкті (скільки бітів вміщується у вказівник,
  залежить від платформи). Для тебе це невидимо, але пояснює, чому арифметика над `int` швидка, а
  `identical(1, 1)` — `true`.
- **Константи** обчислюються компілятором і лежать в окремій ділянці пам'яті програми. Однакові
  зберігаються один раз, тому `identical` для них `true` і створення `const`-об'єкта нічого не
  коштує під час роботи.
- **Рядки** — масиви 16-бітних (або, якщо всі символи з Latin-1, 8-бітних) code units.
  `length` — O(1), а `runes.length` і `characters.length` вимагають пройти рядок цілком.

## Типові помилки

**`var x;` замість типу.**

```dart
var total;
total = 0;
total = total + 'x'; // компілюється: total — dynamic
```

Помилка спливе лише під час виконання. Виправлення: `var total = 0;` або `int total;`.

**Гроші в `double`.** `(0.29 * 100).toInt()` дає 28. Зберігай цілі копійки.

**Порівняння `double` через `==`.** `0.1 + 0.2 == 0.3` — `false`. Порівнюй із допуском.

**Від'ємна остача, як у JS.** Код, перенесений із JS, очікує `-7 % 3 == -1`, а
отримує `2`. Якщо потрібен знак діленого — `remainder`.

**`length` для користувацького тексту.** Обрізання `s.substring(0, 10)` може розрізати
емодзі навпіл і залишити «��». Для видимих символів — `characters`.

**Великі ідентифікатори у вебі.** 64-бітний id з бази, що прийшов числом, у вебі втрачає
молодші цифри. Зберігай такі id рядками.

**`final` заради незмінності списку.** `final items = [1, 2]; items.add(3);` працює:
`final` забороняє перепризначити змінну, а не змінювати об'єкт. Потрібна незмінність
вмісту — `const` або `List.unmodifiable` (урок 06).

**`as` як «повір мені».** У TS `as` — підказка компілятору; у Dart — перевірка, яка
кидає `TypeError`. Якщо тип може не збігтися, використовуй `is` і обробляй інший випадок.

## Контрольні запитання

1. Чим `final` відрізняється від `const`? Чому `const now = DateTime.now();` не компілюється, а
   `final now = DateTime.now();` — так?
2. Який тип у змінних: `var a = [];`, `var b = [1, 2.0];`, `var c;`, `List<double> d = [1, 2];`?
3. Що надрукує код і чому?

   ```dart
   print(-7 ~/ 2);
   print(-7 % 2);
   print(7 / 7);
   ```

4. Чому `int i = 1.5;` і `double d = intVariable;` — помилки, а `double d = 1;` — ні?
5. Функція додає ціни товарів `List<double>` і порівнює суму з `10.0`. Знайди проблему
   і запропонуй інше представлення ціни.
6. Що надрукує `print(9007199254740992 + 1)` на Dart VM і у вебі (dart2js)? Чому?
7. Скільки code units, runes і grapheme clusters у рядку `'a😀👨‍👩‍👧'`? Що з цього поверне
   `length`?
8. Чому `'ab😀'.split('').reversed.join()` дає сміття? Як розвернути рядок правильно для
   емодзі, і в якому випадку й це не допоможе?
9. Чим `Object?` відрізняється від `dynamic`, якщо обидва приймають будь-яке значення? Що обрати для
   результату розбору JSON і чому?
10. Що надрукує код?

    ```dart
    const a = [1, 2];
    const b = [1, 2];
    final c = [1, 2];
    print(identical(a, b));
    print(identical(a, c));
    print(a == c);
    ```

11. Чи компілюється код і що буде під час запуску?

    ```dart
    List<num> numbers = <int>[1, 2];
    numbers.add(2.5);
    ```

12. Що означає «звукова система типів»? Назви дві речі, які вона дає програмі.
13. Навіщо потрібен тип `Never`? Чому функцію `fail` у прикладі `parsePort` оголошено `Never`, а
    не `void`?
14. `late final int value = compute();` у класі — коли викличеться `compute` і скільки разів?
    Що буде під час читання `late String name;`, якому нічого не присвоїли?

## Вправи

Файли — в `exercises/lib/lesson_02/`, тести — `exercises/test/lesson_02_test.dart`.

### Вправа 1 ★ — передбач

Файл `predictions.dart`: десять геттерів, у кожному заміни `throw` своєю відповіддю. Відповідай, не
запускаючи вирази; тест порівняє відповідь зі справжнім значенням.

```bash
dart test test/lesson_02_test.dart --name "exercise 1"
```

Підказки: розділи «Числа», «Рядки», «Канонізація констант», «Оголошення».

### Вправа 2 ★★ — runes

Файл `text.dart`: `runeCount`, `reverseRunes`, `truncate`. Працюй із code points: емодзі не
повинні розриватися. Пакет `characters` у вправах не підключено, кластери тут не потрібні.

```bash
dart test test/lesson_02_test.dart --name "exercise 2"
```

Підказки: `String.runes` — ітерована послідовність code points; `String.fromCharCodes`
збирає рядок назад. `toList()`, `reversed`, `take(n)`.

### Вправа 3 ★★ — гроші в копійках (проєктування)

Файл `money.dart`: `formatCents`, `parseCents`, `splitCents`. Рішення про представлення вже
ухвалено — сума зберігається в `int` копійках; твоє завдання — зробити так, щоб жодна функція не
пройшла через `double`. Розбір рядка має бути точним там, де `double.parse('0.29') * 100`
помиляється, а ділення рахунку на частини — давати в сумі рівно початкову суму.

```bash
dart test test/lesson_02_test.dart --name "exercise 3"
```

Підказки: `~/` і `%` (як вони поводяться з від'ємними числами?); `padLeft`, `padRight`,
`split('.')`, `abs()`. `int.parse` приймає і знак `+`, а таке введення має бути відхилене:
перевір символи сам. Для `splitCents`: скільки копійок лишається після ділення порівну і кому їх
віддати?

### Вправа 4 ★★ — `double` і веб

Файл `floats.dart`:

- `nearlyEqual(a, b, relative:, absolute:)` — порівняння з допуском. Особливі випадки: рівні
  нескінченності, різні нескінченності, NaN.
- `isSafeOnWeb(n)` — чи вміщується `int` у JavaScript без втрати точності.

```bash
dart test test/lesson_02_test.dart --name "exercise 4"
```

Підказки: що дає `double.infinity - double.infinity` і `infinity <= infinity`? Подивися на
`isFinite`. Для `isSafeOnWeb` перевір свою реалізацію на найменшому `int`: чому дорівнює його
`abs()`?

## Далі

- [Variables](https://dart.dev/language/variables)
- [Built-in types](https://dart.dev/language/built-in-types)
- [Numbers in Dart](https://dart.dev/resources/language/number-representation)
- [The Dart type system](https://dart.dev/language/type-system)

Перед наступним уроком перевір, що ти:

- [ ] обираєш `final` за замовчуванням, `var` — коли змінна змінюється, `const` — для
      значень, відомих під час компіляції;
- [ ] знаєш, що `/` дає `double`, `~/` ріже до нуля, а `%` не буває від'ємним;
- [ ] не зберігаєш гроші в `double` і не порівнюєш `double` через `==`;
- [ ] розумієш різницю між code units, runes і grapheme clusters;
- [ ] віддаєш перевагу `Object?` замість `dynamic` і знаєш, що `as` перевіряє тип під час роботи.
