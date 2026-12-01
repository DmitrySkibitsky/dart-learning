# 01. Інструменти і як запускається програма на Dart

> **Після уроку ти зможеш:** створити, запустити, протестувати й зібрати Dart-проєкт однією
> командою `dart`; пояснити, що лежить у `pubspec.yaml`, `pubspec.lock` і `.dart_tool/`;
> написати `main`, який читає аргументи й повертає код виходу; пояснити різницю між JIT і
> AOT і чому hot reload у Flutter працює лише в debug; налаштувати аналізатор і розуміти,
> коли `assert` узагалі виконується.
> **Треба знати:** нічого, крім уміння працювати в терміналі.

## Навіщо це

У PHP ти пишеш `php script.php`, залежності ставить `composer`, тести ганяє `phpunit`, стиль
виправляє `php-cs-fixer`, а статичний аналіз — `phpstan`. У JS/TS те саме розкидано по `node`,
`npm`, `tsc`, `eslint`, `prettier`, `vitest`, `vite`. Кожен інструмент зі своїм конфігом.

У Dart майже все це — одна програма `dart` з підкомандами. Вона ж компілятор, менеджер пакетів,
аналізатор, форматер і тест-ранер. Це не косметика: усі інструменти мають один і той самий
фронтенд компілятора, тому аналізатор у редакторі, компілятор і тести бачать код однаково.
Помилка, яку підсвітив редактор, — це та сама помилка, на якій упаде збирання.

Друга причина розібратися: у Dart та сама програма може працювати трьома різними способами
(JIT у віртуальній машині, AOT-бінарник, JavaScript/WebAssembly у браузері). Від способу залежить
швидкість старту, чи працює hot reload, чи виконуються `assert`, і навіть скільки бітів в `int`.
Якщо цього не знати, частина поведінки програми здається магією.

## Команда `dart` і її підкоманди

```text
dart create -t console greeter   # новий проєкт за шаблоном
dart pub get                     # завантажити залежності з pubspec.yaml
dart pub add path                # додати залежність (і одразу pub get)
dart pub add --dev test          # залежність лише для розробки
dart pub upgrade                 # оновити в межах обмежень pubspec.yaml
dart pub outdated                # що можна оновити
dart run                         # запустити bin/<ім'я пакета>.dart
dart run bin/tool.dart a b       # запустити конкретний файл з аргументами
dart test                        # усі тести з test/
dart test test/x_test.dart       # один файл
dart test --name "exercise 2"    # лише тести, в імені яких є рядок
dart analyze                     # статичний аналіз
dart format .                    # відформатувати все
dart fix --apply                 # застосувати автоматичні виправлення аналізатора
dart compile exe bin/app.dart    # нативний бінарник (AOT)
dart compile js bin/app.dart     # JavaScript
```

Підкоманди `dart compile` у Dart 3.14 (вивід `dart compile --help`):

```text
Available subcommands:
  js             Compile Dart to JavaScript.
  jit-snapshot   Compile Dart to a JIT snapshot.
  kernel         Compile Dart to a kernel snapshot.
  exe            Compile Dart to a self-contained executable.
  aot-snapshot   Compile Dart to an AOT snapshot.
  wasm           Compile Dart to a WebAssembly/WasmGC module.
```

> 🔁 **У JS/PHP/Vue:** `dart pub` — це `npm`/`composer`; `dart run` — `node`/`php`;
> `dart analyze` — `tsc --noEmit` плюс `eslint`/`phpstan`; `dart format` — `prettier`;
> `dart test` — `vitest`/`phpunit`. Різниця в тому, що все це постачається разом із SDK і
> не налаштовується окремо.

## Структура проєкту

`dart create -t console greeter` створює:

```text
greeter/
├── analysis_options.yaml   # налаштування аналізатора й форматера
├── bin/greeter.dart        # точка входу: тут main
├── lib/greeter.dart        # код пакета, який можна імпортувати
├── test/greeter_test.dart  # тести
├── pubspec.yaml            # опис пакета й залежностей
├── pubspec.lock            # точні версії, які обрав pub
├── CHANGELOG.md, README.md, .gitignore
└── .dart_tool/             # службова тека, у git не кладуть
```

