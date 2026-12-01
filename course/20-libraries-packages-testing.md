# 20. Бібліотеки, пакети й тести

> **Після уроку ти зможеш:**
> - пояснити, що таке бібліотека в Dart і як працює приватність через `_`;
> - керувати імпортами: `show`, `hide`, `as`, `export`, `deferred`; розуміти, чому `part`
>   краще не використовувати;
> - читати й писати `pubspec.yaml`: обмеження версій, `dev_dependencies`, lock-файл,
>   pub workspaces;
> - налаштовувати аналізатор і лінти в `analysis_options.yaml`;
> - писати тести на `package:test`: групи, `setUp`/`tearDown`/`addTearDown`, матчери,
>   асинхронні тести, винятки, фейки замість моків.
>
> **Треба знати:** класи та інтерфейси (уроки 08–09), `Future` і `Stream` (уроки 17–18).

## Навіщо це

У PHP ти пишеш `namespace App\Billing;` і `use App\Billing\Invoice;`, Composer вантажить класи за
PSR-4, а видимість задається `private`/`protected`/`public` на рівні класу. У Vue/TS — ES-модулі:
`import { ref } from 'vue'`, `export default`, усе, що не експортовано, не видно ззовні, а
залежності в `package.json` із `^1.2.3`.

Dart ближчий до ES-модулів, але має свої правила:

- одиниця коду — **файл-бібліотека**, а не клас і не namespace;
- приватність — **на рівні бібліотеки**, а не класу, і задається ім'ям (`_`), а не ключовим
  словом;
- усе публічне у файлі видно тому, хто його імпортував, без окремого `export`;
- пакетний менеджер — `pub`, він ближчий до Composer, ніж до npm: одна версія кожного пакета на весь
  застосунок, без вкладених `node_modules`.

Тести — `package:test`, схожий на Jest/Vitest (`describe` ↔ `group`, `it` ↔ `test`,
`beforeEach` ↔ `setUp`) і на PHPUnit з його `assertThat`-матчерами.

## Файл — це бібліотека

Кожен `.dart`-файл — бібліотека. Імпорт підключає **всі публічні** імена файлу:

```dart
/// Money in minor units (cents).
class Money {
  Money(this._cents);
  final int _cents;

  int get cents => _cents;

  Money operator +(Money other) => Money(_cents + other._cents);

  @override
  String toString() => '${_cents ~/ 100}.${(_cents % 100).toString().padLeft(2, '0')}';
}

String _format(int cents) => '$cents c';

String debugFormat(Money m) => _format(m._cents);
```

Це `src/money.dart`. Імена, що починаються з `_`, видно лише всередині цієї бібліотеки. Метод
`operator +` звертається до `other._cents` іншого екземпляра — можна, бо код у тій самій
бібліотеці. Спроба з іншого файлу:

```dart
import 'src/money.dart';

void main() {
  final m = Money(100);
  print(m._cents);
}
```

```
privacy.dart:5:11: Error: The getter '_cents' isn't defined for the type 'Money'.
```

(Тут і далі помилки компіляції — так, як їх друкує `dart run`; аналізатор в IDE формулює так
само, але коротше.)

Чому так, а не `private` у класу:

- **Простота компілятора й аналізатора.** Видимість визначається за ім'ям, без аналізу
  контексту. `_x` будь-де означає «приватне ім'я цієї бібліотеки».
- **Класи-друзі безкоштовно.** Кілька класів в одному файлі бачать приватні члени один одного
  (як `package-private` у Java). Якщо класам потрібна спільна кухня — поклади їх в один файл.
- **Динамічна диспетчеризація.** Приватне ім'я з іншої бібліотеки — це інше ім'я:
  `_cents` в `a.dart` і `_cents` у `b.dart` ніколи не конфліктують, навіть під час наслідування.

> 🔁 **У PHP:** `private` закриває поле навіть від іншого екземпляра нащадка, а файл нічого не
> важить. У Dart навпаки: файл — межа видимості, а `protected` немає взагалі (є анотація
> `@protected` з `package:meta`, яку перевіряє лише аналізатор).

## Імпорт: форми й правила

