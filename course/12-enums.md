# 12. Enums

> **Після уроку ти зможеш:**
> - оголосити простий і «розширений» (enhanced) enum з полями, конструктором і методами;
> - зберігати значення enum у JSON і базі даних та надійно зчитувати їх назад через `byName` і
>   `asNameMap`;
> - писати вичерпні (exhaustive) `switch` за enum і розуміти, коли `_` або `default`
>   шкодять;
> - вирішувати, де тримати дані, що стосуються кожного значення: у самому enum, а не в мапах,
>   розкиданих кодом.
>
> **Треба знати:** класи й конструктори (урок 08), інтерфейси (09), mixins (10), sealed (11).

## Навіщо це

У кожному застосунку є закриті набори значень: статус замовлення, роль користувача, тип бази
даних, режим відображення. У PHP до 8.1 їх писали константами класу:

```php
class Status {
    const DRAFT = 'draft';
    const PUBLISHED = 'published';
}
function label(string $status): string { ... }
```

У TypeScript — union рядкових літералів (`type Status = 'draft' | 'published'`) або `enum`. Усі
ці варіанти мають одну проблему: значення — це рядок, а функція приймає `string`. Її можна
викликати з будь-яким рядком, одруківка в `case` компілюється, а забута гілка виявляється лише в
продакшені.

Той самий підхід на Dart:

```dart
// String constants: typos compile.
class Status {
  static const draft = 'draft';
  static const published = 'published';
}

String label(String status) {
  switch (status) {
    case Status.draft:
      return 'Чернетка';
    case 'publisehd':
      return 'Опубліковано';
    default:
      return '???';
  }
}

void main() {
  print(label(Status.published));
}
```

```
???
```

Ні аналізатор, ні компілятор нічого не помітили: одруківка `'publisehd'` — цілком законний рядок,
а `default` проковтнув промах. Enum розв'язує це на рівні типів: `Status` стає окремим типом зі
скінченним, відомим компілятору набором значень. Звідси три переваги, заради яких enum і існує:

1. **Не можна передати «не те».** Функція `label(Status s)` не прийме рядок `'publisehd'`.
2. **Компілятор знає всі значення.** `switch` без однієї гілки — помилка компіляції, а не баг.
3. **Дані значення живуть поруч із ним.** Підпис, колір, вага — поля самого enum, а не мапи,
   розкидані по проєкту.

> 🔁 **У JS/PHP/Vue:** enum у Dart значно ближчий до `enum` із PHP 8.1 (backed enums, методи,
> інтерфейси), ніж до `enum` із TypeScript. TS-enum компілюється в об'єкт із числами та зворотним
> відображенням, і `Status.Draft` — це просто `0`. У Dart значення enum — це об'єкт (екземпляр
> класу), а не число й не рядок.

## Простий enum

```dart
enum Status { draft, published, archived }

void main() {
  print(Status.values);
  print(Status.published.index);
  print(Status.published.name);
  print(Status.published);
  print(Status.draft == Status.draft);
  print(identical(Status.draft, Status.values.first));
  print(Status.draft is Enum);
  print(Status.draft.runtimeType);
}
```

```
[Status.draft, Status.published, Status.archived]
1
published
Status.published
true
true
true
Status
```

Що кожен enum має «безкоштовно»:

| Член | Що це |
|------|-------|
| `Status.values` | константний `List<Status>` усіх значень у порядку оголошення |
| `.index` | позиція значення у `values`, від нуля |
| `.name` | ім'я значення як рядок: `'published'` |
| `.toString()` | `'Status.published'`: ім'я типу, крапка, ім'я значення |

> ⚠️ **Нюанс.** `toString()` повертає `'Status.published'`, а не `'published'`. Для тексту,
> який зберігаєш або показуєш, бери `.name`. Інтерполяція `'$status'` викликає `toString()`, і в
> JSON потрапить `"Status.published"`; через `byName` його вже не прочитаєш назад.

`values` змінити не можна: це константний список.

```dart
Status.values.add(Status.draft);
```

```
UnsupportedError: Unsupported operation: Cannot add to an unmodifiable list
```