`pubspec.yaml` із шаблону:

```yaml
name: greeter
description: A sample command-line application.
version: 1.0.0

environment:
  sdk: ^3.14.0

dependencies:
  path: ^1.9.0

dev_dependencies:
  lints: ^6.0.0
  test: ^1.25.6
```

- `name` — ім'я пакета. Саме воно стоїть в `import 'package:greeter/...'`.
- `environment.sdk` — які версії Dart підтримує пакет. Нижня межа заодно задає
  **мовну версію** пакета: можливості мови, що з'явилися пізніше за 3.14, у цьому пакеті
  будуть недоступні, навіть якщо SDK новіший. Так старий код не ламається від нових правил.
- `^1.9.0` — «сумісні версії»: `>=1.9.0 <2.0.0`. Як `^` у npm і composer.
- `dev_dependencies` потрібні лише під час розробки (тести, лінти) і не потрапляють до тих, хто
  залежить від твого пакета.

`pubspec.lock` фіксує точні обрані версії. Для застосунку його комітять (як
`package-lock.json` і `composer.lock`), для бібліотеки зазвичай ні.

`.dart_tool/package_config.json` — результат `dart pub get`: таблиця «ім'я пакета → тека на
диску». Ось запис самого пакета:

```json
{
  "name": "greeter",
  "rootUri": "../",
  "packageUri": "lib/",
  "languageVersion": "3.14"
}
```

Залежності лежать не в проєкті, а в спільному кеші `~/.pub-cache` (у кожного запису `rootUri`
вказує туди). Аналога `node_modules` усередині проєкту немає: версія пакета завантажується один раз на
машину.

> ⚠️ **Нюанс.** `package:greeter/x.dart` завжди означає `lib/x.dart` цього пакета. З `bin/` і
> `test/` код із `lib/` імпортують лише через `package:`, не через `../lib/`. Відносний
> імпорт у `lib` аналізатор позначає:
> `Can't use a relative path to import a library in 'lib'. ... - avoid_relative_lib_imports`.
> Причина: той самий файл, імпортований за двома різними URI, Dart може вважати двома
> різними бібліотеками — з двома копіями глобальних змінних і несумісними типами.

## Бібліотеки й пакети: коротко

Два слова, які в Dart означають різне:

- **Бібліотека** (library) — один `.dart` файл (плюс його `part`-файли, якщо є). Це одиниця
  видимості: ім'я, що починається з `_`, видно лише всередині своєї бібліотеки.
- **Пакет** (package) — тека з `pubspec.yaml`: набір бібліотек, який можна опублікувати і
  від якого можна залежати.

```dart
// lib/messy.dart
int _counter = 0;
int next() => ++_counter;
```

```dart
// bin/private.dart
import 'package:greeter/messy.dart';

void main() {
  print(next());
  print(_counter); // помилка компіляції
}
```

```text
error - private.dart:5:9 - Undefined name '_counter'. ... - undefined_identifier
```

Ключових слів `public`/`private` немає взагалі. Приватність — за файлом, а не за класом: два класи
в одному файлі бачать приватні поля один одного. У PHP `private` стосується класу, у TS — теж
класу (і лише на етапі перевірки типів). Докладно про імпорти, `show`/`hide`, `part` і
структуру пакета — в уроці 20.

## Як стартує програма: `main`

Програма на Dart починається з функції верхнього рівня `main` у тій бібліотеці, яку
запустили. Не з першого рядка файлу, як у PHP і JS: код на верхньому рівні файлу може лише
оголошувати (функції, класи, змінні), але не виконувати дії.

```dart
void main(List<String> args) {
  print('args: $args');
  print('count: ${args.length}');
}
```

```text
$ dart run hello.dart one 'two three'
args: [one, two three]
count: 2
```

`args` — лише аргументи програми. Ні `dart`, ні `run`, ні шлях до файлу до списку не потрапляють
(на відміну від `$argv` у PHP і `process.argv` у Node, де першим іде шлях до скрипта). Лапки
прибирає shell, до програми доходить `two three` одним рядком.

Допустимі форми `main`:

```dart
void main() {}
void main(List<String> args) {}
Future<void> main() async {}               // можна чекати на асинхронну роботу
Future<void> main(List<String> args) async {}
```

