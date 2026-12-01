# 13. Дженерики

> **Після уроку ти зможеш:**
> - писати узагальнені (generic) класи, методи, функції та `typedef`;
> - обмежувати параметри типу через `extends` і розуміти, чому `T extends Comparable<T>` не
>   приймає `int`;
> - пояснити, що дженерики в Dart існують у рантаймі (`is List<int>` працює), і
>   користуватися цим;
> - передбачити, де коваріантність `List<int>` → `List<num>` дасть помилку в рантаймі;
> - вирішувати, коли аргументи типу писати явно, а коли покластися на виведення типів.
>
> **Треба знати:** типи та `dynamic`/`Object?` (урок 02), функції (05), колекції (06), класи
> та інтерфейси (08–09).

## Навіщо це

Функція «повернути перший елемент або значення за замовчуванням» не залежить від того, що лежить
у списку. Без дженериків у неї два погані варіанти:

```dart
Object? firstOr(List<Object?> items, Object? fallback) => ...
final name = firstOr(names, 'none') as String; // a cast on every call
```

або копія функції для кожного типу. Дженерик описує алгоритм один раз, тип підставляється в
місці виклику, і компілятор його перевіряє:

```dart
T firstOr<T>(List<T> items, T fallback) => items.isEmpty ? fallback : items.first;

void main() {
  print(firstOr(<String>[], 'none'));
}
```

```
none
```

> 🔁 **У JS/PHP/Vue:** у PHP дженериків у мові немає: `@template T` у PHPDoc читають лише
> PHPStan/Psalm, а інтерпретатор про `T` нічого не знає. У TypeScript дженерики є, але
> **стираються** під час компіляції в JS: у рантаймі масив — просто `Array`, перевірити «це
> `Array<number>`?» неможливо. У Dart дженерики **реіфіковані** (reified): аргумент типу
> зберігається в об'єкті й доступний під час виконання. Це головна відмінність уроку, ми ще до
> неї повернемося.

Ти весь час уже користувався дженериками: `List<int>`, `Map<String, Object?>`, `Future<T>`,
`Iterable<T>.map<R>`. Тепер — як писати власні й що відбувається під капотом.

## Узагальнені класи

```dart
class Box<T> {
  Box(this.value);
  T value;

  Box<R> map<R>(R Function(T) f) => Box(f(value));

  @override
  String toString() => 'Box<$T>($value)';
}

void main() {
  final b = Box(42);
  print(b);
  print(b.map((v) => 'v$v'));
  print(b.runtimeType);
}
```

```
Box<int>(42)
Box<String>(v42)
Box<int>
```

Що тут видно:

- `T` — параметр типу класу. Усередині класу це звичайний тип: поля, параметри, значення, що
  повертаються.
- `map<R>` — узагальнений **метод** із власним параметром `R`, незалежним від `T`.
- `'$T'` друкує `int`: усередині екземпляра `T` відомий у рантаймі. У TypeScript такий рядок
  неможливий.
- `Box(42)` без `<int>`: аргумент типу **виведено** (inferred) з аргументу конструктора.

За домовленістю параметри типу називають однією великою літерою: `T` (type), `E` (element),
`K`/`V` (key/value), `R` (result). Якщо зміст неочевидний, можна довшу назву: `TEntity`.

### Чого не можна робити з `T`

```dart
class Box<T> {
  static T? cached;     // error on purpose
  T create() => T();    // error on purpose
}
```

```
Error: Type variables can't be used in static members.
Error: Couldn't find constructor 'T'.
```

- Статичні члени спільні для всіх `Box<int>`, `Box<String>` тощо — який із `T` їм брати?
  Тому не можна.
- `T()` не можна: компілятор не знає, чи є в `T` конструктор без аргументів. Якщо треба
  створювати `T`, передай фабрику: `Box(T Function() create)`.

## Узагальнені функції та методи

```dart
T maxOf<T extends Comparable<T>>(List<T> items) {
  var best = items.first;
  for (final x in items.skip(1)) {
    if (x.compareTo(best) > 0) best = x;
  }
  return best;
}

void main() {
  print(maxOf(['b', 'c', 'a']));
}
```