```dart
import 'dart:math' as math;          // SDK library, with a prefix
import 'package:http/http.dart';     // a file in lib/ of the http package
import 'src/money.dart';             // a relative path inside this package
import 'shop.dart' show Money;       // only these names
import 'shop.dart' hide withTax;     // everything except these
```

- **`dart:`** — бібліотеки SDK (`dart:core` імпортується завжди неявно).
- **`package:name/path.dart`** — файл `lib/path.dart` пакета `name`. Власний пакет теж доступний так.
- **Відносний шлях** — усередині свого пакета.
- **`as prefix`** — усі імена через префікс: `math.max(1, 2)`. Потрібен у разі конфлікту імен і для
  бібліотек із загальними іменами (`import 'package:path/path.dart' as p;` — традиція).
- **`show`/`hide`** — обмежити набір імен.

У разі конфлікту імен помилка з'являється не на імпорті, а під час використання:

```dart
import 'src/tax.dart';
import 'other.dart';

void main() {
  print(format);
}
```

```
conflict.dart:5:9: Error: 'format' is imported from both 'other.dart' and 'src/tax.dart'.
```

Лікується `hide format` в одному з імпортів або префіксом.

> ⚠️ **Нюанс.** Не змішуй `package:` і відносні імпорти того самого файлу з `lib/`.
> Для Dart це можуть виявитися дві різні бібліотеки (різні URI) з двома різними класами
> `Money`, і `Money` з однієї не буде `Money` з іншої. Правило: усередині `lib/` — відносні
> шляхи або `package:` послідовно (лінти `prefer_relative_imports` або
> `always_use_package_imports`); з `test/` і `bin/` у `lib/` — лише `package:`.

## Export і структура пакета

Угода пакетів Dart:

```
my_shop/
  lib/
    my_shop.dart        // public API: exports only
    src/                // implementation, "private" by convention
      money.dart
      tax.dart
  test/
  bin/                  // executables (optional)
  pubspec.yaml
  analysis_options.yaml
```

Усе в `lib/` доступне іншим пакетам через `package:my_shop/...`, зокрема й `lib/src/`. Але
`src/` за угодою — внутрішня реалізація: імпортувати звідти з чужого пакета технічно можна,
аналізатор попередить (`implementation_imports`), а автор пакета має право зламати це
в будь-якій мінорній версії.

Публічний API збирають через `export`:

```dart
export 'src/money.dart' show Money;
export 'src/tax.dart' hide format;
```

```dart
import 'dart:math' as math;

import 'shop.dart';

void main() {
  final price = Money(1999);
  print(withTax(price));
  print(math.max(1, 2));
}
```

```
23.98
2
```

`debugFormat` з `money.dart` не експортовано (`show Money`), і через `shop.dart` його не
видно:

```
hidden.dart:4:9: Error: Method not found: 'debugFormat'.
```

Так бібліотека може тримати службові функції публічними всередині пакета (для тестів і сусідніх
файлів), але не показувати їх користувачам.

> 🔁 **У TS:** `export { Money } from './src/money'` і `export * from './src/tax'` — той самий прийом
> «barrel file». Різниця: у Dart без `export` усе публічне у файлі й так видно тому, хто імпортує, а
> `export` потрібен лише для того, щоб **переекспортувати** з іншого файлу.

## part і part of — і чому їх уникати

```dart
part 'cart_item.dart';

class Cart {
  final _items = <_Item>[];

  void add(String name, int cents) => _items.add(_Item(name, cents));

  int get total => _items.fold(0, (sum, item) => sum + item._cents);
}
```

```dart
part of 'cart.dart';

class _Item {
  _Item(this.name, this._cents);
  final String name;
  final int _cents;
}
```

`part` робить кілька файлів **однією бібліотекою**: спільна приватність, спільні імпорти (лише
в головному файлі). Виглядає зручно, але:

- файл-частину не можна прочитати окремо: його імпорти — в іншому файлі;
- приватність розмивається: усе `_` видно в усіх частинах, межа «бібліотека = файл» зникає;
- інструменти (рефакторинг, переміщення файлів) працюють із частинами гірше.

Сьогодні `part` виправданий майже лише для **згенерованого коду**: `freezed`,
`json_serializable`, `riverpod_generator` пишуть `*.g.dart`/`*.freezed.dart`, яким потрібен доступ до
приватних членів твого файлу. Для власного коду замість `part` — окремі бібліотеки й `export`.