```dart
Future<void> main() async {
  print('start');
  await Future.delayed(const Duration(milliseconds: 10));
  print('done');
}
```

```text
start
done
```

Якщо `main` немає:

```text
$ dart run nomain.dart
Invoked Dart programs must have a 'main' function defined:
https://dart.dev/to/main-function
```

### Код виходу

Значення, яке повертає `main`, **ігнорується**. Цей файл завершиться з кодом 0:

```dart
int main() => 3;
```

```text
$ dart run mainint.dart; echo $?
0
```

Код виходу задають через `dart:io`: змінна `exitCode` або функція `exit()`.

```dart
import 'dart:io';

void main(List<String> args) {
  if (args.isEmpty) {
    stderr.writeln('usage: exitcode <name>');
    exitCode = 64;
    return;
  }
  print('hello, ${args.first}');
}
```

```text
$ dart run exitcode.dart; echo "code $?"
usage: exitcode <name>
code 64
$ dart run exitcode.dart Ann
hello, Ann
```

Різниця між ними принципова:

- `exitCode = n` лише запам'ятовує код. Програма завершиться, коли закінчиться вся робота:
  відкладені `Future`, таймери, відкриті потоки.
- `exit(n)` зупиняє процес **негайно**. Відкладена робота не виконається:

```dart
import 'dart:io';

void main() {
  Future(() => print('pending future'));
  exit(1);
}
```

```text
$ dart run exit.dart; echo "code $?"
code 1
```

`pending future` не надруковано: процес помер раніше, ніж до нього дійшла черга (як це влаштовано,
розберемо в уроці 16 про event loop). Тому у звичайному коді віддавай перевагу `exitCode`, а `exit()`
залиш для випадку «усе зламалося, далі не продовжуємо».

> 🔁 **У JS/PHP/Vue:** `exitCode` — це `process.exitCode` у Node, `exit()` — `process.exit()`
> і `exit()` у PHP. Повернення значення з `main`, як у C, у Dart нічого не означає.

### Тонкий `main`

`main` читає глобальний світ: аргументи, `stdout`, `stderr`, змінні оточення. Такий код
незручно тестувати. Тому `main` роблять тонким: він лише збирає залежності й викликає
функцію, яка отримує все параметрами і повертає результат.

```dart
import 'dart:io';

import 'package:greeter/cli.dart';

void main(List<String> args) {
  exitCode = runCli(args, stdout, stderr);
}
```

`runCli(List<String> args, StringSink out, StringSink err)` не знає ні про процес, ні про
термінал: `stdout` і `stderr` — це `StringSink`, і `StringBuffer` — теж. У тесті їй передають
`StringBuffer`, а потім порівнюють текст і код виходу. Це вправа 3.

## `dart run`, `dart test` і виконувані файли пакетів

```text
dart run                       # bin/greeter.dart (ім'я файлу = ім'я пакета)
dart run greeter:greeter Ann   # пакет:виконуваний_файл
dart run bin/greeter.dart Bob  # конкретний файл
```

```text
Hello, world!
Hello, Ann!
Hello, Bob!
```

Форма `пакет:файл`
працює й для залежностей: так запускають генератори коду (`dart run build_runner build`).

`dart test` шукає файли `*_test.dart` у `test/` і запускає в кожному `main`. Усередині — функції
`test`, `group`, `expect` з `package:test`:

```dart
import 'package:greeter/greeter.dart';
import 'package:test/test.dart';

void main() {
  test('greets by name', () {
    expect(greet('Dart'), 'Hello, Dart!');
  });
}
```

```text
00:00 +1: All tests passed!
```

## JIT і AOT

Вихідний код на Dart ніколи не виконується «як є». Спочатку спільний фронтенд (CFE, common front
end) розбирає код, перевіряє типи й перетворює його на **kernel** — двійкове проміжне
представлення (файли `.dill`). Далі є два шляхи.

**JIT** (just in time). Віртуальна машина Dart завантажує kernel і компілює функції в
машинний код у міру того, як їх викликають, а гарячі функції перекомпільовує з
оптимізаціями, підглянувши реальні типи. Так працює `dart run`.