```
c
```

Параметр типу оголошують після назви функції: `maxOf<T ...>(...)`. Під час виклику його
зазвичай виводять з аргументів, але можна вказати явно: `maxOf<String>([...])`.

Узагальненими бувають і типи функцій через `typedef` (нижче), і методи узагальненого класу з
власними параметрами (`map<R>` у `Box`), і extension-методи (`extension<T> on List<T>`).

## Обмеження: `extends`

Усередині `maxOf` викликається `x.compareTo(best)`. Без обмеження `T` може бути будь-чим, і
виклик не скомпілюється: в `Object` немає `compareTo`. `T extends Comparable<T>` каже: «`T` —
будь-який тип, що вміє порівнюватися сам із собою». Тепер усередині в `T` є все, що є в
`Comparable<T>`, а той, хто викликає, не може підставити невідповідний тип:

```dart
class User {}

void main() {
  maxOf([User()]); // error on purpose
}
```

```
Error: Inferred type argument 'Comparable<Object?>' doesn't conform to the bound
'Comparable<T>' of the type variable 'T' on 'maxOf'.
```

Без `extends` межа (bound) за замовчуванням — `Object?`: параметр типу приймає все, зокрема
`null`. Щоб заборонити nullable-типи, пиши `T extends Object`.

> ⚠️ **Нюанс: `int` — це `Comparable<num>`, а не `Comparable<int>`.** У `dart:core` оголошено
> `abstract class num implements Comparable<num>`, і `int` це успадковує. Тому сувора межа
> `T extends Comparable<T>` з `int` поводиться несподівано:
>
> ```dart
> final r = maxOf([3, 9, 2]); // T is inferred as num
> print(r);                   // 9
> int i = maxOf([3, 9, 2]);   // error on purpose
> ```
>
> ```
> Error: Inferred type argument 'int' doesn't conform to the bound 'Comparable<T>' of the type
> variable 'T' on 'maxOf'.
> ```
>
> Без контексту компілятор піднімається до `T = num` (а `num` — це `Comparable<num>`), і
> результат має статичний тип `num`. З контекстом `int` вивести нічого не вдається, і
> `maxOf<int>` теж помилка. Якщо функція має працювати з `int`, послаб межу до `T extends
> Comparable<Object>`: `Comparable<num>` — підтип `Comparable<Object>` (про коваріантність далі),
> і `int i = maxOf([3, 9, 2])` компілюється. Ціна — компілятор більше не забороняє порівнювати
> `T` з будь-чим, але всередині функції ти порівнюєш лише `T` з `T`.

### F-bounded типи

`T extends Comparable<T>` — межа, у якій трапляється сам `T`. Такий прийом називають F-bounded
polymorphism. Він потрібен, коли базовий клас хоче повернути **конкретний** тип нащадка:

```dart
abstract class Shape<T extends Shape<T>> {
  T scaled(double factor);
}

class Circle extends Shape<Circle> {
  Circle(this.r);
  final double r;

  @override
  Circle scaled(double factor) => Circle(r * factor);

  @override
  String toString() => 'Circle($r)';
}

void main() {
  print(Circle(2).scaled(1.5));
}
```

```
Circle(3.0)
```

Без `T` метод `scaled` у базовому класі повертав би `Shape`, і після `circle.scaled(2)`
довелося б зводити тип до `Circle`. Код, що працює з будь-якими фігурами, пише `<T extends
Shape<T>>` і отримує той самий `T` на виході. На практиці це трапляється в `Comparable`, у
репозиторіях сутностей і в builder'ах; зловживати не варто, читається важко.

## Дженерики існують у рантаймі

```dart
bool isListOf<T>(Object o) => o is List<T>;

void main() {
  Object o = <int>[1, 2];
  print(o is List<int>);
  print(o is List<String>);
  print(o is List<num>);
  print(o is List<Object>);
  print(o.runtimeType);
  print(isListOf<int>(o));
  print(isListOf<String>(o));
}
```

