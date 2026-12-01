# 04. Null safety

> **Після уроку ти зможеш:** пояснити, що означає «звукова null safety» і що вона
> гарантує; читати й писати типи `T` і `T?`; передбачити, де компілятор просуне
> nullable-змінну до не-nullable, а де ні, і пояснити, чому поля й геттери не
> просуваються; обрати між `?`, `!`, `late` і `required` та назвати ціну кожного.
> **Треба знати:** урок 02 (типи, `Never`, звукова система типів) і урок 03 (`?.`, `??`,
> `??=`, `is`).

## Навіщо це

Найчастіша помилка в JS — `Cannot read properties of undefined`, у PHP — `Call to a member
function on null`. Обидві виникають під час роботи, часто далеко від місця, де з'явився `null`.
TypeScript зі `strictNullChecks` ловить частину таких помилок, але лише під час перевірки типів: з
`any`, JSON або неакуратного `as` `null` однаково просочується.

У Dart (з версії 2.12, а з Dart 3.0 — завжди, без можливості вимкнути) `null` входить у тип
явно. `String` — це рядок і ніколи не `null`. `String?` — рядок або `null`. Компілятор не
дасть звернутися до `.length` у `String?`, доки ти не доведеш, що там не `null`. І оскільки
система типів звукова (урок 02), це гарантія, а не підказка: якщо змінна типу
`String`, під час роботи в ній рядок.

Ціна — треба розуміти, як компілятор «доводить» відсутність `null`, і чому інколи він
цього зробити не може, хоча тобі все очевидно. Це і є урок.

## Nullable і non-nullable типи

```text
          Object?
          /    \
     Object     Null
       |
     String    ← String? = String | Null
```

- `T?` — об'єднання `T` і `Null`. `String` — підтип `String?`: рядок можна передати туди,
  де чекають `String?`, але не навпаки.
- Єдине значення типу `Null` — `null`.
- Тип без `?` ніколи не містить `null`.

```dart
void main() {
  String s = null;
  String? maybe;
  print(maybe.length);
}
```

```text
error - A value of type 'Null' can't be assigned to a variable of type 'String'. ... - invalid_assignment
error - The property 'length' can't be unconditionally accessed because the receiver can be 'null'. Try making the access conditional (using '?.') or adding a null check to the target ('!'). - unchecked_use_of_nullable_value
```

Nullable-змінна без ініціалізатора дорівнює `null`. Non-nullable локальна змінна без
ініціалізатора допустима, але читати її можна лише після присвоєння на всіх шляхах
виконання — це перевіряє компілятор (див. «Аналіз потоку»).

Те, де стоїть `?`, змінює зміст:

```dart
List<int?> a = [1, null]; // список є завжди, елементи можуть бути null
List<int>? b;             // списку може не бути, але елементи не null
```

> 🔁 **У JS/PHP/Vue:** `String?` — це `string | null` у TypeScript і `?string` у PHP. Відмінність
> від TS: у Dart немає `undefined`, і немає способу обійти перевірку через `any`, — `dynamic`
> пропустить, але перевірить під час роботи й кине виняток.

## Аналіз потоку і просування типу

Компілятор відстежує, що відомо про змінну в кожній точці програми (flow analysis).
Після перевірки на `null` nullable-змінна **просувається** (promotion) до non-nullable
типу:

```dart
int lengthOf(String? text) {
  if (text == null) return 0;
  return text.length;
}

String describe(Object? value) {
  if (value is String && value.isNotEmpty) {
    return 'string of ${value.length}';
  }
  if (value is! int) return 'not an int';
  return 'int ${value.isEven ? 'even' : 'odd'}';
}

void main() {
  print(lengthOf(null));
  print(lengthOf('abc'));
  print(describe('hi'));
  print(describe(''));
  print(describe(3));
  String? name;
  name ??= 'default';
  print(name.length);
}
```

```text
0
3
string of 2
not an int
int odd
7
```

Що просуває:

- `if (x != null) { ... }` — усередині гілки `x` не `null`;
- `if (x == null) return;` (або `throw`, `break`, `continue`) — після `if` `x` не `null`: шлях
  з `null` закінчився;
- `x != null && x.isNotEmpty` — права частина `&&` виконується, лише якщо ліва істинна;
- `x == null || x.isEmpty` — права частина `||` виконується, лише якщо ліва хибна;
- `x is String`, `x is! int` з виходом — те саме для типів;
- `x ??= value` — після нього `x` не `null`;
- присвоєння не-nullable значення: `String? s; s = 'a';` — далі `s` вважається `String`;
- виклик функції з типом результату `Never` — шлях, на якому її викликано, не продовжується.