- Плюси: швидкий цикл «виправив — запустив», можна підміняти код у живій програмі.
- Мінуси: старт довший (VM треба завантажити й розігріти), пам'яті більше, до процесу входить
  компілятор.

**AOT** (ahead of time). Увесь код компілюється в машинний заздалегідь, під час збирання.
`dart compile exe` дає самостійний бінарник з маленьким рантаймом усередині (збирач сміття,
планувальник), але без компілятора.

- Плюси: миттєвий старт, передбачувана швидкість, не потрібен встановлений Dart.
- Мінуси: збирання довше, код більше не можна підмінити на льоту; те, що вимагає компіляції в
  рантаймі (наприклад, `dart:mirrors`), недоступне.

Замір на тій самій програмі `hello.dart`:

```text
$ time ./hello x          # dart compile exe hello.dart -o hello
real    0m0.005s
$ time dart run hello.dart x
real    0m0.352s
```

Бінарник при цьому важить 6,5 МБ: усередині і програма, і рантайм.

Третій шлях — **веб**: `dart compile js` (dart2js) і `dart compile wasm` (dart2wasm) перекладають
програму в JavaScript або WebAssembly. Теж заздалегідь, але під інший рантайм, зі своїми
особливостями (про `int` у вебі — в уроці 02).

### Чому hot reload у Flutter працює лише в debug

Hot reload — це «виправив код, натиснув `r`, за секунду бачиш зміни, а стан
застосунку (відкритий екран, введений текст) зберігся». Для цього треба замінити код функцій
і класів **у процесі, що працює**. Це вміє лише JIT-машина: інструмент компілює
змінені бібліотеки в новий kernel, надсилає їх у VM, VM перезавантажує класи й функції, а
об'єкти в пам'яті лишаються на місці. Flutter потім перебудовує віджети, і новий `build`
виконується вже новим кодом.

Тому у Flutter три режими:

| Режим | Компіляція | Hot reload | `assert` | Для чого |
|-------|------------|------------|----------|----------|
| debug | JIT | так | увімкнені | розробка |
| profile | AOT | ні | вимкнені | заміри продуктивності |
| release | AOT | ні | вимкнені | користувачам |

Release збирають AOT із трьох причин: швидкий старт, швидкість без прогріву і те, що iOS
узагалі забороняє застосункам генерувати машинний код під час роботи. Звідси часта пастка:
debug-збірка Flutter помітно повільніша за release. Продуктивність міряють лише в profile.

> ⚠️ **Нюанс.** Hot reload не перезапускає `main` і не перестворює вже наявні об'єкти.
> Якщо ти змінив ініціалізатор глобальної змінної або код в `initState`, після hot reload
> змін не видно: потрібен hot restart (`R`), який запускає програму заново, але все ще
> без перезбирання. Про `State` і його життєвий цикл — урок 23.

> 🔁 **У JS/PHP/Vue:** hot reload Flutter схожий на HMR у Vite: модуль підміняється без
> перезавантаження сторінки, стан компонентів зберігається. Різниця в тому, що Vite підміняє
> ES-модулі в браузері, а Flutter — скомпільований код усередині віртуальної машини.

### Як програма дізнається, як її зібрали

```dart
void main() {
  const product = bool.fromEnvironment('dart.vm.product');
  const mode = String.fromEnvironment('MODE', defaultValue: 'dev');
  print('product: $product, mode: $mode');
}
```

```text
$ dart run env.dart
product: false, mode: dev
$ dart run -DMODE=prod env.dart
product: false, mode: prod
$ dart compile exe env.dart -o env -DMODE=prod && ./env
product: true, mode: prod
```

`-D` задає значення на етапі компіляції, а `String.fromEnvironment` має бути `const`:
компілятор підставляє значення просто в код і викидає гілки, які ніколи не виконаються.
У Flutter для того самого є константи `kDebugMode`, `kProfileMode`, `kReleaseMode` і прапорець
`--dart-define`.

## Аналізатор і lints

`dart analyze` перевіряє весь пакет і видає діагностики трьох рівнів:

- **error** — код не скомпілюється (або порушує систему типів);
- **warning** — код скомпілюється, але майже напевно помилковий: невикористаний імпорт,
  мертвий код, порівняння з `null` того, що не може бути `null`;