```
true
false
true
true
List<int>
true
false
```

Об'єкт `<int>[1, 2]` пам'ятає, що він `List<int>`. Усередині `isListOf<T>` параметр `T` — теж
справжній тип у рантаймі, і `o is List<T>` перевіряється чесно.

Що це дає на практиці:

- **Перевірки й патерни за типами колекцій** працюють: `if (value is List<String>)`, `case
  Map<String, Object?>()`.
- **`T` можна використовувати як значення**: `'$T'` у повідомленні про помилку, `T` як ключ у
  `Map<Type, Object>` (так влаштовані service locator'и та провайдери в DI-контейнерах, вправа
  4).
- **Колекція захищає свій тип.** `List<int>` у рантаймі не прийме рядок, навіть якщо статично
  його вдалося туди передати (наступний розділ).
- `whereType<T>()` фільтрує за справжнім типом: `<num>[1, 2.5].whereType<int>()` дає `[1]`.

> 🔁 **У JS/PHP/Vue:** у TypeScript `value as string[]` — лише обіцянка компілятору, нічого не
> перевіряється. Якщо сервер повернув числа, помилка вилізе десь далі. У Dart `value as
> List<String>` перевіряється в рантаймі й падає одразу, на місці зведення типу. У Java (якщо
> траплялася) дженерики стираються, як у TS, тому `instanceof List<Integer>` там заборонено.

### Зворотний бік: `List<dynamic>` — не `List<String>`

Реіфікація означає, що тип об'єкта фіксується **під час створення**. `jsonDecode` не знає, що
ти чекаєш рядки, і створює `List<dynamic>`:

```dart
import 'dart:convert';

void main() {
  final raw = jsonDecode('["a", "b"]');
  print(raw.runtimeType);
  try {
    final names = raw as List<String>;
    print(names);
  } catch (e) {
    print('${e.runtimeType}: $e');
  }
  final names = (raw as List).cast<String>();
  print(names.runtimeType);
  final copy = List<String>.from(raw);
  print(copy.runtimeType);
}
```

```
List<dynamic>
_TypeError: type 'List<dynamic>' is not a subtype of type 'List<String>' in type cast
CastList<dynamic, String>
List<String>
```

Усі елементи — рядки, але сам список — `List<dynamic>`, і зведення до `List<String>` падає. Два
виходи:

- `cast<String>()` — **лінива обгортка**: перевіряє кожен елемент під час читання. Хибний
  елемент виявиться пізніше, коли до нього звернуться:

  ```dart
  final bad = (jsonDecode('[1]') as List).cast<String>(); // no error yet
  print(bad.first.length);
  ```

  ```
  _TypeError: type 'int' is not a subtype of type 'String' in type cast
  ```

- `List<String>.from(raw)` або `[for (final x in raw) x as String]` — **копія**: перевіряє все
  одразу, далі звичайний швидкий `List<String>`. Для даних із JSON це зазвичай краще: помилка на
  межі, а не посеред UI.

## Коваріантність і перевірка, якою за неї платять

`List<int>` — підтип `List<num>`. Це природно читається: список цілих — це список чисел. Таке
правило називається **коваріантністю** (covariance): відношення підтипів аргументів
переноситься на узагальнені типи. У Dart усі узагальнені класи коваріантні за всіма
параметрами.

Для читання це безпечно: з `List<int>` через тип `List<num>` дістаються числа. Для запису — ні:

```dart
void main() {
  List<Object> objs = <int>[1, 2];
  try {
    objs.add('x');
  } catch (e) {
    print('${e.runtimeType}: $e');
  }
  objs.add(3);
  print(objs);
}
```

```
_TypeError: type 'String' is not a subtype of type 'int' of 'value'
[1, 2, 3]
```

Статично все законно: у `List<Object>` є `add(Object)`. Але об'єкт — `List<int>`, і він
відмовляє. Помилку ловить не компілятор, а **перевірка в рантаймі**, яку Dart вставляє в методи
з параметром типу `T` у «записувальній» позиції (`add(T)`, `operator []=(int, T)`, `value =
T`).

