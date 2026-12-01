# 07. Помилки й винятки

> **Після уроку ти зможеш:** розрізнити `Exception` і `Error` і пояснити, чому одне ловлять, а
> інше ні; писати `try`/`on`/`catch`/`finally` і передбачати порядок виконання; зберегти
> стек під час повторного кидання (`rethrow`, `Error.throwWithStackTrace`); спроєктувати свій тип
> винятку; обрати між винятком, `null` і поверненням списку проблем.
> **Треба знати:** уроки 01–06; особливо `assert` (урок 01), `Never` (уроки 02 і 04),
> функції як значення (урок 05).

## Навіщо це

У JS кинути можна що завгодно, і майже завжди ловлять усе підряд: `catch (e)`. У PHP є
ієрархія `Throwable` → `Exception` і `Error`, і `TypeError` чи `DivisionByZeroError` — це
`Error`, який `catch (Exception $e)` не спіймає. У Dart схожий поділ, але з жорсткішим
змістом:

- **`Exception`** — очікувана невдача, яку код, що викликає, може й мусить обробити:
  користувач ввів не число, файлу немає, мережа відвалилася.
- **`Error`** — помилка в програмі: викликали метод із неправильним аргументом, узяли елемент порожнього
  списку, порушили інваріант. Її не обробляють, а **виправляють у коді**.

Ця різниця визначає, що ловити, що кидати і як проєктувати API. Код, який ловить
усе підряд, перетворює баги на тихі неправильні результати.

## `throw`, `try`, `on`, `catch`, `finally`

```dart
int parseAge(String text) {
  final age = int.parse(text);
  if (age < 0) throw ArgumentError.value(age, 'text', 'must not be negative');
  return age;
}

void main() {
  for (final input in ['42', 'abc', '-1']) {
    try {
      print('age: ${parseAge(input)}');
    } on FormatException catch (e) {
      print('not a number: ${e.message} (${e.source})');
    } on ArgumentError catch (e) {
      print('bad value: $e');
    } finally {
      print('checked "$input"');
    }
  }
}
```

```text
age: 42
checked "42"
not a number: Invalid radix-10 number (abc)
checked "abc"
bad value: Invalid argument (text): must not be negative: -1
checked "-1"
```

- `throw вираз` — кинути об'єкт. `throw` — **вираз** типу `Never` (урок 04), його можна
  писати в `=>` і після `??`.
- `on Тип` — спіймати лише цей тип (і підтипи). Перевіряються по черзі, спрацьовує перший
  відповідний; тому конкретні типи пишуть раніше за загальні.
- `catch (e)` — отримати об'єкт; `catch (e, stackTrace)` — ще й стек.
- `on Тип catch (e)` — і те, і інше; `on Тип` без `catch` — спіймати, не використовуючи об'єкт.
- `catch (e)` без `on` ловить **усе**, включно з `Error` і кинутими рядками.
- `finally` виконується завжди: після успішного `try`, після спійманого винятку і навіть
  коли виняток летить далі.

> 🔁 **У JS/PHP/Vue:** `on FormatException catch (e)` — це `catch (FormatException $e)` у
> PHP. У JS фільтрувати за типом можна лише вручну: `catch (e) { if (e instanceof X) ...
> else throw e; }`.

### Порядок виконання з `finally`

```dart
int withFinally() {
  try {
    print('try');
    return 1;
  } finally {
    print('finally');
  }
}

void main() {
  print(withFinally());
  try {
    try {
      throw FormatException('inner');
    } finally {
      print('cleanup runs, the exception continues');
    }
  } on FormatException catch (e) {
    print('outer caught: $e');
  }
}
```

```text
try
finally
1
cleanup runs, the exception continues
outer caught: FormatException: inner
```

`finally` виконується перед тим, як `return` фактично поверне значення, і перед тим, як
виняток покине блок. `try`/`finally` без `catch` — звичайний спосіб «звільнити ресурс, хоч би
що сталося».

> ⚠️ **Нюанс.** `return` або `throw` усередині `finally` **замінює** виняток, що летить:

```dart
int overrides() {
  try {
    throw StateError('lost');
  } finally {
    return -1;
  }
}
```

`overrides()` поверне `-1`, а `StateError` безслідно зникне. Так само виняток, кинутий у
`finally`, замінить початковий:

```dart
try {
  try {
    throw StateError('first');
  } finally {
    throw FormatException('second');
  }
} catch (e) {
  print(e); // FormatException: second
}
```

Про перший випадок попереджає лінтер `control_flow_in_finally` (у `recommended` його немає,
увімкни в `analysis_options.yaml`):

```text
info - Use of 'return' in a 'finally' clause. Try restructuring the code. - control_flow_in_finally
```

У `finally` — лише прибирання.

## `Exception` і `Error`

```dart
void main() {
  final failures = <void Function()>[
    () => [1, 2][5],
    () => int.parse('x'),
    () => (null as dynamic).foo(),
    () => <int>[].first,
    () => const [1].add(2),
    () => ('a' as dynamic) as int,
    () => throw ArgumentError('bad'),
    () => throw Exception('plain'),
    () => throw 'just a string',
  ];
  for (final fail in failures) {
    try {
      fail();
    } catch (e) {
      final kind = e is Error ? 'Error' : (e is Exception ? 'Exception' : 'other');
      print('$kind ${e.runtimeType}: ${'$e'.split('\n').first}');
    }
  }
}
```

```text
Error RangeError: RangeError (length): Invalid value: Not in inclusive range 0..1: 5
Exception FormatException: FormatException: Invalid radix-10 number (at character 1)
Error NoSuchMethodError: NoSuchMethodError: The method 'foo' was called on null.
Error StateError: Bad state: No element
Error UnsupportedError: Unsupported operation: Cannot add to an unmodifiable list
Error _TypeError: type 'String' is not a subtype of type 'int' in type cast
Error ArgumentError: Invalid argument(s): bad
Exception _Exception: Exception: plain
other String: just a string
```

Майже все, що кидає сама платформа, — `Error`: індекс поза діапазоном, звернення до
неіснуючого методу, неправильний тип, зміна незмінного. Це помилки в коді, а не в даних.
`Exception` — те, що залежить від зовнішнього світу: розбір тексту, введення-виведення, мережа.

| `Error` (баг, виправити код) | Коли кидати |
|------------------------------|---------------|
| `ArgumentError` | аргумент неприпустимий за контрактом функції |
| `RangeError` | індекс або число поза діапазоном |
| `StateError` | об'єкт у невідповідному стані: `first` у порожнього списку, запис у закритий потік |
| `UnsupportedError` | операція не підтримується цим об'єктом |
| `UnimplementedError` | ще не написано (заготовки вправ) |
| `TypeError`, `NoSuchMethodError` | кидає рантайм у разі порушення типів |
| `AssertionError` | кидає `assert` (урок 01) |
| `LateError`, `StackOverflowError`, `OutOfMemoryError` | кидає рантайм |

| `Exception` (очікувано, обробити) | Коли кидати |
|------------------------------------|---------------|
| `FormatException` | текст не в тому форматі |
| `IOException` і підкласи (`dart:io`) | файли, сокети, процеси |
| `TimeoutException` (`dart:async`) | минув час очікування |
| власні класи | очікувані невдачі своєї предметної області |

> ⚠️ **Нюанс.** `Exception('text')` створює об'єкт внутрішнього класу `_Exception`. Для
> прикладних помилок його не використовують: спіймати його за типом не можна, хіба що загальним
> `on Exception`. Оголошуй свій клас (нижче).

### Чому `Error` не ловлять

```dart
int total(List<int> items) {
  try {
    var sum = 0;
    for (var i = 0; i <= items.length; i++) {
      sum += items[i];
    }
    return sum;
  } catch (e) {
    return 0;
  }
}

void main() {
  print(total([1, 2, 3]));
}
```

```text
0
```

У циклі помилка на одиницю (`<=`), останній `items[i]` кидає `RangeError`. `catch (e)` його
спіймав і повернув 0. Програма не впала — і видає неправильну суму, а баг знайдуть нескоро. Без
`try` програма впала б під час першого ж запуску зі стеком, що вказує на рядок із помилкою.