Останнє робить зручними власні функції-перевірки:

```dart
Never fail(String message) => throw StateError(message);

int parsePort(String text) {
  final port = int.tryParse(text);
  if (port == null) fail('not a number: $text');
  return port;
}
```

Якщо оголосити `fail` як `void`, просування не буде:

```text
error - A value of type 'int?' can't be returned from the function 'parsePort' because it has a return type of 'int'. - return_of_invalid_type
```

### Коли просування ламається: замикання

```dart
void main() {
  String? captured = 'a';
  void reset() {
    captured = null;
  }
  reset();
  if (captured != null) print(captured.length);
}
```

```text
error - The property 'length' can't be unconditionally accessed because the receiver can be 'null'. ... - unchecked_use_of_nullable_value
```

Змінну записує замикання, а його можуть викликати між перевіркою і використанням.
Компілятор не стежить, коли викликається замикання, тому не просуває такі змінні
взагалі.

## Чому поля й геттери не просуваються

Найнесподіваніше правило null safety:

```dart
class User {
  User(this.name, this._email);
  String? name;
  final String? _email;
  String? get nick => name;

  void show() {
    if (name != null) print(name.length);
    if (_email != null) print(_email.length);
    if (nick != null) print(nick.length);
  }
}
```

```text
error - errs.dart:8:34 - The property 'length' can't be unconditionally accessed because the receiver can be 'null'. ... - unchecked_use_of_nullable_value
         - 'name' refers to a public property so it couldn't be promoted.  See https://dart.dev/go/non-promo-public-field at errs.dart:3:11.
error - errs.dart:10:34 - The property 'length' can't be unconditionally accessed because the receiver can be 'null'. ... - unchecked_use_of_nullable_value
         - 'nick' refers to a public property so it couldn't be promoted.  See https://dart.dev/go/non-promo-public-field at errs.dart:5:15.
```

Перевірка `name != null` є, використання в тому самому рядку, — і все одно помилка. Причина в
тому, що `name` — не змінна, а **звернення до властивості**. У Dart кожне поле — це геттер (і
сетер), і між двома зверненнями значення може змінитися:

1. **Підклас може перевизначити поле геттером**, який щоразу повертає різне:

```dart
class Box {
  Box(this.value);
  final int? value;
}

class FlakyBox extends Box {
  FlakyBox() : super(1);
  var _reads = 0;

  @override
  int? get value => _reads++ == 0 ? 1 : null;
}

void main() {
  Box box = FlakyBox();
  print(box.value != null);
  print(box.value);
}
```

```text
true
null
```

Перевірка пройшла, а наступне читання повернуло `null`. Якби компілятор просунув
`box.value` після перевірки, звуковість зламалася б. Навіть `final` не рятує: `final`
забороняє присвоєння полю, але не забороняє підкласу (зокрема в іншому пакеті) підмінити
його геттером.

2. **Нефінальне поле може змінити будь-який виклик** між перевіркою й використанням: метод,
   який ти викликав, може присвоїти полю `null`. Компілятор не аналізує, що роблять
   викликані методи.

3. **Геттер** — це функція, вона може повернути що завгодно під час кожного виклику.

### Виняток: приватні фінальні поля (з Dart 3.2)

`_email` у прикладі вище просунувся, помилки в рядку 9 немає. З Dart 3.2 просуваються поля,
які **приватні** і **фінальні**: приватне ім'я видно лише у своїй бібліотеці, компілятор
бачить її цілком і може довести, що геттера з таким іменем ніхто не оголосив. Старі статті
кажуть «поля не просуваються ніколи» — це вже неточно.

Умови суворі, і в разі порушення аналізатор пояснює причину:

```dart
class A {
  A(this._x, this._y);
  int? _x;
  final int? _y;
  int f() {
    if (_x != null) return _x + 1;
    return 0;
  }
  int g() {
    if (_y != null) return _y + 1;
    return 0;
  }
}

class B {
  int? get _y => null;
}
```

