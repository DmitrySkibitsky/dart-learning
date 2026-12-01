# 11. Модифікатори класів і sealed

> **Після уроку ти зможеш:**
> - пояснити, що дозволяють і забороняють `abstract`, `base`, `interface`, `final`, `sealed` і
>   `mixin class` коду в *іншій* бібліотеці, і відновити таблицю за змістом, а не з пам'яті;
> - пояснити, навіщо Dart 3 додав модифікатори: еволюція API, приватні члени,
>   вичерпні перевірки;
> - будувати `sealed`-ієрархії й писати вичерпні `switch` без `default`;
> - проєктувати публічний API бібліотеки: що користувач може успадковувати, що
>   реалізовувати, а що лише використовувати.
>
> **Треба знати:** урок 08 (приватність на рівні бібліотеки), урок 09 (`extends`,
> `implements`, неявні інтерфейси), урок 10 (mixins). `switch`-вирази й патерни за типом
> — урок 03; докладно патерни — урок 14.

## Навіщо це

В уроці 09 ми бачили дві властивості Dart, які зручні користувачеві класу й незручні його
авторові:

1. **Будь-який клас можна `extends`.** Нащадок залежить від реалізації — автор не може
   змінити, який метод кого викликає, не зламавши чужі підкласи (крихкий базовий клас).
2. **Будь-який клас можна `implements`.** Автор не може додати до класу новий метод: кожен,
   хто реалізував клас через `implements`, отримає помилку «член не реалізовано». Додати
   метод — ламальна зміна.

До Dart 3.0 автор бібліотеки не мав способу сказати «цей клас не для успадкування»
або «цей — лише інтерфейс». Були домовленості в документації та анотації (`@sealed` з
`package:meta`), яких компілятор не зобов'язаний дотримуватися.

Dart 3.0 (травень 2023) додав **модифікатори класів**. Вони діють **на межі
бібліотеки**: усередині свого файлу автор робить що завгодно, а іншим бібліотекам дозволено
рівно те, що оголошено. Старі туторіали цих слів не знають і часто радять те, що тепер
не компілюється.

> 🔁 **У PHP:** є `final class` (не можна успадковувати) і `abstract class`, а `interface` —
> окрема сутність. Заборони `implements` для класу в PHP немає — там реалізувати можна
> лише інтерфейс. **У TS:** нічого подібного немає; структурна типізація дає змогу
> підсунути будь-який об'єкт відповідної форми. **У Kotlin** (якщо траплявся) `sealed` і `final`
> за замовчуванням — Dart узяв `sealed` звідти.

## Чотири дії, які можна дозволити або заборонити

Що інша бібліотека може зробити з класом `C`:

| Дія | Код | Чим це загрожує авторові |
|----------|-----|-----------------------|
| створити | `C()` | нічим (якщо клас не абстрактний) |
| успадкувати | `class D extends C` | залежність від реалізації: не можна змінювати внутрішні виклики |
| реалізувати | `class D implements C` | не можна додавати члени; приватних членів у `D` немає |
| підмішати | `class D with C` | усе одразу; до того ж не можна додати конструктор |

Кожен модифікатор — відповідь на питання «що з цього заборонити».

## Модифікатори по одному

Приклади нижче — дві бібліотеки: `api.dart` оголошує класи, `client.dart` їх використовує.
Помилки — вивід `dart analyze` для `client.dart`.

```dart
// api.dart
class Plain {}
abstract class Abs {}
base class Ba {}
interface class If {}
final class Fi {}
sealed class Se {}
abstract interface class AI {}
abstract base class AB {}
mixin class MC {}
base mixin BM {}
```

### Без модифікатора

`class Plain` — усе як в уроці 09: створити, `extends`, `implements`. Підмішати не можна (з Dart
3 для цього потрібен `mixin` або `mixin class`, урок 10).

### `abstract`

Забороняє лише **створення** (`Abs()` → `Abstract classes can't be instantiated.`) і
дозволяє абстрактні члени. Успадковувати й реалізовувати можна. Це не новий модифікатор, але
він поєднується з новими.

### `base`: успадковуй, але не підробляй

```dart
// client.dart
import 'api.dart';

base class E3 extends Ba {}   // ok
class I3 implements Ba {}     // error
class T1 extends Ba {}        // error
```