`Error` означає: програма в стані, якого автор не передбачив. Продовжувати роботу
безглуздо — наступні кроки спираються на неправильні дані. Правильна реакція — впасти
гучно (у розробці) або повідомити в систему моніторингу й показати «щось пішло не так» на
найвищому рівні (у продакшені). Ловити конкретні `Error` у звичайному коді, щоб «обійти»,
— не можна.

Звідси правила:

- Ловити конкретні `Exception`: `on FormatException`, `on SocketException`, свої типи.
- Не писати `catch (e)` без `on` у звичайному коді. Виняток — верхній рівень (обробник
  запиту, головний цикл застосунку, `FlutterError.onError`), який логує все й не дає
  процесу померти.
- Не кидати рядки та інші об'єкти, що не є `Exception` або `Error`: їх не спіймаєш за
  типом.

Лінтери (не входять у `recommended`, їх вмикають в `analysis_options.yaml`, урок 01) стежать за
цим:

```text
info - Don't throw instances of classes that don't extend either 'Exception' or 'Error'. ... - only_throw_errors
info - Catch clause should use 'on' to specify the type of exception being caught. ... - avoid_catches_without_on_clauses
info - The type 'RangeError' should not be caught because it is a subclass of 'Error'. ... - avoid_catching_errors
```

> 🔁 **У JS/PHP/Vue:** у PHP 7+ так само: `TypeError`, `ArgumentCountError`,
> `DivisionByZeroError` — це `Error`, і `catch (Exception $e)` їх не ловить. У JS усе —
> `Error`, і різницю між «баг» і «очікувана невдача» доводиться тримати в голові.

## Неперехоплений виняток

```dart
void main() {
  print('before');
  throw StateError('nobody caught me');
}
```

```text
before
Unhandled exception:
Bad state: nobody caught me
#0      main (file:///.../uncaught.dart:3:3)
...
```

Процес `dart run` завершується з кодом 255. У Flutter необроблений виняток у `build` не
вбиває застосунок: фреймворк показує червоний екран у debug (сірий у release) на місці
віджета й передає помилку в `FlutterError.onError` (урок 30).

## Стек викликів: `StackTrace`

```dart
void level3() => throw StateError('deep problem');
void level2() => level3();
void level1() => level2();

void main() {
  try {
    level1();
  } catch (e, stackTrace) {
    print('caught: $e');
    print(stackTrace.toString().split('\n').take(3).join('\n'));
  }
}
```

```text
caught: Bad state: deep problem
#0      level3 (file:///.../stack.dart:1:18)
#1      level2 (file:///.../stack.dart:2:18)
#2      level1 (file:///.../stack.dart:3:18)
```

Стек — другий параметр `catch`. Він показує шлях до місця, **де кинули**, а не де спіймали.
У логах без стека помилку майже неможливо знайти, тому під час логування передавай обидва.

`Error` має ще поле `stackTrace`: рантайм заповнює його під час першого кидання.

```dart
final error = StateError('x');
print(error.stackTrace == null); // true
try {
  throw error;
} catch (_) {}
print(error.stackTrace == null); // false
```

### `rethrow` проти `throw e`

```dart
void fail() => throw FormatException('original');

void withRethrow() {
  try {
    fail();
  } catch (e) {
    rethrow;
  }
}

void withThrow() {
  try {
    fail();
  } catch (e) {
    throw e;
  }
}

void main() {
  for (final f in [withRethrow, withThrow]) {
    try {
      f();
    } catch (e, st) {
      print(st.toString().split('\n').first);
    }
  }
}
```

```text
#0      fail (file:///.../trace.dart:3:16)
#0      withThrow (file:///.../trace.dart:17:5)
```

`rethrow` кидає той самий виняток **з початковим стеком**: видно, що помилка у `fail`. `throw e`
починає новий стек із місця повторного кидання, і `fail` з нього зникла. Правило: якщо треба
прокинути спійманий виняток далі (залогувати й прокинути, частково обробити) — лише
`rethrow`.