Те саме через функцію, де проблему видно гірше:

```dart
void addHalf(List<num> l) => l.add(0.5);

void main() {
  final ints = <int>[1, 2];
  try {
    addHalf(ints);
  } catch (e) {
    print('${e.runtimeType}: $e');
  }
}
```

```
_TypeError: type 'double' is not a subtype of type 'int' of 'value'
```

Чому мова так влаштована:

- **Зручність.** Можна передати `List<int>` у функцію, що приймає `List<num>` і лише читає, — а
  так написано більшість функцій. У мовах із суворою інваріантністю для цього потрібен окремий
  запис типу на кшталт «список чогось, що є `num`».
- **Ціна — помилка в рантаймі замість компіляції** в рідкісному випадку запису, і перевірка типу
  під час кожного запису через такий параметр. Сама перевірка дешева (порівняння типів), але
  вона є завжди: компілятор не може довести, що `List<num>` насправді не `List<int>`. Це
  свідомий компроміс мови між простотою та повною статичною безпекою.

Практичний висновок: **функція, що пише в передану колекцію, — підозріла.** Якщо треба «додати
до списку», повертай новий список (`[...l, 0.5]` — його тип визначається в місці створення) або
приймай найточніший тип.

### Функції — навпаки

Для типів функцій правило щодо параметрів зворотне (контраваріантність):

```dart
void main() {
  void Function(int) handler = (Object o) => print('got $o');
  handler(3);
}
```

```
got 3
```

Функція, що вміє обробляти будь-який `Object`, підходить туди, де чекають обробник `int`.
Навпаки — помилка компіляції, і тут Dart суворий:

```dart
void Function(Object) h = (int i) => print(i); // error on purpose
```

```
Error: A value of type 'void Function(int)' can't be assigned to a variable of type
'void Function(Object)'.
```

### `covariant`: те саме для власних методів

Перевизначаючи метод, не можна звузити тип параметра — це порушило б підстановку. Якщо ти
свідомо погоджуєшся на перевірку в рантаймі, слово `covariant` це дозволяє:

```dart
class Food {}
class Meat extends Food {}
class Grass extends Food {}

abstract class Animal {
  void eat(covariant Food f);
}

class Lion extends Animal {
  @override
  void eat(Meat m) => print('lion eats meat');
}

void feed(Animal a, Food f) => a.eat(f);

void main() {
  feed(Lion(), Meat());
  try {
    feed(Lion(), Grass());
  } catch (e) {
    print('${e.runtimeType}: $e');
  }
}
```

```
lion eats meat
_TypeError: type 'Grass' is not a subtype of type 'Meat' of 'm'
```

Це саме той механізм, яким `List<T>.add(T)` перевіряє аргумент: параметри типу класу в
параметрах методів неявно `covariant`. Трапиться він тобі у Flutter: базовий `State<T>`
оголошує `didUpdateWidget(covariant T oldWidget)`, тому у своєму `State` ти пишеш параметр із
конкретним типом свого віджета.

## Виведення типів: коли писати аргументи явно

Компілятор виводить аргументи типу з двох джерел:

- **знизу вгору** — з аргументів: `Box(42)` → `Box<int>`, `[1, 2.5]` → `List<num>`;
- **згори вниз** — з контексту: `List<int> empty = [];` → `List<int>`, `Box<num> b =
  Box(1);` → `Box<num>`.

```dart
void main() {
  final l = [];
  print(l.runtimeType);
  final l2 = [1, 2.5];
  print(l2.runtimeType);
  final l3 = [1, 'a'];
  print(l3.runtimeType);
  List<int> empty = [];
  print(empty.runtimeType);
}
```

```
List<dynamic>
List<num>
List<Object>
List<int>
```

Зверни увагу на перший рядок: порожній літерал без контексту — `List<dynamic>`, і в нього можна
покласти що завгодно:

```dart
var ids = [];
ids.add('oops'); // compiles: ids is List<dynamic>
```

Коли писати аргумент явно:

1. **Порожні колекції без контексту:** `final ids = <int>[];`, `final byId = <String, User>{};`.
2. **Коли виведення з аргументів дає не той тип.** Класичний приклад — `fold`:

   ```dart
   final sum = [1.5, 2.5].fold(0, (a, b) => a + b); // error on purpose
   ```

   ```
   Error: A value of type 'double' can't be returned from a function with return type 'int'.
   ```

   Початкове значення `0` — `int`, звідси `T = int`, а сума — `double`. Виправлення:
   `fold<double>(0, ...)` або початкове `0.0`.

3. **Публічний API** — типи параметрів і результатів функцій пишуть завжди; локальні змінні —
   `final x = ...` і виведення.
4. **Коли потрібен ширший тип**, ніж у значення: `final items = <num>[1, 2];` — щоб потім
   додати `2.5`.

Щоб аналізатор сам ловив непомітний `dynamic`, в `analysis_options.yaml` є суворі режими:

```yaml
analyzer:
  language:
    strict-inference: true   # warn when inference falls back to dynamic
    strict-raw-types: true   # warn on List instead of List<...>
    strict-casts: true       # no implicit casts from dynamic
```

> ⚠️ **Нюанс.** Якщо аргумент типу нема з чого вивести, він стає межею параметра (за
> замовчуванням `dynamic`): `Box(null)` — це `Box<Null>`, а `Holder()` у класу `Holder<T>` без
> аргументів конструктора — `Holder<dynamic>`. У `Box<Null>` не можна записати нічого, крім
> `null`.

## Generic typedef

`typedef` дає назву типу, зокрема узагальненому. Найчастіше — типам функцій:

```dart
typedef Json = Map<String, Object?>;
typedef Mapper<A, B> = B Function(A);
typedef Pair<T> = (T, T);

void main() {
  Mapper<int, String> f = (i) => '#$i';
  print(f(5));
  Pair<int> p = (1, 2);
  print(p);
  Json j = {'a': 1};
  print(j.runtimeType);
}
```

```
#5
(1, 2)
_Map<String, Object?>
```

`typedef` — **псевдонім**, а не новий тип: `Json` і `Map<String, Object?>` взаємозамінні, і
`runtimeType` про `Json` нічого не знає. Якщо потрібен справді окремий тип поверх наявного, це
extension type (урок 10).

Добрі кандидати на `typedef`: колбеки, що повторюються в сигнатурах (`typedef Validator<T>
= String? Function(T value);`), довгі вкладені типи, записи-пари. Погані — `typedef Str =
String`: це ховає простий тип за ще однією назвою.

## Як це влаштовано всередині

**Об'єкт зберігає свої аргументи типу.** `<int>[]` у пам'яті — це список плюс посилання на опис
типу `List<int>`. Звідси `runtimeType`, `is List<int>` і `'$T'`. Узагальнена функція під час
виклику отримує аргументи типу як приховані параметри: `isListOf<int>(o)` передає `int` нарівні
з `o`.

**Підтипи перевіряються структурно за аргументами.** `C<A>` — підтип `C<B>`, якщо `A` — підтип
`B` (коваріантність). Тому `List<int>` — це `List<num>`, `List<Object>`, `List<Object?>`, а
`Map<String, int?>` — **не** `Map<String, int>`: `int?` ширший за `int`.

**Статика довіряє коваріантності, рантайм перевіряє.** Компілятор дозволяє `List<num> l =
<int>[]` і `l.add(1.5)`, бо бачить лише статичні типи. Щоб програма лишалася **надійною**
(sound: значення типу `int` ніколи не виявиться `double`), у місцях, де параметр типу класу
стоїть у вхідній позиції, компілятор вставляє перевірку. Це та сама ідея, що й в `as`: де статика
не може довести, перевіряє рантайм.