```text
error - priv.dart:6:31 - The operator '+' can't be unconditionally invoked because the receiver can be 'null'. ...
         - '_x' refers to a non-final field so it couldn't be promoted.  See https://dart.dev/go/non-promo-non-final-field at priv.dart:3:8.
error - priv.dart:10:31 - The operator '+' can't be unconditionally invoked because the receiver can be 'null'. ...
         - '_y' couldn't be promoted because there is a conflicting getter in class 'B'.  See https://dart.dev/go/non-promo-conflicting-getter at priv.dart:16:12.
```

Геттер `_y` в іншому класі тієї самої бібліотеки скасовує просування `_y` всюди: компілятор не
розрізняє, на якому об'єкті викликано `_y`.

### Як працювати з полями

```dart
class Profile {
  Profile(this.bio, this._nickname);
  final String? bio;
  final String? _nickname;

  int bioLength() {
    final bio = this.bio;
    if (bio == null) return 0;
    return bio.length;
  }

  int nicknameLength() {
    if (_nickname == null) return 0;
    return _nickname.length;
  }

  int bioLengthWithPattern() {
    if (bio case final text?) return text.length;
    return 0;
  }
}

void main() {
  final p = Profile('hello', 'ann');
  print(p.bioLength());
  print(p.nicknameLength());
  print(p.bioLengthWithPattern());
  print(p.bio?.length ?? 0);
}
```

```text
5
3
5
5
```

Чотири способи, за спаданням частоти:

1. **Скопіювати в локальну змінну.** `final bio = this.bio;` — значення прочитано один
   раз, локальну змінну ніхто не змінить, і вона просувається. Це не обхід, а чесне
   рішення: ти явно фіксуєш значення на момент перевірки.
2. **Null-aware оператори**, якщо потрібен один вираз: `bio?.length ?? 0`.
3. **Патерн** `if (bio case final text?)` — перевірка й копіювання в одному рядку (патерни
   — урок 14).
4. **Зробити поле приватним і фінальним**, якщо це й так правильно за змістом.

`!` — не в цьому списку навмисно.

## Оператор `!`

`x!` каже компілятору: «тут не `null`, повір». Тип виразу стає не-nullable.
Якщо ти помилився — виняток під час роботи:

```dart
void main() {
  String? maybe;
  try {
    print(maybe!.length);
  } catch (e) {
    print(e);
  }
}
```

```text
Null check operator used on a null value
```

`!` перетворює помилку компіляції на помилку виконання — тобто скасовує те, заради чого null
safety існує. Виправданий він там, де ти знаєш більше за компілятор і це знання
**локально очевидне**:

```dart
final values = <String, int>{'a': 1};
print(values['a']! + 1); // ключ щойно покладено
```

Якщо для `!` потрібен коментар «тут точно не null, бо...», майже завжди краще
переписати: скопіювати в локальну змінну, повернути значення за замовчуванням, кинути
зрозумілий виняток.

> ⚠️ **Нюанс.** `map[key]` завжди повертає `V?`: ключа може не бути. Це найчастіше
> джерело `!` у коді. Альтернативи: `map[key] ?? default`, `if (map[key] case final v?)`,
> або власна функція, яка кидає виняток зі зрозумілим текстом.

## `late`

`late` — обіцянка: «змінну буде ініціалізовано до першого читання, але компілятор не
може цього довести». Два варіанти:

```dart
class Counter {
  late final int start;
}

void main() {
  final c = Counter();
  c.start = 1;
  try {
    c.start = 2;
  } catch (e) {
    print(e);
  }
  late String config;
  var ready = DateTime.now().year > 2000;
  if (ready) config = 'loaded';
  print(config);
}
```

```text
LateInitializationError: Field 'start' has already been initialized.
loaded
```

- `late` без ініціалізатора: записати можна потім; читання до запису кидає
  `LateInitializationError: Field 'x' has not been initialized.` (урок 02).
- `late final` без ініціалізатора: записати можна **один раз**; повторний запис — помилка під
  час роботи. Для локальної змінної компілятор ловить очевидний випадок сам:
  `late final int x; x = 1; x = 2;` — помилка
  `The late final local variable is already assigned.`
- `late` з ініціалізатором: ліниве обчислення під час першого читання (урок 02).

**Ціна `late`:**

- **Ризик.** Перевірка переїхала з компіляції на виконання. Помилка з `late` спливе в
  користувача, а не в редакторі.
- **Час виконання.** Для `late`-поля без ініціалізатора компілятор не знає, чи записано
  його, тому кожне читання перевіряє спеціальне значення-маркер «не ініціалізовано» і за
  потреби кидає виняток. Для лінивого `late` кожне читання перевіряє, чи обчислено
  значення. Це недорого, але не безкоштовно — у гарячому циклі краще скопіювати в локальну
  змінну.