Кожне значення — єдиний екземпляр (константа). Тому `==` у enum — це порівняння посилань, а
`identical(Status.draft, Status.values.first)` істинне. Створити ще один екземпляр не можна:

```dart
final s = Status(); // error on purpose
```

```
Error: Enums can't be instantiated.
```

Аналізатор формулює це інакше: `Generative enum constructors can only be used to create an enum
constant.` Успадкуватися від enum теж не можна (`'Status' is an enum and can't be extended or
implemented.`): якби це було можливо, набір значень перестав би бути закритим, і вичерпний
`switch` утратив би сенс.

### Dot shorthands

Починаючи з Dart 3.10, там, де тип уже відомий з контексту, ім'я enum можна пропустити й
написати `.published`. Старі туторіали цього не знають.

```dart
enum Status { draft, published, archived }

String describe(Status s) => switch (s) {
  .draft => 'чернетка',
  .published => 'опубліковано',
  .archived => 'в архіві',
};

void main() {
  Status s = .published;
  print(describe(s));
  print(s == .published);
  final List<Status> visible = [.published, .archived];
  print(visible);
}
```

```
опубліковано
true
[Status.published, Status.archived]
```

Контекст — це оголошений тип змінної, параметра, елемента колекції або значення `switch`. У
`final s = .published;` типу немає, і компілятор не знає, чий це `.published`:

```
Error: No type was provided to find the dot shorthand 'published'.
```

## Збереження і зчитування: `name`, `byName`, `asNameMap`

Enum живе в пам'яті програми. Для JSON, бази даних, `SharedPreferences`, URL його треба
перетворити на рядок або число, а потім прочитати назад. Правило одне: **зберігай `name`, а не
`index`**.

Чому не `index`: він означає лише позицію в оголошенні. Додай значення в середину — і всі
збережені числа почнуть означати інше:

```dart
enum V1 { pending, paid }
enum V2 { pending, refunded, paid } // the next release

void main() {
  print(V1.paid.index);
  print(V2.values[V1.paid.index]);
}
```

```
1
V2.refunded
```

Оплачене замовлення, яке стара версія записала як `1`, нова версія прочитала як повернене.
Жодної помилки — просто хибні дані. `name` переживає перестановку та вставку значень; ламає його
лише перейменування, і тоді це видно одразу.

Зчитати назад можна двома способами.

```dart
enum Status { draft, published, archived }

void main() {
  print(Status.values.byName('archived'));
  try {
    Status.values.byName('Archived');
  } catch (e) {
    print('${e.runtimeType}: $e');
  }
  print(Status.values.asNameMap());
  print(Status.values.asNameMap()['nope']);
}
```

```
Status.archived
ArgumentError: Invalid argument (name): No enum value with that name: "Archived"
{draft: Status.draft, published: Status.published, archived: Status.archived}
null
```

- `values.byName(name)` — суворий: незнайоме ім'я кидає `ArgumentError`. Підходить, коли дані
  записувала твоя ж програма і чуже значення означає пошкоджені дані.
- `values.asNameMap()` — повертає `Map<String, Status>`; пошук незнайомого ключа дає `null`.
  Підходить, коли вхід зовнішній (URL, відповідь сервера, старий конфіг) і для невідомого
  значення є розумна заміна: `map[raw] ?? Status.draft`.

Обидва порівнюють імена **з урахуванням регістру**: `'Archived'` — це не `archived`. Якщо вхід
може прийти в іншому регістрі, приведи його сам до пошуку.

> ⚠️ **Нюанс.** `byName` лінійно перебирає `values` під час кожного виклику, а `asNameMap()`
> щоразу будує нову мапу. Для enum із п'яти значень це неважливо. Якщо розбираєш мільйон рядків,
> побудуй мапу один раз (`final _byName = Status.values.asNameMap();` на верхньому рівні) і
> використовуй її повторно.

`jsonEncode` не вміє кодувати enum: значення треба перетворити на рядки самостійно.