**Чому реіфікація, а не стирання.** Dart компілюється AOT у машинний код, і типи в рантаймі
дають йому дві речі: надійність (`List<int>` справді містить лише `int`, на цьому будуються
оптимізації) і змогу перевіряти типи патернами та `is`. Стирання, як у TS, зробило б `is
List<int>` неможливим, а sound null safety — недовідною для колекцій. Ціна — пам'ять під опис
типів і перевірки під час запису через коваріантні параметри.

**Передбачення в новому випадку.** Запитай себе: (1) який тип в об'єкта **насправді** — той, що
був під час створення літерала чи конструктора; (2) який тип бачить компілятор у цьому місці;
(3) чи пише код через параметр типу. Якщо (1) вужчий за (2) і є запис — можлива помилка в
рантаймі.

## Типові помилки

**1. Порожній літерал без типу.**

```dart
final cache = {};          // Map<dynamic, dynamic>
cache['a'] = 1;
int x = cache['a'];        // compiles: dynamic is assigned without a check at compile time
```

Виправлення: `final cache = <String, int>{};`.

**2. `as List<String>` на даних із JSON.** Падає з `type 'List<dynamic>' is not a subtype of
type 'List<String>' in type cast`, навіть коли всі елементи — рядки. Виправлення:
`List<String>.from(raw)` або `(raw as List).cast<String>()`.

**3. Функція пише в передану колекцію загальнішого типу.**

```dart
void addDefaults(List<num> target) => target.add(0.5);
addDefaults(<int>[]); // TypeError at runtime
```

Виправлення: повертай нову колекцію або вимагай точний тип `List<double>`.

**4. `fold` з початковим `0` і сумою типу `double`.** Помилка `A value of type 'double' can't be
returned from a function with return type 'int'`. Виправлення: `fold<double>(0, ...)`.

**5. `T extends Comparable<T>` і `int`.** Виклик із `List<int>` виводить `T = num`, а з
контекстом `int` не компілюється. Виправлення: межа `Comparable<Object>` або явний `<num>`.

**6. Ключ за `runtimeType` замість аргументу типу.**

```dart
void register<T extends Object>(T instance) => _map[instance.runtimeType] = instance;
```

`register<Logger>(ConsoleLogger())` покладе об'єкт під `ConsoleLogger`, і `get<Logger>()` його не
знайде. Ключ — `T`, а не `runtimeType`. І навпаки, `register(ConsoleLogger())` без явного
`<Logger>` виводить `T = ConsoleLogger`.

**7. `T()` або `static T`.** Помилки `Couldn't find constructor 'T'` і `Type variables can't be
used in static members.` Передавай фабрику `T Function()`; спільний статичний стан тримай поза
узагальненим класом.

## Контрольні запитання

1. Чим дженерики в Dart відрізняються від дженериків TypeScript у рантаймі? Наведи дві речі,
   які в Dart можливі, а в TS — ні.
2. Що надрукує код?

   ```dart
   Object a = <String>['x'];
   print(a is List<Object>);
   print(a is List<int>);
   print(<int?>[] is List<int>);
   print([1, 'a'].runtimeType);
   ```

3. Чому `List<Object> o = <int>[]; o.add('x');` компілюється, але падає? Яку ціну мова платить
   за коваріантність колекцій і навіщо на це йде?
4. Знайди помилку й запропонуй виправлення:

   ```dart
   final total = prices.fold(0, (sum, p) => sum + p); // prices is List<double>
   ```

5. `T maxOf<T extends Comparable<T>>(List<T> items)` — що буде виведено як `T` у `final r =
   maxOf([1, 2]);`? Чому `int r = maxOf([1, 2]);` не компілюється?
6. Чим відрізняються `cast<String>()` і `List<String>.from(...)`? Що обрати для відповіді
   сервера і чому?
7. Чому в узагальненому класі не можна оголосити `static T? cached` і чому не можна викликати
   `T()`?
8. `void Function(Object)` можна присвоїти змінній типу `void Function(int)`, а навпаки — ні.
   Поясни своїми словами, чому це правильно.