### Обгорнути, зберігши стек: `Error.throwWithStackTrace`

Часто низькорівневий виняток треба перетворити на виняток свого рівня: `FormatException`
під час розбору порту — на «помилку конфігурації». Новий об'єкт, але стек — від початкового місця:

```dart
class ConfigException implements Exception {
  ConfigException(this.message, {this.cause});
  final String message;
  final Object? cause;

  @override
  String toString() => 'ConfigException: $message${cause == null ? '' : ' (cause: $cause)'}';
}

int readPort(String text) {
  try {
    return int.parse(text);
  } on FormatException catch (e, st) {
    Error.throwWithStackTrace(ConfigException('port is not a number', cause: e), st);
  }
}

void main() {
  try {
    readPort('80x');
  } on ConfigException catch (e, st) {
    print('main: ${e.message}');
    print(st.toString().split('\n').first);
  }
}
```

```text
main: port is not a number
#0      int._handleFormatError (dart:core-patch/integers_patch.dart:150:5)
```

`Error.throwWithStackTrace` повертає `Never`, тому функція компілюється без `return` після
`catch`. Поле `cause` зберігає початкову помилку для логів.

## Власні типи винятків

```dart
class ConfigException implements Exception {
  ConfigException(this.message, {this.line, this.cause});

  final String message;
  final int? line;
  final Object? cause;

  @override
  String toString() =>
      'ConfigException${line == null ? '' : ' at line $line'}: $message';
}
```

- **`implements Exception`**, а не `extends`: в `Exception` немає реалізації, яку варто було б
  успадковувати, це інтерфейс-маркер (про `implements` — урок 09).
- **Поля** з даними для обробки: номер рядка, початкова помилка, код. Код, що викликає,
  розгалужується за полями й типом, а не розбирає текст повідомлення.
- **`toString`** для логів. Без нього `print(e)` виведе `Instance of 'ConfigException'`.
- Один тип на **категорію**, яку код, що викликає, оброблятиме по-різному, а не на кожне
  повідомлення. Якщо всі помилки конфігурації обробляються однаково — вистачить одного класу з
  полем `message`.

Власні `Error` пишуть рідко: для порушень контракту вистачає `ArgumentError`, `StateError`,
`RangeError`, `UnsupportedError`.

## Виняток, `null` чи результат?

Не кожна невдача має бути винятком. Три способи повідомити про неї:

```dart
int.parse('x');     // кидає FormatException
int.tryParse('x');  // повертає null
```

**Виняток** — коли невдача рідкісна, код, що викликає, зазвичай не може її виправити на місці, і
природно передати її вище: файл конфігурації пошкоджено, сервер повернув сміття. Виняток
не можна забути обробити мовчки: якщо ніхто не спіймав, програма впаде.

**`null`** (`tryParse`, `firstOrNull`, `map[key]`) — коли «немає результату» — нормальний,
частий наслідок, і причина неважлива. Null safety (урок 04) змусить код, що викликає, обробити
`null`. Мінус — причина невдачі губиться.

**Значення з описом проблем** — коли невдача очікувана, а коду, що викликає, потрібні подробиці:
перевірка форми повертає список помилок за полями, щоб показати їх усі одразу. Виняток
повідомив би лише про першу.

Частий прийом — дати обидва варіанти, як `int.parse`/`int.tryParse`: один кидає, інший
повертає `null`, а вся логіка — у спільній функції (вправа 4).

Із `sealed`-класами (урок 11) і патернами (урок 14) можна оголосити тип-результат `Success |
Failure`, який компілятор змусить розібрати повністю. Поки що досить вибору між трьома
варіантами вище.

> ⚠️ **Нюанс.** Порушення контракту функції — це не «невдача», а баг коду, що викликає. Його не
> повертають ні як `null`, ні як список проблем: це `ArgumentError` або `assert`. Наприклад,
> `percentOf(part, whole)` з `whole == 0` (урок 01): код, що викликає, мав перевірити.

## Асинхронні помилки — коротко