- **info** — стиль і рекомендації (lints).

```dart
import 'dart:math';
int add(int a,int b){return a+b;}
void check() {
  var unused = 1;
  String s = 42;
  if (add(1, 2) == null) print('never');
}
```

```text
$ dart analyze
  error - lib/messy.dart:5:14 - A value of type 'int' can't be assigned to a variable of type 'String'. Try changing the type of the variable, or casting the right-hand type to 'String'. - invalid_assignment
warning - lib/messy.dart:1:8 - Unused import: 'dart:math'. Try removing the import directive. - unused_import
warning - lib/messy.dart:4:7 - The value of the local variable 'unused' isn't used. Try removing the variable or using it. - unused_local_variable
warning - lib/messy.dart:5:10 - The value of the local variable 's' isn't used. Try removing the variable or using it. - unused_local_variable
warning - lib/messy.dart:6:17 - The operand can't be 'null', so the condition is always 'false'. Try removing the condition, an enclosing condition, or the whole conditional statement. - unnecessary_null_comparison
warning - lib/messy.dart:6:26 - Dead code. Try removing the code, or fixing the code before it so that it can be reached. - dead_code

6 issues found.
$ echo $?
3
```

Наприкінці кожного рядка — ім'я діагностики. За ним шукають пояснення в документації і за ним же
придушують спрацьовування в одному місці:

```dart
// ignore: unused_local_variable
var debugOnly = 1;
```

або в усьому файлі: `// ignore_for_file: unused_local_variable`. Придушувати варто лише з
коментарем, чому тут правило незастосовне.

Код виходу `dart analyze`: за помилок 3, за попереджень 2, коли є лише infos — 0. Щоб infos теж
валили збирання (у CI зазвичай так і роблять), запускають `dart analyze --fatal-infos`.

### `analysis_options.yaml`

```yaml
include: package:lints/recommended.yaml

analyzer:
  language:
    strict-casts: true
    strict-raw-types: true

linter:
  rules:
    - prefer_final_locals

formatter:
  page_width: 100
```

- `include` підключає готовий набір правил. Набори — це звичайні пакети: `package:lints` дає
  `core.yaml` (мінімум) і `recommended.yaml` (його ставить `dart create`), `package:flutter_lints`
  — набір для Flutter.
- `analyzer.language` вмикає строгі режими. `strict-casts` забороняє неявне приведення
  `dynamic` до конкретного типу — часте джерело падінь під час розбору JSON:

```dart
void check(bool verbose, dynamic json) {
  if (verbose)
    print('verbose');
  var count = 1;
  print(count);
  String name = json['name'];
  print(name);
}
```

З одним `recommended.yaml`:

```text
   info - lib/messy.dart:3:5 - Statements in an if should be enclosed in a block. Try wrapping the statement in a block. - curly_braces_in_flow_control_structures
```

З налаштуваннями вище:

```text
  error - lib/messy.dart:6:17 - A value of type 'dynamic' can't be assigned to a variable of type 'String'. Try changing the type of the variable, or casting the right-hand type to 'String'. - invalid_assignment
   info - lib/messy.dart:3:5 - Statements in an if should be enclosed in a block. ... - curly_braces_in_flow_control_structures
   info - lib/messy.dart:4:3 - Local variables should be final. Try making the variable final. - prefer_final_locals
   info - lib/messy.dart:6:3 - Local variables should be final. Try making the variable final. - prefer_final_locals
```

Рядок `String name = json['name'];` без строгого режиму компілюється і падає під час роботи,
якщо в JSON виявиться число. Зі `strict-casts` ти мусиш написати приведення явно
(`json['name'] as String`) і тим самим визнати, що тут можлива помилка. Що таке `dynamic` —
в уроці 02.

## `dart format`

Форматер не налаштовується, крім ширини рядка: у Dart-спільноті весь код виглядає однаково,
і суперечок про стиль на код-рев'ю немає.

```dart
int add(int a,int b){return a+b;}
```

```text
$ dart format --output=show lib/messy.dart
int add(int a, int b) {
  return a + b;
}
```