9. Що таке F-bounded тип? Навіщо `Shape<T extends Shape<T>>`, якщо можна просто `Shape`?
10. Ти пишеш service locator. Що використати як ключ — `T` чи `instance.runtimeType`? Що станеться
    в `register(ConsoleLogger())` без явного аргументу типу?
11. Чим `typedef Json = Map<String, Object?>` відрізняється від extension type поверх тієї самої
    мапи?
12. У яких випадках аргумент типу варто писати явно, хоча компілятор міг би його вивести?
13. Який тип у `Box(null)` і що можна записати в його поле `value`?

## Вправи

Усі файли — в `exercises/lib/lesson_13/`, тести — `exercises/test/lesson_13_test.dart`.

### 1. ★ Передбач вивід — `predict.dart`

`demo()` перевіряє типи колекцій, коваріантний запис і `'$T'`. Впиши в `expectedOutput()` його
вивід рядок за рядком, не запускаючи.

```bash
dart test test/lesson_13_test.dart --name "exercise 1"
```

Підказки: тип об'єкта фіксується під час створення літерала; `int?` і `int` — різні аргументи;
чим стане `T`, якщо його нема з чого вивести.

### 2. ★ Узагальнені функції — `collections.dart`

`mapNotNull`, `groupBy`, `firstWhereOrNull`. Тест перевіряє не лише значення, а й **тип
результату в рантаймі** (`is Map<int, List<String>>`).

```bash
dart test test/lesson_13_test.dart --name "exercise 2"
```

Підказки: який тип у `{}` без контексту; `putIfAbsent`; перевірка на null в `if` усередині
колекції (`if (x case final v?)`) або звичайна змінна.

### 3. ★★ Клас з обмеженням — `range.dart`

`Range<T extends Comparable<Object>>`: перевірка в конструкторі, `contains`, `overlaps`,
`intersect`. Має працювати з `int`, `double`, `String`, `DateTime`.

```bash
dart test test/lesson_13_test.dart --name "exercise 3"
```

Підказки: у `T` немає операторів `<` і `>`, лише `compareTo`; два відрізки перетинаються, коли
кожен починається не пізніше за кінець іншого; перетин — більший із початків і менший із кінців.

### 4. ★★ Спроєктуй API — `locator.dart`

Service locator, де ключ — аргумент типу. `register`, `replace`, `get`, `maybeGet`, `has`.
Подумай, де потрібне зведення типу і чому воно безпечне.

```bash
dart test test/lesson_13_test.dart --name "exercise 4"
```

Підказки: `Type` — звичайний об'єкт і може бути ключем мапи; `T` усередині узагальненого методу
— значення типу `Type`; `throw` — це вираз.

### 5. ★★★ F-bounded тип — `repository.dart`

`Repository<T extends Entity<T>>`: `save` призначає id через `withId` і повертає конкретний
тип, `find`, `all`, `remove`. Тест оголошує `User extends Entity<User>` і перевіряє, що `save`
повертає `User` з його полями.

```bash
dart test test/lesson_13_test.dart --name "exercise 5"
```

Підказки: яка мапа зберігає порядок вставлення і під час заміни значення лишає ключ на місці;
лічильник id — поле екземпляра, не статичне (чому?); `List.unmodifiable`.

## Далі

- [Generics](https://dart.dev/language/generics)
- [The Dart type system](https://dart.dev/language/type-system) — підтипи, коваріантність,
  `covariant`.
- [Type inference](https://dart.dev/language/type-system#type-inference)
- [Typedefs](https://dart.dev/language/typedefs)

Перед наступним уроком переконайся, що:

- [ ] пишеш узагальнені класи, методи й `typedef` і знаєш, чого не можна робити з `T`;
- [ ] обираєш межу `extends` і знаєш пастку `int` та `Comparable<int>`;
- [ ] пояснюєш, чому `is List<int>` працює в Dart і не працює в TS;
- [ ] передбачаєш `TypeError` під час запису в коваріантну колекцію;
- [ ] пишеш аргументи типу явно в порожніх літералах і `fold`, а не всюди підряд.