- **Пам'ять і тестованість.** Об'єкт із `late`-полями існує в «напівготовому» стані, і
  компілятор не допомагає відрізнити готове від неготового.

Коли `late` доречний:

- поле ініціалізує фреймворк за своїм протоколом: у Flutter `State.initState`
  викликається до першого `build`, і `late final AnimationController controller;`,
  присвоєний в `initState`, — стандартний прийом (урок 23);
- ліниве обчислення дорогого значення: `late final total = _computeTotal();`;
- циклічні посилання між об'єктами, які не можна створити одночасно.

Коли не доречний: «не хочу писати `?` і перевірки». Якщо значення справді може не
бути — це `T?`, і код має цей випадок обробляти.

> ⚠️ **Нюанс.** Лінивий `T?`-кеш через `T? _cache; T get value => _cache ??= compute();`
> ламається, коли `compute()` законно повертає `null`: його викликатимуть щоразу.
> `late final T value = compute();` відрізняє «ще не обчислено» від «обчислено, і це `null`»
> (вправа 4).

## Іменовані параметри і `required`

Докладно параметри функцій — в уроці 05. Тут — як вони взаємодіють з `null`.

```dart
void connect({required String host, required int? port, bool secure = false, String? user}) {
  print('$host:${port ?? 'default'} secure=$secure user=$user');
}

void main() {
  connect(host: 'db', port: null);
  connect(port: 5432, host: 'db', user: 'ann');
}
```

```text
db:default secure=false user=null
db:5432 secure=false user=ann
```

Іменований параметр за замовчуванням необов'язковий, а отже, може бути відсутнім. Тому в нього
три варіанти:

| Оголошення | Можна не передати? | Може бути `null`? |
|------------|--------------------|--------------------|
| `String? user` | так, буде `null` | так |
| `bool secure = false` | так, буде значення за замовчуванням | ні |
| `required String host` | ні | ні |
| `required int? port` | ні | так, але передати треба явно |

`required int? port` — «код, що викликає, мусить подумати про порт і явно сказати, що його немає».
Пропуск — помилка компіляції:

```text
error - The named parameter 'port' is required, but there's no corresponding argument. Try adding the required argument. - missing_required_argument
```

Іменований non-nullable параметр без значення за замовчуванням і без `required` не скомпілюється:
якби код, що викликає, його не передав, у ньому опинився б `null`.

## Null-aware оператори: зведення

| Запис | Значення |
|--------|----------|
| `a ?? b` | `a`, якщо не `null`, інакше `b` |
| `a ??= b` | присвоїти `b`, якщо `a` — `null` |
| `a?.b` | `null`, якщо `a` — `null`, інакше `a.b`; обриває весь ланцюжок |
| `a?[i]` | `null`, якщо `a` — `null`, інакше `a[i]` |
| `a?..b()` | каскад, лише якщо `a` не `null` |
| `[...?list]` | вставити елементи, якщо `list` не `null` |
| `[?x]` | вставити `x`, якщо він не `null` (з Dart 3.8) |
| `a!` | `a`, а якщо `null` — виняток |

```dart
void main() {
  final users = {'a': {'email': 'a@x'}};
  print(users['b']?['email']);
  print(users['a']?['email']);
  String? middle;
  final parts = ['Ann', ?middle, 'Smith'];
  print(parts);
}
```

```text
null
a@x
[Ann, Smith]
```

`?middle` у літералі колекції — **null-aware елемент**, з'явився в Dart 3.8; старі
туторіали пишуть `if (middle != null) middle`. Докладніше — урок 06.

## `Never` і null safety

`Never` (урок 02) — тип виразу, який не повертає керування. В аналізі потоку він
означає «цей шлях закінчився», тому:

- `throw` — вираз типу `Never`, і `x ?? (throw ArgumentError(...))` має тип `T`, а не
  `T?`;
- після виклику функції, що повертає `Never`, компілятор вважає шлях мертвим і просуває
  змінні, як після `return`.

```dart
String requireEnv(Map<String, String> env, String key) =>
    env[key] ?? (throw StateError('missing $key'));
```

`env[key]` — `String?`, але `?? (throw ...)` прибирає `null`: права частина або дає рядок, або
не повертається взагалі.

## Дженерики і `null`