## deferred — ліниве завантаження

```dart
import 'src/tax.dart' deferred as tax;
import 'src/money.dart';

Future<void> main() async {
  try {
    print(tax.withTax(Money(100)));
  } catch (e) {
    print('before loadLibrary: ${e.runtimeType}: $e');
  }
  await tax.loadLibrary();
  print('after loadLibrary: ${tax.withTax(Money(100))}');
}
```

```
before loadLibrary: _DeferredNotLoadedError: Deferred library tax was not loaded.
after loadLibrary: 1.20
```

`deferred as` обов'язково з префіксом; до `loadLibrary()` користуватися бібліотекою не можна. Сенс —
у вебі (dart2js, dart2wasm) і у Flutter web: бібліотека виноситься в окремий JS/wasm-чанк і
вантажиться на вимогу, як `import()` у Vite. У Flutter для Android є deferred components.
На VM і в нативних збірках виграшу майже немає.

## pubspec.yaml

```yaml
name: my_shop
description: A shop library.
version: 1.4.0
publish_to: none            # an application or internal package: never published

environment:
  sdk: ^3.14.0              # the Dart versions this package works with

dependencies:               # needed by lib/ and bin/ at run time
  http: ^1.2.0
  collection: ">=1.18.0 <2.0.0"
  shop_core:
    path: ../shop_core      # a local package
  some_fork:
    git:
      url: https://github.com/someone/some_fork.git
      ref: v2.1.0

dev_dependencies:           # needed only to develop: tests, lints, code generation
  test: ^1.26.0
  lints: ^6.0.0
```

### Обмеження версій

Пакети Dart дотримуються semver: `MAJOR.MINOR.PATCH`, зміна, що ламає сумісність, — нова major.