```
error - The class 'Ba' can't be implemented outside of its library because it's a base class.
error - The type 'T1' must be 'base', 'final' or 'sealed' because the supertype 'Ba' is 'base'.
```

`base` гарантує: **кожен об'єкт типу `Ba` створено через конструктор `Ba`, і він несе його
реалізацію**. Тому:

- `implements` заборонено (це був би об'єкт без коду `Ba`);
- нащадок мусить сам бути `base`, `final` або `sealed` — інакше він відкрив би шпарину:
  `class T1 extends Ba` без модифікатора можна було б `implements` уже в третій
  бібліотеці. Правило **транзитивне** й діє навіть усередині бібліотеки самого `Ba`.

Навіщо це потрібно — головна діра з уроку 09: приватні члени.

```dart
// bank.dart
class Account {
  int _balance = 0;
  int get balance => _balance;
  void deposit(int amount) => _balance += amount;
}

int total(List<Account> accounts) =>
    accounts.fold(0, (sum, a) => sum + a._balance);
```

```dart
// main.dart
import 'bank.dart';

class FakeAccount implements Account {
  @override
  int get balance => 100;
  @override
  void deposit(int amount) {}
}

void main() {
  print(total([Account()..deposit(5)]));
  print(total([FakeAccount()]));
}
```

```
5
Unhandled exception:
NoSuchMethodError: Class 'FakeAccount' has no instance getter '_balance'.
Receiver: Instance of 'FakeAccount'
Tried calling: _balance
```

Компілятор задоволений з обох боків: `FakeAccount` реалізував усе публічне (приватне він і не
може), а `total` законно читає `_balance` в `Account`. Падає в рантаймі. З `base class
Account` рядок `class FakeAccount implements Account` не компілюється:

```
error - The type 'FakeAccount' must be 'base', 'final' or 'sealed' because the supertype 'Account' is 'base'.
error - The class 'Account' can't be implemented outside of its library because it's a base class.
```

Правило на практиці: **якщо бібліотека звертається до приватних членів інших екземплярів
класу (або покладається на те, що конструктор відпрацював — реєстрація, лічильники), клас
має бути `base` або `final`.**

### `interface`: реалізуй, але не успадковуй

```dart
class E4 extends If {}       // error
class I4 implements If {}    // ok
final a4 = If();             // ok
```

```
error - The class 'If' can't be extended outside of its library because it's an interface class.
```

`interface class` закриває **успадкування реалізації**. Усередині бібліотеки методи `If` можуть
викликати один одного, і автор може переписати ці зв'язки: ззовні ніхто не перевизначив
метод у підкласі, бо підкласів ззовні немає. Крихкий базовий клас зникає.

Класу при цьому можна залишити реалізацію за замовчуванням і створювати його напряму. Типовий
випадок — сервіс, який у тестах підміняють фейком (`implements`), але не розширюють.

> ⚠️ **Нюанс.** `interface` не розв'язує другої проблеми: додати член до `interface class` —
> як і раніше ламальна зміна для всіх, хто його `implements`.

### `abstract interface`: чистий інтерфейс

```dart
abstract interface class AI {}
final a7 = AI();            // Abstract classes can't be instantiated.
class E7 extends AI {}      // can't be extended outside of its library
class I7 implements AI {}   // ok
```

Найближче до `interface` з PHP/Java: лише `implements`. Для контракту без реалізації —
`abstract interface class Repository { Future<User?> find(String id); }`.

### `final`: лише використовувати

```dart
final class E5 extends Fi {}      // error
final class I5 implements Fi {}   // error
final a5 = Fi();                  // ok
```

```
error - The class 'Fi' can't be extended outside of its library because it's a final class.
error - The class 'Fi' can't be implemented outside of its library because it's a final class.
```

`final` закриває і успадкування, і реалізацію. Для автора це повна свобода: додати
член, змінити внутрішні виклики, покластися на приватні члени — у користувачів нічого не
зламається. Усередині бібліотеки успадковувати можна, але нащадок мусить бути `base`, `final`
або `sealed` (як у `base`):

```
error - The type 'SameLibExtendsFinal' must be 'base', 'final' or 'sealed' because the supertype 'Fi' is 'final'.
```

Добрий вибір за замовчуванням для класів-значень (урок 09: `==` і успадкування не ладнають) і
для класів, які не задумувалися як точка розширення.

### `sealed`: закритий набір підтипів

```dart
class E6 extends Se {}       // error
class I6 implements Se {}    // error
final a6 = Se();             // Abstract classes can't be instantiated.
```

```
error - The class 'Se' can't be extended, implemented, or mixed in outside of its library because it's a sealed class.
```

`sealed`:

- неявно **abstract** (написати `sealed abstract` — помилка `A 'sealed' class can't be marked
  'abstract' because it's already implicitly abstract`);
- прямі підтипи можна оголосити **лише в тій самій бібліотеці**;
- тому компілятор знає **повний список прямих підтипів** — і може перевірити, що
  `switch` розібрав їх усі. Це головне, про це наступний розділ.

Самі підтипи `sealed`-класу — звичайні класи зі своїми модифікаторами. Якщо підтип не
`final`/`base`/`sealed`, його можна успадковувати ззовні — і це не ламає вичерпності:
нащадок `Rect` однаково `Rect`.

### `mixin class` і `base mixin`

`mixin class MC` (урок 10) — дозволено все: створити, `extends`, `implements`, `with`.
`base mixin BM` — підмішати можна (з `base` у класу, який підмішує), реалізувати не можна:
`The mixin 'BM' can't be implemented outside of its library because it's a base mixin.`
`final mixin` та `interface mixin` не існують (`A mixin can't be declared 'final'`).

## Таблиця

Що можна зробити **з іншої бібліотеки** (✓ — можна):

| Оголошення | Створити | `extends` | `implements` | `with` | Підтипи мусять бути `base`/`final`/`sealed` |
|------------|:---:|:---:|:---:|:---:|:---:|
| `class` | ✓ | ✓ | ✓ | | |
| `abstract class` | | ✓ | ✓ | | |
| `base class` | ✓ | ✓ | | | так |
| `interface class` | ✓ | | ✓ | | |
| `final class` | ✓ | | | | так |
| `sealed class` | | | | | |
| `abstract base class` | | ✓ | | | так |
| `abstract interface class` | | | ✓ | | |
| `abstract final class` | | | | | так |
| `mixin class` | ✓ | ✓ | ✓ | ✓ | |
| `mixin` | | | ✓ | ✓ | |
| `base mixin` | | | | ✓ | так |

Усередині своєї бібліотеки обмеження `base`/`interface`/`final`/`sealed` на `extends` і
`implements` не діють (крім транзитивного правила для підтипів `base` і `final` та
заборони створювати абстрактні). Таблицю не треба зубрити — вона випливає зі змісту:

- `abstract` — не можна створити;
- `base` — не можна підробити (`implements`);
- `interface` — не можна успадкувати реалізацію (`extends`);
- `final` — `base` + `interface`;
- `sealed` — `abstract` + `final` + вичерпність.

`abstract final class` — клас, який не можна ні створити, ні розширити: контейнер для
статичних членів (`abstract final class Colors { static const red = ...; }` — так зроблено
у Flutter).

> ⚠️ **Нюанс.** Кілька типів SDK захищені сильніше за модифікатори: `class MyInt implements
> int` дає `Classes and mixins can't implement 'int'`, `class MyString extends String` —
> `Classes can't extend 'String'`. Це спеціальні правила для `int`, `double`, `bool`,
> `String`, `Null`: VM покладається на їхнє представлення.

## `sealed` і вичерпний `switch`

```dart
// shapes.dart
sealed class Shape {}

final class Circle extends Shape {
  final double radius;
  Circle(this.radius);
}

final class Square extends Shape {
  final double side;
  Square(this.side);
}

class Rect extends Shape {
  final double w, h;
  Rect(this.w, this.h);
}
```

```dart
// main.dart
import 'shapes.dart';

class Banner extends Rect {
  Banner() : super(10, 1);
}

double area(Shape s) => switch (s) {
  Circle(:final radius) => 3.14159 * radius * radius,
  Square(:final side) => side * side,
  Rect(:final w, :final h) => w * h,
};

String size(Shape s) => switch (s) {
  Circle(radius: > 10) => 'big circle',
  Circle() => 'circle',
  Square() || Rect() => 'polygon',
};

void main() {
  for (final s in [Circle(1), Square(2), Rect(2, 3), Banner()]) {
    print('${s.runtimeType}: ${area(s)} ${size(s)}');
  }
}
```

```
Circle: 3.14159 circle
Square: 4.0 polygon
Rect: 6.0 polygon
Banner: 10.0 polygon
```

`switch` без `default` і `_` компілюється, бо розібрано всі три підтипи `Shape`.
`Circle(:final radius)` — **object pattern**: «якщо це `Circle`, дістань `radius`»
(докладно в уроці 14). `Banner` з іншої бібліотеки — підтип `Rect`, і його ловить гілка
`Rect`.

Забули випадок:

```dart
double area(Shape s) => switch (s) {
  Circle(:final radius) => 3.14 * radius * radius,
  Square(:final side) => side * side,
};
```

```
error - The type 'Shape' isn't exhaustively matched by the switch cases since it doesn't match
the pattern 'Rect()'. Try adding a wildcard pattern or cases that match 'Rect()'. -
non_exhaustive_switch_expression
```

Це і є цінність `sealed`: **додав підтип — компілятор показав кожне місце, де його
треба обробити.** Те саме для `switch`-інструкції (statement):

```dart
void old(Shape s) {
  switch (s) {
    case Circle():
      print('circle');
  }
}
```

```
error - The type 'Shape' isn't exhaustively matched by the switch cases since it doesn't match
the pattern 'Square()'. Try adding a default case or cases that match 'Square()'. -
non_exhaustive_switch_statement
```

> ⚠️ **Нюанс.** Гілка з `when` (guard) не вважається такою, що покриває тип: компілятор не знає,
> коли умова хибна.
>
> ```dart
> String guarded(Shape s) => switch (s) {
>   Circle c when c.radius > 10 => 'big',
>   Square() => 'square',
>   Rect() => 'rect',
> };
> ```
>
> ```
> error - The type 'Shape' isn't exhaustively matched by the switch cases since it doesn't
> match the pattern 'Circle()'.
> ```
>
> Після guard'а потрібна гілка без умови (`Circle() => 'circle'`).

Зі звичайним `abstract class` вичерпність не перевірити: підтип може з'явитися в будь-якій
бібліотеці.

```dart
abstract class Animal {}
class Dog extends Animal {}
class Cat extends Animal {}
String sound(Animal a) => switch (a) {
  Dog() => 'woof',
  Cat() => 'meow',
};
```

```
error - The type 'Animal' isn't exhaustively matched by the switch cases since it doesn't match
the pattern 'Animal()'.
```

> ⚠️ **Нюанс.** `default` / `_` у `switch` за `sealed`-типом вимикає головну користь: коли
> додадуть підтип, компілятор змовчить, і новий випадок піде в `default`. Пиши всі гілки
> явно.

> 🔁 **У TS:** discriminated unions — `type Shape = { kind: 'circle', r: number } | { kind:
> 'square', side: number }` і перевірка `never` у `default` — та сама ідея на рівні типів. У
> Dart замість поля `kind` — сам клас, і перевірку робить компілятор без трюків. **У PHP:**
> `match` кидає `UnhandledMatchError` у рантаймі, а статичної перевірки немає (якщо не
> рахувати psalm/phpstan).

### Підкласи vs поліморфізм

Той самий `area` можна було написати методом: `abstract double get area;` у `Shape` і
перевизначення в підкласах (урок 09). Коли що:

- **метод у класі** — коли набір операцій фіксований, а типи додаються (плагіни, віджети):
  новий тип приносить свої реалізації, решта коду не змінюється;
- **`sealed` + `switch`** — коли набір типів фіксований, а операції додаються (результати,
  події, AST, стани екрана): нова операція — нова функція зі `switch`, класи не
  змінюються, і кожна функція бачить усі випадки в одному місці.

Це відома «проблема виразу» (expression problem): не можна водночас безкоштовно
додавати і типи, і операції. `sealed` обирає фіксовані типи.

## Чому Dart 3 додав модифікатори

Три причини, усі — про те, що можна гарантувати статично:

1. **Еволюція API.** Автор пакета хоче випустити мінорну версію з новим методом у класі.
   Якщо клас могли `implements`, це ламальна зміна для всіх, хто його реалізує. З
   `final`/`base` — безпечно. З `interface` автор може змінювати внутрішні виклики, не боячись
   підкласів. Семантичне версіонування (semver) пакетів стає чесним.
2. **Цілісність приватного стану.** Бібліотека, що читає `_поле` в об'єктів свого
   типу, має бути певна, що об'єкт — справжній. `base`/`final` дають цю певність
   (приклад `Account` вище).
3. **Вичерпність.** Патерни й `switch`-вирази в Dart 3 з'явилися одночасно з
   `sealed`: без закритого набору підтипів вичерпний `switch` за класами неможливий.

Ще одна вигода, менш помітна: компілятор, який знає, що в `final class` ніде немає
підкласів, може викликати її методи напряму, без віртуальної диспетчеризації.

### Сумісність

Модифікатори діють для бібліотек із версією мови 3.0+. Класи SDK, які раніше можна
було `implements`, здебільшого зберегли цю можливість (інакше Dart 3 зламав би тисячі
пакетів): наприклад, `class MyFuture implements Future<int>` компілюється (якщо реалізувати
всі члени). Модифікатори — інструмент для *нового* API.

## Проєктування API з модифікаторами

Питання, які варто поставити про кожен публічний клас бібліотеки:

1. **Чи створюватимуть користувачі підтипи?** Ні — `final`. Це найкращий вибір за
   замовчуванням: зняти `final` пізніше — не ламальна зміна, а додати — ламальна.
2. **Чи треба підміняти реалізацію в тестах?** Так, але успадковувати не треба — `interface`
   (або `abstract interface`, якщо реалізації за замовчуванням немає).
3. **Клас — точка розширення зі спільною логікою** (як `State` у Flutter)? `abstract base`:
   успадковуй і перевизначай, але не підробляй; конструктор і приватний стан гарантовано.
4. **Набір варіантів закритий** (результат операції, подія, вузол дерева)? `sealed` з
   `final`-варіантами.
5. **Лише статичні члени?** `abstract final`.

Приклад — бібліотека плагінів із вправи 3 (`exercises/lib/lesson_11/plugin_api.dart`),
заголовки класів:

| Оголошення | Чому |
|------------|--------|
| `final class Registry` | лише використовувати; бібліотека читає його приватний список |
| `abstract base class Plugin` | розширювати; конструктор реєструє плагін, підробка без конструктора неможлива |
| `interface class Clock` | підміняти в тестах; успадковувати реалізацію нема навіщо |
| `sealed class Event` | закритий набір подій |
| `final class Started extends Event` (і `Message`, `Stopped`) | варіанти не розширюються |

Користувач бібліотеки пише `final class MyPlugin extends Plugin`, підставляє
`class FakeClock implements Clock` у тестах і обробляє `Event` вичерпним `switch`. Усього
іншого компілятор зробити не дасть.

> ⚠️ **Нюанс.** Модифікатори — про *інші бібліотеки*. У застосунку, де весь код твій,
> вони потрібні рідше: `sealed` для вичерпності — постійно, `final` для класів-значень —
> часто, решта — коли пишеш пакет або модуль із явною межею.

## Як це влаштовано всередині

**Перевірка під час компіляції, без слідів у рантаймі.** Модифікатори — правила для
аналізатора й компілятора: за кожного `extends`/`implements`/`with` перевіряється, чи в тій самій
бібліотеці оголошено супертип і що дозволяє його модифікатор. У рантаймі модифікаторів немає,
перевірок теж — вартість нульова.

**Межа — бібліотека.** Та сама межа, що й у приватності (урок 08): файл разом із його
`part`-файлами. Тому `sealed`-клас і всі його варіанти мусять лежати в одному файлі (або в
`part`-ах однієї бібліотеки).

**Вичерпність — алгоритм над просторами значень.** Для `switch` компілятор
будує «простір» типу (`Shape` = `Circle` ∪ `Square` ∪ `Rect` для `sealed`), віднімає
покрите кожною гілкою без guard'а й перевіряє, що нічого не лишилося. Для `sealed`
простір розкладається на прямі підтипи, рекурсивно (вкладений `sealed` теж
розкладається). Для звичайного класу розкладати нічого — лишається «`Animal()`», якого немає в
жодній гілці.

**Девіртуалізація.** AOT-компілятор і так бачить усю програму, але для `final` і `sealed`
розробник ще й отримує гарантію на рівні мови, що поведінку не підмінять ззовні.

## Типові помилки

**1. Забути модифікатор у нащадка `base`-класу.**

```dart
class MyPlugin extends Plugin {
  MyPlugin(Registry registry) : super('my', registry);

  @override
  String handle(Event event) => 'ok';
}
```

`The type 'MyPlugin' must be 'base', 'final' or 'sealed' because the supertype 'Plugin' is
'base'.` Виправлення: `final class MyPlugin extends Plugin` (або `base`, якщо його теж
успадковуватимуть).

**2. `extends` від `interface class`.**

```dart
class FakeClock extends Clock {}
```

`The class 'Clock' can't be extended outside of its library because it's an interface
class.` Виправлення: `implements Clock` і реалізувати члени.

**3. `default` у `switch` за `sealed`.**

```dart
String label(Shape s) => switch (s) {
  Circle() => 'circle',
  _ => 'other',
};
```

Компілюється, але коли додадуть `Triangle`, компілятор змовчить. Перелічи всі варіанти.

**4. Варіанти `sealed`-класу в різних файлах.**

```dart
// shape.dart
sealed class Shape {}
// circle.dart
import 'shape.dart';
final class Circle extends Shape {}
```

`The class 'Shape' can't be extended, implemented, or mixed in outside of its library because
it's a sealed class.` Усі прямі підтипи — в одній бібліотеці (один файл або `part`).

**5. Відкриті класи-значення.** `class Money` з `==` за полями без `final` — нащадок із
зайвим полем порушить симетрію `==` (урок 09). Роби такі класи `final`.

**6. Ставити модифікатори «для краси» всередині застосунку.** `interface class` для класу,
який ніхто не реалізує, лише заважає читати. Модифікатор — рішення про межу, а не
прикраса.

## Контрольні запитання

1. Чому додавання методу до звичайного публічного класу — ламальна зміна для пакета? Який
   модифікатор робить його безпечним?
2. Що гарантує `base` і чому нащадок `base`-класу теж мусить бути `base`, `final` або
   `sealed`?
3. Поясни на прикладі `Account` з `_balance`, як `implements` з іншої бібліотеки призводить до
   `NoSuchMethodError`. Чому компілятор не ловив цього до Dart 3?
4. Чим `interface class` відрізняється від `abstract interface class`? Коли що?
5. Чи можна в тій самій бібліотеці успадкувати `final class`? З якими обмеженнями?
6. Віднови за змістом: що інша бібліотека може зробити з `abstract base class`? З
   `sealed class`?
7. Чому `sealed` неявно `abstract`?
8. Чи компілюється код і чому?

   ```dart
   sealed class Result {}
   final class Ok extends Result {}
   final class Err extends Result {}
   String f(Result r) => switch (r) {
     Ok() => 'ok',
     Err() when true => 'err',
   };
   ```

9. У бібліотеці A: `sealed class Node {}` і `class Leaf extends Node {}`. У бібліотеці B:
   `class ColoredLeaf extends Leaf {}`. Чи компілюється B? Чи ламає це вичерпний `switch`
   за `Node` у бібліотеці C?
10. Чим поганий `_ =>` у `switch` за `sealed`-типом? Коли він усе ж доречний?
11. Обери модифікатор і поясни: (а) `HttpClient` пакета, який користувачі підміняють у
    тестах; (б) `Money` — клас-значення; (в) `Widget`-подібна база, від якої користувачі
    успадковують свої класи, а бібліотека розраховує на її приватний стан; (г) результат
    `LoginResult` з варіантами `Success`, `WrongPassword`, `Locked`; (д) набір констант
    кольорів.
12. Коли новий варіант краще додати підкласом `sealed`-ієрархії зі `switch` у функціях, а
    коли — підкласом із перевизначеними методами?
13. Чому `abstract final class` — не суперечність?

## Вправи

Заготовки — в `exercises/lib/lesson_11/`, тести — `exercises/test/lesson_11_test.dart`.
Модифікатори діють між бібліотеками, тому у вправі 3 два файли: наданий
`plugin_api.dart` і твій `plugins.dart`; тест — третя бібліотека.

### 1. ★ Таблиця з пам'яті — `modifiers.dart`

Заповни `allowedOutside` і `subtypesMustBeRestricted` для восьми видів оголошень, **не
підглядаючи в таблицю уроку**: виведи кожну відповідь зі змісту модифікатора. Потім запусти
тест.

```bash
dart test test/lesson_11_test.dart --name "exercise 1"
```

Підказки: розділ «Таблиця», список із п'яти рядків під нею; `switch`-вираз за enum —
вичерпний, як за `sealed`.

### 2. ★★ Результат платежу — `payment.dart`

Дано `sealed`-ієрархію `PaymentResult`. Напиши `describe` одним вичерпним
`switch`-виразом (без `default` і `_`, з guard'ом для короткого очікування) та `isSettled`.

```bash
dart test test/lesson_11_test.dart --name "exercise 2"
```

Підказки: розділ «`sealed` і вичерпний `switch`»; гілка з константою в патерні —
`Paid(cents: 0)`; гілка з `when` не покриває тип — після неї потрібна гілка без умови;
`Duration` порівнюється через `<`.

### 3. ★★ Плагіни в іншій бібліотеці — `plugins.dart`

Дано `plugin_api.dart` (не змінюй): `final class Registry`, `abstract base class Plugin`,
`interface class Clock`, `sealed class Event`. У `plugins.dart` оголоси свої класи й
поверни їх з `fixedClock`, `greeter` та `uptime`. Яке ключове слово (`extends` чи
`implements`) і який модифікатор у твоїх класів — підкаже компілятор, якщо помилишся;
прочитай його повідомлення й поясни собі, чому так.

```bash
dart test test/lesson_11_test.dart --name "exercise 3"
```

Підказки: розділи «`base`» та «`interface`»; класи можна зробити приватними (`_Greeter`):
користувачеві потрібен тип `Plugin`, а не твій клас; `switch` за `Event` з іншої бібліотеки —
вичерпний, бо `Event` `sealed`.

### 4. ★★★ Спроєктуй JSON-значення — `json.dart`

`sealed class Json` і шість варіантів. Виріши, які модифікатори потрібні варіантам, щоб ззовні
не можна було ні додати сьомий вид, ні підсунути «особливий рядок» (підклас `JsonString`).
Напиши `Json.from` (зі звичайних значень Dart, з `ArgumentError` для непідтримуваних) і
`encode` — один метод у `Json` з вичерпним `switch` за `this`. Тест містить свою функцію зі
`switch` за `Json` без `_` — вона компілюється лише для `sealed`.

```bash
dart test test/lesson_11_test.dart --name "exercise 4"
```

Підказки:
- тести не можуть перевірити, що твої варіанти `final` (код, який не компілюється, не можна
  запустити) — це рішення на твоєму сумлінні; порівняй із розв'язком і його коментарем;
- `Json.from` — теж `switch` за значенням, з патернами типів (`bool b =>`, `List<Object?>
  list =>`) і `_` наприкінці: тут `_` доречний, `Object?` не `sealed`;
- порядок екранування важливий: спочатку `\`, потім `"`.

## Далі

- [Class modifiers](https://dart.dev/language/class-modifiers)
- [Class modifiers for API maintainers](https://dart.dev/language/class-modifiers-for-apis)
- [Branches: exhaustiveness checking](https://dart.dev/language/branches#exhaustiveness-checking)
- [Patterns](https://dart.dev/language/patterns)

Перед уроком 12 переконайся, що можеш:

- [ ] вивести таблицю модифікаторів із чотирьох дій (створити, `extends`, `implements`,
      `with`) і змісту кожного слова;
- [ ] пояснити, яку проблему розв'язує `base` (приватні члени, конструктор) і яку —
      `interface` (крихкий базовий клас);
- [ ] написати `sealed`-ієрархію і `switch` за нею без `default`, і прочитати помилку
      невичерпного `switch`;
- [ ] обрати модифікатори для публічних класів своєї бібліотеки й обґрунтувати вибір.