Параметр типу `T` без обмеження може бути nullable: `Box<int?>` допустимий, і всередині класу
`T` може виявитися `null`. Якщо `null` неприпустимий, обмеж параметр:

```dart
class Box<T extends Object> {
  Box(this.value);
  final T value;
}
```

```text
// Box<int?>(null):
error - 'int?' doesn't conform to the bound 'Object' of the type parameter 'T'. ... - type_argument_not_matching_bounds
```

Докладно — урок 13.

## Як це влаштовано всередині

- **Типи.** `Null` — окремий клас, а `T?` — об'єднання. Non-nullable `T` не включає
  `Null`, тому «`null` замість об'єкта» перестає бути можливим значенням, а не лише
  забороненим.
- **Аналіз потоку** — це обчислення для кожної точки програми множини фактів про локальні
  змінні: «`x` не `null`», «`x` — `String`», «`x` точно присвоєна». На злитті гілок
  лишаються лише факти, істинні в обох. Факт знімається під час присвоєння змінній. Тому
  компілятор може довіряти фактам лише про те, що не змінюється без його відома: локальні
  змінні, які не записуються із замикань, і приватні фінальні поля без
  конфліктних геттерів.
- **Звуковість** (урок 02) означає, що компілятор може не перевіряти `null` там, де тип
  non-nullable: в AOT-коді немає перевірок перед викликом методу в `String`. Перевірки лишаються
  лише в явних місцях: `!`, `as`, `late`, `dynamic`.
- **`late`** реалізовано через маркер «не ініціалізовано» в самому полі. Читання — порівняння з
  маркером і, якщо збіглося, виняток (або обчислення ініціалізатора для лінивого варіанта).
- **Немає змішаного режиму.** У Dart 2.x можна було запускати код із null safety разом зі старим
  кодом без неї, і гарантії послаблювалися. З Dart 3.0 весь код — із null safety, і гарантії
  повні.

## Типові помилки

**`!` після перевірки поля.**

```dart
if (user.name != null) print(user.name!.length);
```

Працює, доки ніхто не змінить код. Копіюй у локальну змінну:
`final name = user.name; if (name != null) print(name.length);`.

**`late` замість `?`.** `late String error;` для значення, яке буває не завжди, — це
`LateInitializationError` у продакшені. Якщо значення може не бути, тип — `String?`.

**`late`-поле, яке читають до ініціалізації.** Наприклад, поле, задане в методі `load()`,
і геттер, викликаний до `load()`. Роби об'єкт готовим під час створення (параметр конструктора)
або явно nullable.

**`map[key]!` для зовнішніх даних.** JSON із сервера, параметри запиту — ключа може не бути.
Використовуй `??` зі значенням за замовчуванням або кидай виняток зі зрозумілим текстом.

**Іменований параметр без `required` і значення за замовчуванням.**

```dart
void greet({String name}) {}
```

```text
error - The parameter 'name' can't have a value of 'null' because of its type, but the implicit default value is 'null'. Try adding either an explicit non-'null' default value or the 'required' modifier. - missing_default_value_for_parameter
```

Потрібно `{required String name}`, `{String name = 'guest'}` або `{String? name}`.

**`?.` там, де `null` неможливий.** `a?.trim()?.length` — другий `?.` зайвий, аналізатор
попередить: `The receiver can't be 'null' because of short-circuiting`.

**`String?` у публічному API «про всяк випадок».** Кожен код, що викликає, буде змушений обробляти
`null`. Роби non-nullable усе, що може бути non-nullable, і nullable — лише те, що
справді буває порожнім.

## Контрольні запитання

1. Що гарантує тип `String` у Dart і чим це відрізняється від `string` у TypeScript зі
   `strictNullChecks`?
2. Чим відрізняються `List<String?>`, `List<String>?` і `List<String?>?`? Наведи приклад значення,
   допустимого для одного й неприпустимого для іншого.
3. Чому цей код не компілюється і як його виправити без `!`?

   ```dart
   class Order {
     double? discount;
     double total(double price) {
       if (discount != null) return price - discount;
       return price;
     }
   }
   ```

4. Якщо зробити поле з запитання 3 `final double? _discount;`, чи буде просування? За яких
   умов воно знову зникне?
5. Поясни на прикладі, як підклас може зламати просування `final`-поля.
6. Чи компілюється код? Чому?

   ```dart
   int count(String? s) {
     if (s == null || s.isEmpty) return 0;
     return s.length;
   }
   ```