`dart format --set-exit-if-changed .` повертає 1, якщо щось довелося б змінити, — так
форматування перевіряють у CI.

> ⚠️ **Нюанс.** Починаючи з Dart 3.7 форматер працює у «високому стилі» (tall style) і сам вирішує,
> де ставити кому в кінці списку аргументів: додає її, коли розбиває виклик на
> рядки, і прибирає, коли виклик вміщується в один. Старі посібники радять «постав
> кому в кінці, щоб форматер розбив рядок»: у нових версіях це так не працює.

```dart
void f() {
  log('a very long argument number one here', 'another rather long argument number two');
  log('short', 'args',);
}
```

```text
void f() {
  log(
    'a very long argument number one here',
    'another rather long argument number two',
  );
  log('short', 'args');
}
```

Стару поведінку (кома в кінці змушує розбити рядок) повертає налаштування
`formatter: trailing_commas: preserve` в `analysis_options.yaml` (з Dart 3.8). Його часто вмикають
у Flutter-проєктах, де дерево віджетів читається краще по одному аргументу на рядок.

## `assert`

`assert(умова)` або `assert(умова, повідомлення)` — перевірка інваріанта, яка працює лише
під час розробки. Якщо умова хибна, кидається `AssertionError`.

```dart
void main() {
  var enabled = false;
  assert(() {
    enabled = true;
    return true;
  }());
  print('asserts enabled: $enabled');
  assert(1 + 1 == 3, 'math is broken');
  print('after the assert');
}
```

```text
$ dart run asserts.dart
asserts enabled: false
after the assert
$ dart run --enable-asserts asserts.dart
asserts enabled: true
Unhandled exception:
'file:///.../asserts.dart': Failed assertion: line 8 pos 10: '1 + 1 == 3': math is broken
#0      _AssertionError._doThrowNew (dart:core-patch/errors_patch.dart:67:4)
...
```

Коли `assert` увімкнені:

| Як запущено | `assert` |
|--------------|----------|
| `dart run` | вимкнені, вмикає `--enable-asserts` |
| `dart test` | увімкнені |
| `dart compile exe`, `dart compile js` | вимкнені |
| Flutter debug, `flutter test` | увімкнені |
| Flutter profile і release | вимкнені |

Головна властивість: коли `assert` вимкнено, його вираз **не обчислюється взагалі**. Трюк із
замиканням вище саме цим і користується: `enabled = true` виконується, лише якщо перевірки ввімкнені.
Компілятор у release-збірці викидає `assert` цілком, тому перевірка нічого не коштує.

Звідси правило: в `assert` перевіряють **помилки програміста** — те, що за правильного коду
неможливе: «ширина не від'ємна», «список не порожній, раз ми сюди дійшли». Помилки вхідних
даних (користувач ввів літеру замість числа, файл не знайдено) перевіряють звичайним `if` і
винятком: у release вони теж трапляються, а `assert` там уже немає. Докладно про помилки — урок 07.

> 🔁 **У JS/PHP/Vue:** у PHP є `assert()` з налаштуванням `zend.assertions`, яке в
> продакшені зазвичай вимкнене, — та сама ідея. У JS найближчий аналог — `console.assert`, але він
> не кидає виняток і не зникає зі збірки сам. У Vue попередження dev-режиму
> (`if (__DEV__) warn(...)`) вирізає бандлер із прод-збірки — за змістом це і є `assert`.

## Як це влаштовано всередині

```text
              ┌──────────────────────────────────────────────┐
 .dart ──► CFE (розбір, перевірка типів) ──► kernel (.dill)  │
              └──────────────────────────────────────────────┘
                     │                   │                 │
                     ▼                   ▼                 ▼
               Dart VM (JIT)      gen_snapshot (AOT)   dart2js / dart2wasm
               dart run, тести,   dart compile exe,    dart compile js/wasm,
               Flutter debug,     Flutter profile      Flutter web
               hot reload         і release
```

- **CFE** один для всіх шляхів, і аналізатор використовує ту саму логіку перевірки типів. Тому
  помилка типів однакова в редакторі, в `dart run` і в збірці.
- **Kernel** не залежить від платформи. JIT-машина виконує його, компілюючи по ходу; під час hot
  reload їй надсилають новий kernel змінених бібліотек.