```dart
import 'dart:convert';

enum Status { draft, published, archived }

class Post {
  Post(this.title, this.status);
  final String title;
  final Status status;

  Map<String, Object?> toJson() => {'title': title, 'status': status.name};

  static Post fromJson(Map<String, Object?> j) =>
      Post(j['title'] as String, Status.values.byName(j['status'] as String));
}

void main() {
  try {
    jsonEncode({'s': Status.draft});
  } catch (e) {
    print('${e.runtimeType}: $e');
  }
  final json = jsonEncode(Post('Hi', Status.published).toJson());
  print(json);
  final back = Post.fromJson(jsonDecode(json) as Map<String, Object?>);
  print(back.status);
}
```

```
JsonUnsupportedObjectError: Converting object to an encodable object failed: Instance of 'Status'
{"title":"Hi","status":"published"}
Status.published
```

> 🔁 **У JS/PHP/Vue:** у PHP 8.1 backed enum (`enum Status: string { case Draft = 'draft'; }`)
> сам зберігає рядок, а `Status::from('draft')` / `Status::tryFrom('x')` — прямі відповідники
> `byName` і `asNameMap()[x]`. У Dart рядкове значення за замовчуванням — це `name`; якщо формат
> зберігання має відрізнятися від імені, заведи для нього окреме поле (див. нижче).

## Enhanced enums: поля, конструктори, методи

Починаючи з Dart 2.17, enum може мати поля, конструктор, getters і методи. Такий enum називають
«розширеним» (enhanced). Синтаксис: значення перелічуються з аргументами конструктора, після
списку — крапка з комою, далі звичайне тіло класу.

```dart
enum Priority {
  low('Низький', 1),
  medium('Середній', 2),
  high('Високий', 3);

  const Priority(this.label, this.weight);

  final String label;
  final int weight;

  bool get isUrgent => this == high;
  Priority get next => values[(index + 1) % values.length];
}

void main() {
  print(Priority.high.label);
  print(Priority.high.next);
  print(Priority.low.isUrgent);
  print(Priority.values.map((p) => p.weight).toList());
}
```

```
Високий
Priority.low
false
[1, 2, 3]
```

Усередині тіла enum значення доступні без префікса (`high`, `values`), як статичні члени.

Правила — і чому вони саме такі:

- **Усі поля екземпляра `final`.** Значення enum — константа, спільна для всієї програми. Якби
  поле можна було змінювати, `Priority.high.weight = 10` в одному місці непомітно змінило б його
  всюди.

  ```dart
  enum Counter {
    a;
    int hits = 0; // error on purpose
  }
  ```

  ```
  Error: Enum constructors are constant so all fields must be final.
  ```

  Аналізатор (і IDE) формулює те саме коротше: `Enums can only declare final fields. Try making
  the field final.`

- **Конструктор константний.** Значення створюються під час компіляції. Слово `const` перед
  конструктором можна пропустити — він однаково лишається константним, і правило про
  `final`-поля діє. Прийнято писати `const` явно: так читачеві одразу зрозуміло, що аргументи
  мають бути константами.
- **Генеративний конструктор викликається лише у списку значень.** Ззовні `Priority('x', 4)` не
  викличеш. Натомість можна оголосити `factory`-конструктор, який *обирає* наявне значення:

  ```dart
  enum Priority {
    low(1),
    high(3);

    const Priority(this.weight);
    final int weight;

    factory Priority.fromWeight(int w) =>
        values.firstWhere((p) => p.weight == w);
  }

  void main() {
    print(Priority.fromWeight(3));
  }
  ```

  ```
  Priority.high
  ```

  Для невідомої ваги `firstWhere` кине `StateError: Bad state: No element`; у реальному коді
  передай `orElse` або поверни `null` зі статичного методу.

- **Не можна перевизначити `==`, `hashCode`, `index`, `values`.** Це зламало б гарантію «одне
  значення — один об'єкт».

  ```
  Error: An enum can't declare a non-abstract member named '=='.
  Error: An enum can't declare a non-abstract member named 'index'.
  ```

`toString()` перевизначати можна, але краще не варто: багато хто очікує в логах звичний вигляд
`Status.draft`. Для тексту, який бачить користувач, заведи поле або getter `label`.

### Приклад більший

Класичний приклад із документації Dart — планети з масою та радіусом:

```dart
enum Planet implements Comparable<Planet> {
  mercury(mass: 3.303e+23, radius: 2.4397e6),
  earth(mass: 5.976e+24, radius: 6.37814e6);

  const Planet({required this.mass, required this.radius});

  final double mass;
  final double radius;

  static const double g = 6.67300E-11;

  double get surfaceGravity => g * mass / (radius * radius);

  @override
  int compareTo(Planet other) => mass.compareTo(other.mass);
}

void main() {
  print(Planet.earth.surfaceGravity.toStringAsFixed(2));
  final sorted = [...Planet.values]..sort();
  print(sorted);
}
```

```
9.80
[Planet.mercury, Planet.earth]
```

Тут видно ще три речі: іменовані параметри в конструкторі enum, статичні константи та
`implements`.

## Enum реалізує інтерфейси й підмішує mixins

Enum може реалізовувати (`implements`) будь-який інтерфейс і підмішувати mixins через `with`.
Це дає змогу передавати значення enum туди, де очікують абстракцію, а не конкретний enum.

```dart
abstract interface class Labeled {
  String get label;
}

mixin Describe on Enum {
  String describe() => 'value #$index ($name)';
}

enum Color with Describe implements Labeled {
  red,
  green;

  @override
  String get label => name.toUpperCase();
}

void show(Labeled l) => print(l.label);

void main() {
  print(Color.green.describe());
  show(Color.red);
}
```

```
value #1 (green)
RED
```

`mixin Describe on Enum` можна підмішати в будь-який enum: обмеження `on Enum` дає mixin'у
доступ до `index` і `name`. Так пишуть спільну поведінку для багатьох enum без дублювання.

> ⚠️ **Нюанс.** Enum за замовчуванням **не** `Comparable`. `Priority.low.compareTo(Priority.high)`
> не скомпілюється: `The method 'compareTo' isn't defined for the type 'Priority'.` Порядок
> оголошення — не завжди змістовний порядок. Якщо він потрібен, реалізуй `Comparable` сам, як
> `Planet` вище, або сортуй готовими компараторами:
>
> ```dart
> print(Enum.compareByIndex(Priority.low, Priority.high)); // -2
> print(Enum.compareByName(Priority.low, Priority.high));  // 1
> ```
>
> `compareByIndex` повертає різницю індексів, а не обов'язково -1/0/1.

## Вичерпний switch

Компілятор знає всі значення enum. Тому `switch` за enum можна перевірити на повноту.

```dart
enum Status { draft, published, archived }

String describe(Status s) => switch (s) {
  Status.draft => 'draft',
  Status.published => 'published',
};
```

Це помилка компіляції (навмисна):

```
Error: The type 'Status' is not exhaustively matched by the switch cases since it doesn't
match 'Status.archived'.
Try adding a wildcard pattern or cases that match 'Status.archived'.
```

Починаючи з Dart 3.0, це працює і для `switch`-**інструкції** (statement), а не лише для виразу:

```dart
void f(Status s) {
  switch (s) {
    case Status.draft:
      print('d');
  }
}
```

```
Error: The type 'Status' is not exhaustively matched by the switch cases since it doesn't
match 'Status.published'.
```

Ось головний практичний сенс enum. Ти додаєш `Status.scheduled` — і компілятор перелічує кожне
місце в програмі, де треба подумати про новий статус. З рядковими константами ти шукав би їх
`grep`'ом і сподівався нічого не пропустити.

Кілька значень в одній гілці об'єднуються через `||` (логічний патерн, докладно в уроці 14):

```dart
switch (Status.archived) {
  case Status.draft || Status.published:
    print('active');
  case Status.archived:
    print('gone');
}
```

```
gone
```

### `_` і `default` вимикають перевірку

```dart
bool isVisible(Status s) => switch (s) {
  Status.published => true,
  _ => false,
};
```

Це працює, але компілятор більше не допоможе: новий `Status.scheduled` мовчки потрапить у `_` і
стане невидимим. Чи це добре — вирішувати тобі щоразу:

- якщо правило за змістом «усе, крім X» і нове значення справді має до нього потрапити — `_`
  доречний;
- якщо нове значення потребує рішення — перелічи всі гілки явно. Це кілька зайвих рядків, і
  вони окупаються вже з першим доданим значенням.