7. Що надрукує код?

   ```dart
   String? a;
   print(a?.length);
   print(a?.length ?? -1);
   a ??= 'xy';
   print(a.length);
   ```

8. Чим `required int? port` відрізняється від `int? port` в іменованих параметрах? Коли потрібен
   перший варіант?
9. У чому ризик і в чому ціна `late`? Назви випадок, де `late` — правильний вибір, і випадок,
   де він маскує помилку проєктування.
10. Чому `late final T value = compute();` краще, ніж `T? _cache; T get value => _cache ??=
    compute();`, коли `T` може бути nullable?
11. Чому локальна змінна, яку записує замикання, не просувається після перевірки
    на `null`?
12. Як `Never` допомагає аналізу потоку? Що зміниться, якщо функцію `fail` оголосити з типом
    результату `void`?
13. Знайди проблему:

    ```dart
    final config = jsonDecode(text) as Map<String, Object?>;
    final port = config['port']! as int;
    ```

## Вправи

Файли — в `exercises/lib/lesson_04/`, тести — `exercises/test/lesson_04_test.dart`.

### Вправа 1 ★ — передбач

Файл `predictions.dart`: шість запитань про типи, просування й помилки. Дай відповідь, потім перевір
кожне твердження сам в окремому файлі з `dart analyze` і `dart run`.

```bash
dart test test/lesson_04_test.dart --name "exercise 1"
```

Підказки: розділи «Чому поля й геттери не просуваються», «`late`», «Оператор `!`».

### Вправа 2 ★ — порт

Файл `port.dart`: `parsePort(String? text)` повертає `int?`, `portOrDefault` — `int`.

```bash
dart test test/lesson_04_test.dart --name "exercise 2"
```

Підказки: `int.tryParse` уже повертає `int?`. Після `if (x == null) return null;` далі
`x` не `null`. Друга функція — один рядок.

### Вправа 3 ★★ — контакти

Файл `contacts.dart`: `emailOf` і `emailsOf` над `Map<String, Map<String, String?>>`. У цій
структурі `null` може з'явитися на трьох рівнях: немає користувача, немає поля, поле дорівнює
`null`.

```bash
dart test test/lesson_04_test.dart --name "exercise 3"
```

Підказки: `?[]` і `?.` обривають ланцюжок; порожній рядок після `trim()` теж треба перетворити на
`null`. У другій функції результат `emailOf` — `String?`, а в список треба покласти `String`:
як просунути?

### Вправа 4 ★★ — ліниве значення

Файл `lazy.dart`, клас `Lazy<T>`: значення обчислюється під час першого читання і лише один раз —
зокрема коли результат обчислення `null`.

```bash
dart test test/lesson_04_test.dart --name "exercise 4"
```

Підказки: можна змінювати оголошення членів, зберігаючи їхні імена й типи: геттер може стати
полем. Нюанс у розділі «`late`» про кеш через `??=` — це рівно останній тест.

### Вправа 5 ★★★ — чернетка і стаття (проєктування)

Файл `article.dart`. `Article` — готова стаття, у неї заголовок і текст є завжди, і тип це
виражає (`String`, не `String?`). `ArticleDraft` — чернетка, де будь-яке поле може бути відсутнім.
Метод `build()` — єдиний шлях від чернетки до статті: він або повертає повну
статтю, або кидає `StateError` зі списком відсутніх полів.

Обмеження: без `!` і без `late` — тест читає файл і перевіряє це.

```bash
dart test test/lesson_04_test.dart --name "exercise 5"
```

Підказки: поля чернетки публічні й не просуваються. Розділ «Як працювати з полями».
Допоміжна функція «обрізати й перетворити порожнє на `null`» знадобиться тричі.

## Далі

- [Sound null safety](https://dart.dev/null-safety)
- [Understanding null safety](https://dart.dev/null-safety/understanding-null-safety)
- [Fixing type promotion failures](https://dart.dev/tools/non-promotion-reasons)

Перед наступним уроком перевір, що ти:

- [ ] читаєш `T?` як «`T` або `null`» і знаєш, що `T` ніколи не `null`;
- [ ] знаєш, що просуває змінну, і чому поля (крім приватних фінальних) і геттери
      не просуваються;
- [ ] копіюєш поле в локальну змінну замість `!`;
- [ ] використовуєш `late` лише для ініціалізації за протоколом і для лінивих значень;
- [ ] обираєш між `T?`, значенням за замовчуванням і `required` для іменованих параметрів.