- **AOT** знає всю програму цілком (whole-program compilation): видаляє невикористаний код
  (tree shaking), підставляє константи, викидає `assert` і гілки за `const bool`. Ціна —
  програма більше не може завантажити код, якого не було під час збирання.
- Код виходу процесу визначається `exitCode` або `exit()`, а не поверненням з `main`. Сама
  програма завершується, коли в головного ізолята не лишилося роботи: черга подій порожня,
  таймерів і відкритих портів немає (урок 16).

Звідси можна передбачити поведінку в незнайомому випадку. Наприклад: чи спрацює `assert` у
бінарнику з `dart compile exe`? Ні: це AOT-збірка, компілятор викинув перевірки під час збирання, і
прапорця, який повернув би їх у готовий бінарник, немає (перевірено: `asserts enabled: false`).

## Типові помилки

**Імпорт свого коду через `../lib/`.**

```dart
import '../lib/greeter.dart'; // у bin/app.dart
```

```text
info - Can't use a relative path to import a library in 'lib'. ... - avoid_relative_lib_imports
```

Виправлення: `import 'package:greeter/greeter.dart';`.

**Код виходу через `return` з `main`.** `int main() => 3;` завершиться з кодом 0. Потрібно
`exitCode = 3;`.

**`exit()` посеред асинхронної роботи.** Недописаний файл, невідправлений запит: усе, що
чекало своєї черги, пропаде. Використовуй `exitCode` і дай програмі завершитися самій.

**Побічний ефект усередині `assert`.**

```dart
assert(cache.remove(key) != null); // у release видалення не буде
```

У debug програма працює, у release — ні, бо вираз не обчислюється. Виправлення:
дія окремо, перевірка окремо.

```dart
final removed = cache.remove(key);
assert(removed != null);
```

**Перевірка користувацького введення через `assert`.** У release перевірки немає, і неправильні
дані проходять далі. Для введення — `if` і виняток.

**Очікування, що `dart run` перевіряє `assert`.** Без `--enable-asserts` вони мовчки пропускаються.
Тести (`dart test`) їх вмикають, тому тест може ловити `AssertionError`, а запуск через
`dart run` — ні.

**Заміри швидкості Flutter-застосунку в debug.** Debug — це JIT без прогріву плюс перевірки й
налагоджувальні сервіси. Міряють у profile.

**Імпорт пакета, якого немає в `pubspec.yaml`.** Якщо пакет прийшов транзитивно (його тягне
інша залежність), код навіть запуститься, але аналізатор попередить:

```text
info - usepath.dart:1:8 - The imported package 'args' isn't a dependency of the importing package. Try adding a dependency for 'args' in the 'pubspec.yaml' file. - depend_on_referenced_packages
```

Щойно залежність-посередник перестане його тягнути, збирання зламається. Виправлення:
`dart pub add args`.

## Контрольні запитання

1. Чим бібліотека відрізняється від пакета в Dart? Де проходить межа видимості імені `_total`?
2. Що виведе програма і з яким кодом завершиться процес під час `dart run app.dart`?

   ```dart
   int main() {
     print('bye');
     return 2;
   }
   ```

3. Чим `exitCode = 1` відрізняється від `exit(1)`? Коли друге небезпечне?
4. Який список отримає `main` під час `dart run bin/tool.dart --out "my file.txt" -v`?
5. Чому hot reload працює в debug-збірці Flutter і не працює в release? Назви дві
   причини, з яких release збирають AOT.
6. Що поганого в цьому коді? (`seen` — це `Set<String>`, його `add` повертає `true`, якщо елемента
   ще не було.)

   ```dart
   assert(seen.add(id), 'duplicate id $id');
   ```

7. Де тут помилка проєктування: функція перевіряє, що користувач ввів вік від 0 до 150,
   через `assert(age >= 0 && age <= 150)`?
8. `dart analyze` знайшов лише дві діагностики рівня info. З яким кодом він завершиться? Як
   зробити, щоб CI падав на infos?