> ⚠️ **Нюанс.** `switch` за `String` ніколи не буває вичерпним без `default`/`_`: рядків
> нескінченно багато. Тому перетворюй зовнішній рядок на enum **один раз, на межі**
> (`byName`, `asNameMap`), а далі програмою передавай уже enum.

## Enum замість рядкових констант, дані — на значенні

Дві помилки проєктування трапляються постійно.

**Перша — рядкові чи числові константи замість enum.** Ми вже бачили, до чого це призводить:
проходить будь-який рядок, одруківки компілюються, `switch` не перевіряється. Якщо набір значень
закритий (ти можеш перелічити їх усі в коді), це enum. Рядки лишаються тільки на межах: те, що
бачить користувач, SQL, те, що прийшло із сервера, і формат зберігання.

**Друга — дані значень у мапах деінде.**

```dart
// Somewhere in the UI layer
const statusLabels = {Status.draft: 'Чернетка', Status.published: 'Опубліковано'};
// Somewhere in the API layer
const statusCodes = {Status.draft: 0, Status.published: 1, Status.archived: 2};
```

Додали `Status.archived` — `statusCodes` виправили, а про `statusLabels` забули. Компілятор
промовчить: мапа може й не містити ключа.

```dart
print(statusLabels[Status.archived]);
```

```
null
```

Правильно — оголосити ці дані разом зі значенням, полем enum:

```dart
enum Status {
  draft('Чернетка', 0),
  published('Опубліковано', 1),
  archived('В архіві', 2);

  const Status(this.label, this.code);
  final String label;
  final int code;
}
```

Тепер нове значення без підпису не скомпілюється: параметри конструктора обов'язкові.

Коли поведінка залежно від значення потрібна в **іншому шарі**, про який enum знати не повинен
(enum — у моделі даних, а колір — це UI), не заводь мапу, а пиши вичерпний `switch` у тому шарі:

```dart
// ui/status_badge.dart: ARGB colours are a UI decision, not a property of a status.
int statusColor(Status s) => switch (s) {
  Status.draft => 0xFF9E9E9E,
  Status.published => 0xFF4CAF50,
  Status.archived => 0xFF795548,
};
```

Результат той самий: нове значення — помилка компіляції саме тут. Відмінність лише в тому, де
живе знання. Правило вибору:

| Дані | Де тримати |
|------|------------|
| Властивість самого значення, потрібна всюди (вага, код зберігання, біт у масці) | поле enum |
| Рішення конкретного шару (колір в UI, текст помилки, SQL під діалект) | вичерпний `switch` у цьому шарі |
| Ніколи | `Map<Enum, X>` десь збоку та `if (x == A) ... else ...` |

`if (status == Status.draft) ... else ...` — те саме, що `_`: коли додадуть значення, гілка
`else` мовчки його поглине.

## Як це влаштовано всередині

Оголошення

```dart
enum Status { draft, published }
```

компілятор перетворює приблизно на такий клас (це не справжній код, а модель):

```dart
final class Status extends _Enum {        // _Enum implements Enum: index, _name
  const Status._(int index, String name) : super(index, name);

  static const Status draft = Status._(0, 'draft');
  static const Status published = Status._(1, 'published');
  static const List<Status> values = [draft, published];

  @override
  String toString() => 'Status.$_name';
}
```

З цієї моделі випливають усі правила уроку:

- Значення — `static const` поля: їх створюють під час компіляції та **канонізують** (одне
  значення — один об'єкт у всій програмі). Звідси `identical` і дешеве `==` за посиланням.
- Конструктор закритий від зовнішнього світу, а клас фактично `final`: ніхто не може додати
  значення ні конструктором, ні успадкуванням. Саме тому компілятор і може довести вичерпність
  `switch`.
- Поля — це поля константного об'єкта, тому тільки `final`, а аргументи — константи.
- `index` і `name` — поля спільного базового класу всіх enum. Формально `name` — розширення
  `EnumName` над `Enum`; тому воно є в будь-якого enum і перевизначити його не можна.
- Значення enum — константи, отже їх можна використовувати всюди, де потрібна константа: у
  `const`-колекціях, у значеннях параметрів за замовчуванням, у `case`.

Перевірка вичерпності — частина загального механізму патернів Dart 3 (урок 14): тип enum для неї
— «об'єднання» його значень, так само як sealed-клас (урок 11) — об'єднання його підтипів. Якщо
кожне значення покрите хоча б однією гілкою, `switch` повний.

## Типові помилки

**1. Зберігати `index`.**

```dart
prefs.setInt('status', status.index);
```

Після вставки значення в середину enum старі дані зчитуються як інші значення (приклад із
`V1`/`V2` вище). Виправлення: `prefs.setString('status', status.name)` і
`Status.values.asNameMap()[raw]` під час зчитування.

**2. Зберігати `toString()` або інтерполяцію.**

```dart
json['status'] = '$status'; // "Status.draft"
Status.values.byName(json['status']); // ArgumentError
```

Виправлення: `status.name`.

**3. `byName` для зовнішніх даних.** Сервер надіслав новий статус, про який застосунок ще не
знає, і `byName` кидає `ArgumentError` посеред розбору. Для чужих даних використовуй
`asNameMap()[raw] ?? fallback` або поверни `null` і обробляй його.

**4. `default` «про всяк випадок».**

```dart
switch (status) {
  case Status.draft: ...
  case Status.published: ...
  default: ...
}
```

Якщо всі значення вже перелічено, `default` нічого не додає, окрім того, що нове значення
пройде мовчки. Прибери його, і компілятор нагадуватиме про нові значення.

**5. Змінне поле в enum.** `int hits = 0;` — помилка компіляції `Enums can only declare final
fields`. Якщо треба щось рахувати за значеннями, тримай лічильники ззовні: `Map<Status, int>`
тут доречна, бо це не дані значення, а стан програми.

**6. Очікувати `Comparable`.** `list.sort()` на `List<MyEnum>` компілюється, але падає під час
виконання, якщо enum не реалізує `Comparable`: `sort()` без компаратора приводить елементи до
`Comparable`.

```dart
final l = [Priority.high, Priority.low]..sort();
```

```
_TypeError: type 'Priority' is not a subtype of type 'Comparable<dynamic>' in type cast
```

Виправлення: `..sort(Enum.compareByIndex)` або реалізувати `compareTo`.

**7. Порівнювати з одним значенням у чужому шарі.** `if (kind == DriverKind.postgres) 'a' else
'b'` — завтра з'явиться `mysql`, і він отримає `'b'`. Пиши вичерпний `switch` або заведи поле
`isServer` у самому enum.

## Контрольні запитання

1. Чому `label(String status)` з рядковими константами небезпечніша за `label(Status status)`?
   Назви три конкретні переваги enum.
2. Що виведе код?

   ```dart
   enum Fruit { apple, banana, cherry }
   void main() {
     print(Fruit.cherry.index);
     print('${Fruit.banana}');
     print(Fruit.values.asNameMap()['Banana']);
   }
   ```

3. Чому значення enum зберігають за `name`, а не за `index`? У якому випадку підводить і `name`?
4. Коли обрати `byName`, а коли `asNameMap()`? Чим відрізняється їхня поведінка для невідомого
   імені?
5. Чому всі поля enum зобов'язані бути `final`? Що зламалося б, якби це було не так?
6. Знайди помилку:

   ```dart
   enum Unit {
     meter(1),
     kilometer(1000);
     const Unit(this.factor);
     final int factor;
   }
   final custom = Unit(500);
   ```

7. Чим `switch` із гілкою `_` відрізняється від `switch`, де перелічено всі значення, якщо
   сьогодні обидва компілюються й працюють однаково?
8. У проєкті в UI є `const roleNames = {Role.admin: 'Адмін', Role.user: 'Користувач'};`. Що
   станеться, коли додадуть `Role.guest`? Запропонуй дві альтернативи й скажи, коли яку обрати.
9. Чому від enum не можна успадкуватися і не можна створити його екземпляр ззовні? Як це
   пов'язано з перевіркою вичерпності?
10. Чи можна зробити в enum `factory`-конструктор? Чим він відрізняється від звичайного
    конструктора enum?
11. Що станеться з `[Priority.high, Priority.low]..sort()` для звичайного enum без `implements
    Comparable`? Як відсортувати за порядком оголошення?
12. Навіщо писати `mixin Describe on Enum`, а не просто `mixin Describe`?
13. Ти зберігаєш набір прав в одному числі як бітову маску. Чому біт краще зберігати полем
    (`read(1), write(2)`), а не обчислювати як `1 << index`?

## Вправи

Усі файли — у `exercises/lib/lesson_12/`, тести — `exercises/test/lesson_12_test.dart`.

### 1. ★ Передбач вивід — `predict.dart`

У файлі є функція `demo()`, яка друкує властивості простого enum. Не запускаючи її, впиши в
`expectedOutput()` рядки, які вона надрукує, у порядку виводу. Тест запускає `demo()` і порівнює
рядок за рядком.

```bash
dart test test/lesson_12_test.dart --name "exercise 1"
```

Підказки: чим `toString()` відрізняється від `name`; чи враховує `asNameMap()` регістр; скільки
об'єктів існує для одного значення enum.

### 2. ★ Розбір збережених рядків — `parse.dart`

Реалізуй `tryParseStatus` (ніколи не кидає винятків, ігнорує пробіли й регістр) і
`parseStatusList` (суворий розбір списку через кому, `FormatException` з ім'ям невідомого
значення).

```bash
dart test test/lesson_12_test.dart --name "exercise 2"
```

Підказки: який із двох способів зчитування підходить для «повернути `null`», а який — для «знаю,
що робити з промахом»; мапу імен досить побудувати один раз; `throw` — це вираз, і він може
стояти праворуч від `??`.

### 3. ★★ Enhanced enum — `data_size.dart`

Перетвори getters-заглушки `bytes` і `symbol` на `final`-поля, які задає константний
конструктор, допиши `toBytes` і статичний `format`.

```bash
dart test test/lesson_12_test.dart --name "exercise 3"
```

Підказки: `values` упорядкований, і найбільша відповідна одиниця — остання, у якої `bytes` не
більше за число; `toStringAsFixed`; байти друкуються без дробової частини.

### 4. ★★ Вичерпний switch в іншому шарі — `order_flow.dart`

Реалізуй граф переходів статусів замовлення `nextStatuses` як `switch`-вираз без `_`, а на його
основі — `isFinal` і `isValidHistory`.

```bash
dart test test/lesson_12_test.dart --name "exercise 4"
```

Підказки: дві гілки з однаковим результатом об'єднуються через `||`; коли закінчиш, тимчасово
додай до `OrderStatus` значення `returned` і подивися, де компілятор вимагатиме рішення, — потім
прибери його.

### 5. ★★★ Спроєктуй API — `permissions.dart`

Спроєктуй два enum: `Permission` з явним бітом для зберігання і `Role` з набором прав, `can`,
порівнянням за силою ролі та статичним `minimalFor`. А ще функції `encodePermissions` і
`decodePermissions`, які відкидають невідомі біти. Вимоги — у doc-коментарях.

```bash
dart test test/lesson_12_test.dart --name "exercise 5"
```

Підказки: чи можна передати `Set` у константний конструктор enum; для `compareTo` у пам'яті
`index` допустимий, а для зберігання — ні (чому?); маска всіх відомих бітів обчислюється через
`encodePermissions` від усіх значень; `values` перебираються від найслабшої ролі до найсильнішої.

## Далі

- [Enumerated types](https://dart.dev/language/enums) — мова: прості та enhanced enums.
- [Branches: exhaustiveness checking](https://dart.dev/language/branches#exhaustiveness-checking)
- [Dot shorthands](https://dart.dev/language/dot-shorthands)
- [`Enum` class](https://api.dart.dev/dart-core/Enum-class.html) і
  [`EnumByName`](https://api.dart.dev/dart-core/EnumByName.html)

Перед наступним уроком переконайся, що:

- [ ] знаєш, що дають `values`, `index`, `name` і `toString()` та чим відрізняються останні два;
- [ ] зберігаєш enum за `name` і свідомо обираєш між `byName` та `asNameMap()`;
- [ ] умієш оголосити enum з полями, константним конструктором, методами й інтерфейсом;
- [ ] пишеш `switch` за enum без `_`, коли нове значення має вимагати рішення;
- [ ] тримаєш дані значення в самому enum або у `switch` свого шару, а не в мапах.