В асинхронному коді (`Future`, `async`/`await`) винятки працюють так само всередині `async`-функції:
`try`/`catch` навколо `await` ловить помилку. Але виняток із `Future`, на який ніхто не чекає,
не потрапить в охопний `try`: він спливе окремо як необроблена асинхронна помилка. Це
тема уроку 17.

## Як це влаштовано всередині

- **Кидання — це розкручування стека.** `throw` шукає найближчий охопний `try` з відповідним
  `on` у поточній функції, потім у тій, що її викликала, і так далі. Дорогою виконуються блоки `finally`.
  Кадри стека, через які пройшов виняток, знищуються, тому повернутися до місця кидання
  не можна.
- **`try` майже безкоштовний**, доки нічого не кинуто: компілятор будує таблиці обробників, і
  нормальний шлях виконання не витрачає на них час. Дорогий сам виняток: створення
  `StackTrace` і розкручування. Тому винятки не використовують для звичайного керування потоком
  (виходу з циклу, частих «не знайдено»).
- **`StackTrace`** збирається в момент кидання. Для `Error` він зберігається в полі `stackTrace`
  об'єкта; для решти об'єктів — лише в другому параметрі `catch`.
- **`on T`** — перевірка `e is T` під час роботи. Кинути можна будь-який не-`null` об'єкт, але
  `on` корисний лише для типів, за якими має сенс розрізняти.
- **`rethrow`** — окрема інструкція, яка продовжує розкручування з початковим стеком;
  `throw e` створює нову точку кидання.

## Типові помилки

**`catch (e)` навколо всього.** Ловить баги й перетворює їх на неправильні результати. Лови
конкретні `Exception`; загальний `catch` — лише на верхньому рівні, з логуванням.

**Порожній `catch`.**

```dart
try {
  saveSettings();
} catch (_) {}
```

Помилка зникла, користувач думає, що налаштування збережено. Якщо помилку справді можна
ігнорувати, напиши в коментарі чому; інакше повідом користувача або залогуй.

**`throw e` замість `rethrow`.** Стек втрачає місце початкової помилки.

**Кидати рядки.** `throw 'not found'` не можна спіймати за типом і не можна відрізнити від іншого
рядка. Кидай `Exception` або `Error`.

**`Exception('...')` для прикладних помилок.** Спіймати його окремо від інших не можна. Оголоси
клас.

**Розбір `e.toString()` для рішення, що робити.** Повідомлення змінюються між версіями. Розгалужуйся за
типом і полями винятку.

**Винятки для звичайного потоку.** `try { return map[key]!; } catch (_) { return
fallback; }` — повільно й ловить зайве. `map[key] ?? fallback`.

**`return` у `finally`.** Ковтає виняток. У `finally` — лише прибирання.

**`assert` для перевірки зовнішніх даних.** У release його немає (урок 01). Зовнішні дані перевіряють
кодом, який працює завжди, і повідомляють через `Exception`, `null` або список проблем.

## Контрольні запитання

1. Чим `Exception` відрізняється від `Error` за змістом? Хто має реагувати на кожне з них і
   як?
2. Що надрукує код?

   ```dart
   try {
     print('a');
     throw FormatException('x');
   } on StateError {
     print('b');
   } on Exception catch (e) {
     print('c ${e.runtimeType}');
   } finally {
     print('d');
   }
   print('e');
   ```

3. Чому `catch (e) { return 0; }` навколо підрахунку суми небезпечний? Що побачив би розробник без
   нього?
4. Чим `rethrow` відрізняється від `throw e`? Коли потрібен `Error.throwWithStackTrace`?
5. Що поверне функція і що станеться з винятком?

   ```dart
   int f() {
     try {
       throw StateError('x');
     } finally {
       return 1;
     }
   }
   ```

6. Який тип кинути в кожному випадку: (а) функція `withdraw(amount)` отримала від'ємну
   суму; (б) на рахунку недостатньо грошей; (в) метод `send` викликано в закритого з'єднання;
   (г) у відповіді сервера немає обов'язкового поля.
7. Чому власні винятки оголошують через `implements Exception`, а не кидають
   `Exception('повідомлення')`?