9. Що робить `strict-casts` і яку помилку часу виконання він перетворює на помилку аналізу?
10. Чому `String.fromEnvironment` треба викликати як `const`? Що компілятор може зробити з
    кодом під `if (const bool.fromEnvironment('dart.vm.product'))`?
11. Навіщо робити `main` тонким? Як протестувати програму, яка друкує в `stdout` і
    задає код виходу?
12. Де лежать завантажені залежності і що пов'язує `package:path/path.dart` з файлом на диску?
13. Ти додав кому після останнього аргументу, щоб форматер розбив виклик на рядки, а
    `dart format` її видалив. Чому, і як повернути стару поведінку?

## Вправи

Усі вправи — в `exercises/lib/lesson_01/`, тести — `exercises/test/lesson_01_test.dart`.
Запускай з теки `exercises`.

### Вправа 1 ★ — привітання

Файл `greeting.dart`, функція `greeting(List<String> names)`. Правила — у doc comment:
«Hello, world!» без імен, «Hello, Ann and Bob!» для двох, коми для трьох і більше; імена
обрізаються, порожні пропускаються.

```bash
dart test test/lesson_01_test.dart --name "exercise 1"
```

Підказки: спочатку отримай очищений список, потім розбирай випадки за його довжиною. Знадобляться
`trim`, `isNotEmpty`, `join`, `last`, `sublist`.

### Вправа 2 ★ — передбач

Файл `predictions.dart`: шість геттерів, у кожному заміни `throw` своєю відповіддю. Спочатку дай відповідь
без запуску, потім перевір кожну відповідь реальною командою: створи файл у будь-якій тимчасовій теці і
запусти `dart run`, `dart compile js` (результат виконай через `node`, якщо він встановлений),
`dart analyze`.

```bash
dart test test/lesson_01_test.dart --name "exercise 2"
```

Підказки: розділи «Код виходу», «JIT і AOT», «`assert`», «Аналізатор і lints».

### Вправа 3 ★★ — тонкий `main` (проєктування)

Файл `cli.dart`, функція `runCli(List<String> args, StringSink out, StringSink err)`. Це вся
програма `greet`, крім `main`: розбір аргументів, `--shout`, `--help`, `--`, помилки з кодом 64.
Поведінку описано в doc comment. Функція не повинна імпортувати `dart:io`.

```bash
dart test test/lesson_01_test.dart --name "exercise 3"
```

Коли тести зелені, за бажанням створи `exercises/bin/greet.dart` з тонким `main` з розділу
«Тонкий `main`» і запусти `dart run bin/greet.dart --shout Ann Bob`.

Підказки: пройди аргументами один раз і заведи прапорець «опції закінчилися». Для `--help`
вивід і повернення — одразу, не чекаючи кінця списку. Використай `greeting` з вправи 1.

### Вправа 4 ★★ — перевірки для розробки

Файл `checks.dart`:

- `assertsEnabled()` — дізнатися зсередини програми, чи обчислюються `assert`.
- `percentOf(part, whole)` — відсоток з округленням униз (`part * 100 ~/ whole`; оператор `~/`
  — цілочисельне ділення, урок 02). Неправильні аргументи — помилка коду, що викликає: ловити їх
  лише `assert`, повідомлення має містити слово `whole`.

```bash
dart test test/lesson_01_test.dart --name "exercise 4"
```

Підказки: розділ «`assert`»: який вираз не обчислюється, коли перевірки вимкнені?
Другий аргумент `assert` — повідомлення.

## Далі

- [Dart command-line tool](https://dart.dev/tools/dart-tool)
- [Customizing static analysis](https://dart.dev/tools/analysis)
- [Dart compile](https://dart.dev/tools/dart-compile)
- [Hot reload у Flutter](https://docs.flutter.dev/tools/hot-reload)

Перед наступним уроком перевір, що ти:

- [ ] можеш створити проєкт, додати залежність, запустити його, тести й аналізатор;
- [ ] знаєш, що `_ім'я` приватне для файлу, а `package:` вказує в `lib/`;
- [ ] задаєш код виходу через `exitCode`, а не поверненням з `main`;
- [ ] поясниш, чому hot reload вимагає JIT, а release збирають AOT;
- [ ] знаєш, де `assert` увімкнені і чому в них не можна писати побічні ефекти.