| Запис | Означає |
|--------|--------|
| `^1.2.3` | `>=1.2.3 <2.0.0` |
| `^0.4.1` | `>=0.4.1 <0.5.0` — до 1.0 несумісною вважається minor |
| `^0.0.3` | `>=0.0.3 <0.1.0` |
| `>=1.0.0 <3.0.0` | діапазон явно (лапки в YAML обов'язкові) |
| `1.2.3` | рівно ця версія — майже ніколи не потрібна |
| `any` | будь-яка — лише для локальних/workspace-пакетів |

`^` — за замовчуванням: «сумісні з цією». Зважай на правило до 1.0: у `0.x` кожна minor може
зламати API, тому `^0.4.1` не пропустить `0.5.0`.

> 🔁 **У Composer/npm:** той самий запис `^1.2.3` і той самий сенс. Головна відмінність: у npm дві
> залежності можуть мати **різні** версії одного пакета (вкладені `node_modules`). У Dart, як у
> Composer, одна версія на весь застосунок: якщо `a` вимагає `x ^1.0`, а `b` — `x ^2.0`, `dart pub
> get` відмовиться розв'язувати залежності. Тому бібліотеки вказують широкі діапазони.

### Lock-файл і команди

- `dart pub get` — обрати версії, що задовольняють обмеження, і записати їх у `pubspec.lock`;
  якщо lock уже є — взяти версії звідти.
- `dart pub upgrade` — обрати нові версії в межах обмежень і оновити lock;
  `--major-versions` — підняти й самі обмеження.
- `dart pub outdated` — що можна оновити.
- `dart pub add http` / `dart pub add --dev test` — додати залежність із відповідним `^`.

`pubspec.lock` **застосунку** комітять: усі розробники й CI збирають ті самі версії. Lock
**бібліотеки** на її користувачів не впливає: коли пакет використовується як залежність, його
lock-файл ігнорується, вирішує lock застосунку.

`dev_dependencies` потрібні лише цьому пакету під час розробки. Якщо твій пакет стане чиєюсь
залежністю, його `dev_dependencies` не встановляться. Тому код у `lib/` не може імпортувати
`dev_dependencies` (аналізатор: `depend_on_referenced_packages`), а тести — можуть.

### Pub workspaces

Монорепозиторій із кількох пакетів (застосунок, спільне ядро, плагін) з Dart 3.6 збирається у
**workspace**: одне розв'язання залежностей, один `pubspec.lock` і одна `.dart_tool` на корінь.
До 3.6 для цього брали `melos` і `dependency_overrides` — старі інструкції цього не знають.

Кореневий `pubspec.yaml`:

```yaml
name: shop_workspace
publish_to: none
environment:
  sdk: ^3.14.0
workspace:
  - packages/core
  - packages/app
```

Пакет-учасник (`packages/app/pubspec.yaml`):

```yaml
name: app
publish_to: none
environment:
  sdk: ^3.14.0
resolution: workspace
dependencies:
  core: any
```

Після `dart pub get` у корені `core: any` розв'язується в пакет `packages/core`, а lock-файл
з'являється лише в корені. Переваги: одна версія кожної зовнішньої залежності на весь репозиторій,
аналізатор в IDE одразу розуміє зв'язки пакетів, зміна в `core` видна в `app` без публікації.

## Аналізатор і лінти

`analysis_options.yaml` у корені пакета:

```yaml
include: package:lints/recommended.yaml   # or package:flutter_lints/flutter.yaml

analyzer:
  language:
    strict-casts: true        # no implicit casts from dynamic
    strict-inference: true    # no silently inferred dynamic
    strict-raw-types: true    # no List without a type argument
  errors:
    todo: ignore

linter:
  rules:
    - prefer_final_locals
    - unawaited_futures
```

- **Лінт** — правило стилю або підозрілого коду (`prefer_final_locals`,
  `unawaited_futures`). Вмикаються наборами (`package:lints/core.yaml`, `recommended.yaml`,
  `flutter_lints`) і поодинці.
- **Строгі режими** аналізатора закривають діри, які залишає `dynamic`. Найцінніший —
  `strict-casts`: без нього `final Map<String, Object?> data = jsonDecode(s);` компілюється й
  може впасти в рантаймі, з ним — помилка аналізу.

З цими налаштуваннями:

```dart
import 'dart:convert';

void main() {
  final Map<String, Object?> data = jsonDecode('{"n": 1}');
  var list = [];
  List raw = [1];
  print('$data $list $raw');
}
```

```
  error - a.dart:4:37 - A value of type 'dynamic' can't be assigned to a variable of type 'Map<String, Object?>'. Try changing the type of the variable, or casting the right-hand type to 'Map<String, Object?>'. - invalid_assignment
warning - a.dart:5:14 - The type argument(s) of 'List' can't be inferred. Use explicit type argument(s) for 'List'. - inference_failure_on_collection_literal
warning - a.dart:6:3 - The generic type 'List<dynamic>' should have explicit type arguments but doesn't. Use explicit type arguments for 'List<dynamic>'. - strict_raw_type
   info - a.dart:5:3 - Local variables should be final. Try making the variable final. - prefer_final_locals
   info - a.dart:6:3 - Local variables should be final. Try making the variable final. - prefer_final_locals
```

Точково заглушити: `// ignore: rule_name` над рядком, `// ignore_for_file: rule_name` на файл.
Кожне `ignore` варто супроводжувати причиною.

> 🔁 **У PHP/TS:** це PHPStan/Psalm із рівнями строгості та ESLint із конфігами `extends`, лише
> вбудовано в SDK: `dart analyze` і IDE використовують той самий аналізатор і ті самі правила.

## package:test

Тести лежать у `test/`, імена файлів закінчуються на `_test.dart`, запуск — `dart test` (усі),
`dart test test/money_test.dart` (файл), `--name "regexp"` (за іменем), `-r expanded` (докладний
вивід).

```dart
import 'package:test/test.dart';

void main() {
  group('Money', () {
    test('adds cents', () {
      expect((Money(150) + Money(275)).cents, 425);
    });
  });
}
```

`expect(actual, matcher)`: другий аргумент — матчер або значення (значення обгортається в
`equals`).

### Життєвий цикл: setUp, tearDown, addTearDown

```dart
import 'package:test/test.dart';

final log = <String>[];

void main() {
  setUpAll(() => log.add('setUpAll outer'));
  tearDownAll(() => log.add('tearDownAll outer'));
  setUp(() => log.add('setUp outer'));
  tearDown(() => log.add('tearDown outer'));

  group('g', () {
    setUp(() => log.add('setUp g'));
    tearDown(() => log.add('tearDown g'));

    test('first', () {
      addTearDown(() => log.add('addTearDown 1'));
      addTearDown(() => log.add('addTearDown 2'));
      log.add('test first');
    });

    test('second', () => log.add('test second'));
  });

  test('outer', () => log.add('test outer'));

  test('print log', () {
    for (final l in log) {
      print(l);
    }
  });
}
```

```
setUpAll outer
setUp outer
setUp g
test first
addTearDown 2
addTearDown 1
tearDown g
tearDown outer
setUp outer
setUp g
test second
tearDown g
tearDown outer
setUp outer
test outer
tearDown outer
setUp outer
```

Правила:

- `setUp` виконуються **ззовні всередину** (зовнішня група, потім внутрішня), `tearDown` —
  **зсередини назовні**;
- `setUpAll`/`tearDownAll` — один раз на групу;
- `addTearDown` реєструє прибирання просто в тесті або в `setUp`; такі колбеки виконуються у
  зворотному порядку реєстрації (LIFO) і раніше за `tearDown` груп;
- кожен тест отримує свій свіжий `setUp`: стан між тестами не має протікати. Тому
  об'єкти створюють у `setUp` (або в самому тесті), а не в тілі `group` — тіло групи виконується
  один раз під час **оголошення** тестів, а не перед кожним.

`addTearDown` зручний тим, що прибирання стоїть поруч зі створенням ресурсу:

```dart
test('reads the config', () async {
  final dir = await Directory.systemTemp.createTemp();
  addTearDown(() => dir.delete(recursive: true));
  // ...
});
```

### Матчери

```dart
import 'dart:async';
import 'package:test/test.dart';

void main() {
  test('matchers', () async {
    expect(0.1 + 0.2, closeTo(0.3, 1e-9));
    expect([3, 1, 2], unorderedEquals([1, 2, 3]));
    expect({'a': 1, 'b': 2}, containsPair('a', 1));
    expect('flutter', allOf(startsWith('flu'), endsWith('ter'), hasLength(7)));
    expect(() => throw StateError('closed'), throwsA(isA<StateError>().having((e) => e.message, 'message', contains('closed'))));
    expect(Future.value(42), completion(equals(42)));
    await expectLater(Future<int>.error(ArgumentError('x')), throwsArgumentError);
    await expectLater(Stream.fromIterable([1, 2, 3]), emitsInOrder([1, 2, 3, emitsDone]));
    await expectLater(Stream.fromIterable([1, 2, 3]), emitsThrough(3));
    final c = StreamController<int>();
    c..add(1)..addError(StateError('boom'));
    await expectLater(c.stream, emitsInOrder([1, emitsError(isStateError)]));
    await c.close();
  });
}
```

| Група | Матчери |
|--------|---------|
| рівність | `equals`, `same` (identical), `isNull`, `isTrue`, `closeTo` |
| колекції | `contains`, `containsAll`, `unorderedEquals`, `orderedEquals`, `everyElement`, `hasLength`, `isEmpty`, `containsPair` |
| рядки | `startsWith`, `endsWith`, `contains`, `matches` (RegExp), `equalsIgnoringWhitespace` |
| типи | `isA<T>()`, `.having(feature, 'name', matcher)` для перевірки полів |
| комбінації | `allOf`, `anyOf`, `isNot`, `predicate` |
| винятки | `throwsA(matcher)`, `throwsStateError`, `throwsArgumentError`, `throwsFormatException` |
| async | `completion(m)`, `throwsA` на `Future`, `emits`, `emitsInOrder`, `emitsThrough`, `emitsError`, `emitsDone`, `neverEmits` |

Головна цінність матчерів — **повідомлення про провал**:

```
  Expected: [1, 2, 4]
    Actual: [1, 2, 3]
     Which: at location [2] is <3> instead of <4>
```

```
  Expected: <Instance of 'User'> with `age`: a value greater than or equal to <18>
    Actual: <Instance of 'User'>
     Which: has `age` with value <17> which is not a value greater than or equal to <18>
```

```
  Expected: 'hello wordl'
    Actual: 'hello world'
     Which: is different.
            Expected: hello wordl
              Actual: hello world
                               ^
             Differ at offset 9
```

Порівняй з `expect(user.age >= 18, isTrue)` — провал скаже лише `Expected: true Actual: <false>`.
Обирай матчер, який пояснить провал без налагоджувача. Параметр `reason:` у `expect` додає
пояснення.

### Винятки

```dart
expect(() => int.parse('x'), throwsFormatException);   // a closure, not a call
expect(int.parse('x'), throwsFormatException);         // wrong: throws before expect runs
```

`throwsA` чекає на **функцію** (або `Future`): `expect` викликає її сам і перехоплює виняток. Якщо
передати результат виклику, виняток вилетить раніше, ніж `expect` почне роботу, і тест упаде з
цим винятком, а не зі зрозумілим повідомленням. Якщо ж функція нічого не кинула:

```
  Expected: throws <Instance of 'FormatException'>
    Actual: <Closure: () => int>
     Which: returned <42>
```

### Асинхронні тести

Тіло тесту може бути `async`: тест завершиться, коли завершиться `Future`.

- `await` усе, що тест запускає: тест, який повернувся раніше, ніж асинхронна робота
  закінчилася, може пройти, нічого не перевіривши, або впасти в чужому тесті.
- `expect(future, completion(...))` і `expect(future, throwsA(...))` працюють без `await`, але
  `expectLater` повертає `Future` — на нього треба чекати, щоб наступні рядки йшли після перевірки.
  (`package:test` стежить за незавершеними асинхронними матчерами й не дасть тесту закінчитися
  раніше за них, але порядок рядків у тесті без `await` уже не той, який ти читаєш.)
- Тест за замовчуванням падає через 30 секунд; `timeout: Timeout(...)` змінює межу:

```
  TimeoutException after 0:00:00.200000: Test timed out after 0.2 seconds.
```

- **Ніколи не чекай на реальний час**, якщо можна не чекати. `await Future.delayed(Duration(seconds:
  1))` у тесті — повільно й нестабільно на завантаженому CI. Час підставляють через абстракцію
  (`Clock`), а роботу, що завершується «колись», — через `Completer`, який тест завершує
  сам (див. тести вправи 3 уроку 17).

### Фейки замість моків

Mock — об'єкт, який записує виклики й перевіряє «чи викликали `save` з такими аргументами»
(`mockito`, `mocktail`). Fake — **проста робоча реалізація** інтерфейсу для тестів: сховище в
пам'яті, годинник, який рухає тест.

```dart
abstract interface class UserRepository {
  Future<User?> find(int id);
  Future<void> save(User user);
}

class InMemoryUserRepository implements UserRepository {
  final users = <int, User>{};

  @override
  Future<User?> find(int id) async => users[id];

  @override
  Future<void> save(User user) async => users[user.id] = user;
}
```

Чому фейки кращі за замовчуванням:

- тест перевіряє **результат** («після реєстрації користувача можна знайти»), а не
  **реалізацію** («`save` викликали рівно один раз»). Рефакторинг, який не змінює поведінки, не
  ламає тести;
- фейк пишеться один раз і використовується в усіх тестах; моки налаштовують у кожному тесті наново;
- у Dart немає рефлексії в AOT, тому `mockito` генерує код через `build_runner`; фейк — просто
  клас.

Моки доречні, коли важливий сам факт взаємодії, яку інакше не видно: «надіслали
рівно один лист», «не ходили в мережу, коли дані були в кеші». Але й тоді часто вистачає фейка з
лічильником викликів.

Умова для фейків — **залежності приходять ззовні**: через конструктор, а не створюються всередині
(`DateTime.now()`, `http.get` просто в методі). Це і є проєктування з думкою про тестування:
`Clock` замість `DateTime.now()`, інтерфейс репозиторію замість `Database.instance`. Вправа 3.

> 🔁 **У PHPUnit/Jest:** `createMock()` і `jest.fn()` — моки; «in-memory репозиторій» у тестах
> Laravel/Symfony — фейк. Laravel сам дає фейки: `Mail::fake()`, `Queue::fake()`.

### Інше корисне

- `skip: 'reason'` у `test`/`group` — тимчасово вимкнути з поясненням.
- `tags: ['slow']` і `dart test -x slow` — виключити повільні.
- `@TestOn('vm')` на початку файлу — тест лише для платформи.
- `printOnFailure('...')` — надрукувати, лише якщо тест упав.
- `dart test --coverage=coverage` — зібрати покриття.

## Як це влаштовано всередині

- **Бібліотека** ідентифікується URI (`package:my_shop/src/money.dart`, `file:///...`). Два різні
  URI — дві різні бібліотеки, навіть якщо це один файл на диску. Звідси проблема змішаних
  `package:` і відносних імпортів.
- **Приватне ім'я** — це ім'я плюс бібліотека: компілятор «перейменовує» `_cents` на
  `_cents@<library-id>`. Тому в повідомленнях VM трапляються імена на кшталт
  `_ReceivePortImpl@1026248` (урок 19).
- **Імпорт не виконує код.** На відміну від PHP `require` і модулів JS із побічними ефектами,
  імпорт у Dart лише робить імена видимими. Глобальні змінні ініціалізуються ліниво, під час
  першого звернення. Тому порядок імпортів нічого не змінює.
- **`package:`** розв'язується через `.dart_tool/package_config.json`, який пише `pub get`: там
  для кожного пакета вказано шлях до його каталогу (у кеші `~/.pub-cache` або локальний).
- **Tree shaking.** AOT-компілятор і dart2js викидають усе, що недосяжне з `main`.
  Імпортувати велику бібліотеку заради однієї функції для розміру збірки не страшно.
- **`dart test`** запускає кожен тестовий файл у власному isolate (або процесі браузера),
  тому глобальний стан одного файлу не видно іншому, а файли можуть іти паралельно.
  Тести всередині файлу за замовчуванням ідуть послідовно, у порядку оголошення. Кожен тест
  виконується у своїй `Zone`: uncaught-помилка всередині тесту валить цей тест, а не весь прогін.

## Типові помилки

**1. Імпорт з `lib/src` чужого пакета.** Працює, доки автор не перейменував файл у патч-версії.
Аналізатор попереджає (`implementation_imports`). Використовуй публічний файл пакета.

**2. Змішані `package:` і відносні імпорти одного файлу** — два «однакові» класи. Тест
імпортує `package:dart_course/money.dart` і `../lib/money.dart`:

```
Error: A value of type 'Money/*1*/' can't be assigned to a variable of type 'Money/*2*/'.
 - 'Money/*1*/' is from 'package:dart_course/money.dart' ('lib/money.dart').
 - 'Money/*2*/' is from 'lib/money.dart'.
```

Лінт `avoid_relative_lib_imports` (у `recommended`) попереджає про імпорт `../lib/...`.

**3. `part` для власного коду.** Розмиває приватність і робить файли нечитабельними поодинці.

**4. Пакет із `dev_dependencies` у `lib/`.** Застосунок збереться в тебе, але зламається в того, хто
використовує пакет. `depend_on_referenced_packages` про це скаже.

**5. Вузькі обмеження в бібліотеці** (`http: 1.2.0`). Користувачі бібліотеки не зможуть
поєднати її з іншими залежностями. У бібліотеках — `^` або широкий діапазон.

**6. Стан у тілі `group`.**

```dart
group('cart', () {
  final cart = Cart(); // created once for all tests below
  test('a', () => cart.add('tea', 1));
  test('b', () => expect(cart.total, 0)); // fails: test a already added
});
```

Створюй у `setUp` (`late Cart cart; setUp(() => cart = Cart());`).

**7. `expect(f(), throwsA(...))` замість `expect(() => f(), ...)`.** Виняток летить до `expect`.

**8. Очікування реального часу в тестах.** Повільно й нестабільно; підставляй годинник і
`Completer`.

## Контрольні запитання

1. Чому в Dart приватність задається на рівні бібліотеки, а не класу? Що це дає двом
   класам в одному файлі?
2. У якому разі той самий файл `lib/money.dart` може дати два різні класи `Money` в одній
   програмі?
3. Чим `export` у Dart відрізняється від `export` у TS? Навіщо пакету файл `lib/my_shop.dart`, якщо
   усе публічне й так видно?
4. Чому `part` сьогодні використовують майже лише генератори коду?
5. Які версії допускають `^2.3.0`, `^0.3.0`, `^0.0.5`? Чому правило для `0.x` інше?
6. У застосунку `a` вимагає `x ^1.0.0`, `b` вимагає `x ^2.0.0`. Що зробить `dart pub get` і чим
   це відрізняється від npm?
7. Чи треба комітити `pubspec.lock` застосунку? А бібліотеки? Чому?
8. Чим `dev_dependencies` відрізняються від `dependencies`? Чому `lib/` не може імпортувати
   `package:test`?
9. Що дає pub workspace порівняно з кількома незалежними пакетами з `path:`-залежностями?
10. Яку помилку ловить `strict-casts`, яку без нього ловить лише рантайм?
11. У якому порядку виконаються `setUp` зовнішньої групи, `setUp` внутрішньої, тест, `addTearDown`,
    `tearDown` внутрішньої та зовнішньої груп?
12. Знайди помилку:
    ```dart
    test('rejects a negative amount', () {
      expect(Money.parse('-5'), throwsArgumentError);
    });
    ```
13. Чим фейк відрізняється від мока? Чому фейк — вибір за замовчуванням? Коли без мока не обійтися?
14. Клас викликає `DateTime.now()` усередині методу. Чому його важко тестувати і як це
    виправити?

## Вправи

Файли: `exercises/lib/lesson_20/`. Запуск усіх: `dart test test/lesson_20_test.dart`.

### Вправа 1 ★ Передбач життєвий цикл тесту

`predict_lifecycle.dart`, функція `predictLifecycle()`. У тестовому файлі, у групі
`exercise 1`, є підгрупа `scenario` із `setUpAll`, `setUp`, `tearDown`, `tearDownAll`,
вкладеною групою та `addTearDown`; кожен колбек пише мітку в журнал. Останній тест порівнює
журнал із твоїм передбаченням. Відкрий `test/lesson_20_test.dart`, прочитай сценарій і поверни мітки в
очікуваному порядку.

```
dart test test/lesson_20_test.dart --name "exercise 1"
```

Підказка: розділ «Життєвий цикл». Не забудь про `tearDownAll` — він виконається до останнього тесту.

### Вправа 2 ★★ Обмеження версій

`version_constraint.dart`. Клас `Version` (`major.minor.patch`, без pre-release) уже написано.
Напиши `VersionConstraint.parse` і `allows` для записів із `pubspec.yaml`: `any`, точна версія
`1.2.3`, `^1.2.3`, порівняння `>=`, `>`, `<=`, `<` та їхні поєднання через пробіл (`>=1.0.0 <2.0.0` —
обидві частини мають виконуватися). Неправильний запис — `FormatException`.

```
dart test test/lesson_20_test.dart --name "exercise 2"
```

Підказка: таблиця «Обмеження версій», особливо рядки з `0.x`. Зведи все до пари меж «нижня
(включно чи ні) — верхня (включно чи ні)».

### Вправа 3 ★★★ Спроєктуй тестований RateLimiter

`rate_limiter.dart`, клас `RateLimiter`: не більше ніж `maxEvents` подій у будь-якому ковзному вікні
`window`. `tryAcquire()` повертає `true` і враховує подію або `false`, якщо ліміт вичерпано;
`retryAfter` — скільки чекати до наступної дозволеної події. Час береться з інтерфейсу
`Clock`, який приходить у конструктор (за замовчуванням — `SystemClock`). Тести використовують фейковий
годинник і не чекають на реальний час. Подробиці — у doc-коментарі.

```
dart test test/lesson_20_test.dart --name "exercise 3"
```

Підказка: розділ «Фейки замість моків». Зберігай моменти дозволених подій (`Queue` з
`dart:collection`) і викидай ті, що вийшли за межі вікна. Вікно ковзне, а не «по хвилинах».

## Далі

- [Libraries & imports](https://dart.dev/language/libraries)
- [Package dependencies](https://dart.dev/tools/pub/dependencies) і
  [pub workspaces](https://dart.dev/tools/pub/workspaces)
- [Customizing static analysis](https://dart.dev/tools/analysis)
- [Testing in Dart](https://dart.dev/tools/testing)

Перед наступним уроком переконайся, що:

- [ ] розумієш, чому `_` — межа бібліотеки, а не класу;
- [ ] умієш зібрати публічний API пакета через `export ... show`;
- [ ] правильно читаєш `^0.4.1`;
- [ ] пишеш тести зі зрозумілими повідомленнями про провал і без реальних очікувань;
- [ ] проєктуєш класи так, щоб залежності (час, сховище, мережа) приходили ззовні.