8. Що має бути в класі власного винятку, крім повідомлення? Навіщо `toString`?
9. Коли повернути `null`, коли кинути виняток, а коли повернути список проблем? Наведи по
   прикладу.
10. Де в програмі доречний `catch` без `on`? Що він має робити?
11. Чому винятки не використовують для звичайного керування потоком, хоча `try` майже
    безкоштовний?
12. Що станеться, якщо кинути виняток усередині `finally`, коли з `try` уже летить інший?
13. Функція-генератор `sync*` перевіряє аргумент і кидає `ArgumentError`. Коли код, що викликає,
    його побачить? (Згадай урок 05.)

## Вправи

Файли — в `exercises/lib/lesson_07/`, тести — `exercises/test/lesson_07_test.dart`.

### Вправа 1 ★ — передбач

Файл `predictions.dart`: що є `Exception`, а що `Error`; що поверне `return` у `finally`;
у якому порядку виконаються вкладені `try`/`on`/`finally`. Код запитань — у тому самому файлі, не
змінюй його.

```bash
dart test test/lesson_07_test.dart --name "exercise 1"
```

Підказки: розділи «Порядок виконання з `finally`» і «`Exception` і `Error`». Чи підходить
`on StateError` до `FormatException`? Що виконується після неспійманого винятку у
внутрішній функції?

### Вправа 2 ★★ — файл конфігурації

Файл `config.dart`: `parseConfig(text)` і `readPort(config)`. Клас `ConfigException` уже
оголошено. Кожна помилка — `ConfigException` з номером рядка, якщо вона стосується рядка;
`FormatException` з `int.parse` обгортається, зберігаючи причину й стек.

```bash
dart test test/lesson_07_test.dart --name "exercise 2"
```

Підказки: номер рядка — індекс плюс один, рахуючи й пропущені рядки. `indexOf('=')` і
`substring`. Для обгортки — розділ «Обгорнути, зберігши стек»; тест перевіряє, що в стеку
є `int.parse`.

### Вправа 3 ★★ — повтор

Файл `retry.dart`, `retry(action, {attempts, retryIf, onRetry})`. Повторювати лише
`Exception`, і лише ті, що схвалив `retryIf`; `Error` — одразу назовні; після останньої
спроби — початковий виняток із початковим стеком.

```bash
dart test test/lesson_07_test.dart --name "exercise 3"
```

Підказки: цикл за спробами з `return` з `try`. `on Exception catch (e)` і `rethrow`. Як
викликати необов'язкову функцію (`retryIf` може бути `null`)? Згадай `?.` (у функції є
метод `call`).

### Вправа 4 ★★★ — реєстрація (проєктування)

Файл `signup.dart`. Одна логіка перевірки, три способи повідомити про результат:
`signupProblems` повертає всі проблеми списком (для форми), `parseSignup` кидає
`SignupException` (для коду, де неправильне введення — виняткова ситуація), `tryParseSignup`
повертає `null` (коли причина неважлива). Спочатку виріши, яка функція містить логіку, а які
спираються на неї.

```bash
dart test test/lesson_07_test.dart --name "exercise 4"
```

Підказки: розділ «Виняток, `null` чи результат?». Список проблем зручно будувати літералом
з `if`/`else` (урок 06). `int.tryParse` не кидає. У `parseSignup` перевірку вже зроблено: там
`int.parse` не може впасти.

## Далі

- [Error handling](https://dart.dev/language/error-handling)
- [`Exception`](https://api.dart.dev/dart-core/Exception-class.html) і
  [`Error`](https://api.dart.dev/dart-core/Error-class.html) в API
- [Effective Dart: Usage — Error handling](https://dart.dev/effective-dart/usage#error-handling)

Перед наступним уроком перевір, що ти:

- [ ] кидаєш `Error` для багів і `Exception` (власні класи) для очікуваних невдач;
- [ ] ловиш конкретні типи через `on` і не глушиш `Error`;
- [ ] прокидаєш через `rethrow` і обгортаєш через `Error.throwWithStackTrace`;
- [ ] знаєш, що робить `finally` і чому в ньому немає `return`;
- [ ] обираєш між винятком, `null` і списком проблем свідомо.
