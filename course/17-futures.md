# 17. Future і async/await

> **Після уроку ти зможеш:**
> - читати й писати асинхронний код і на `then`/`catchError`, і на `async`/`await`, розуміючи, що
>   одне перетворюється на інше;
> - точно сказати, де асинхронну помилку буде перехоплено, а де вона стане «uncaught»;
> - запускати незалежні операції паралельно (`Future.wait`, `.wait` на записах) і не робити
>   цього випадково послідовно;
> - перетворити callback-API на `Future` через `Completer` і обмежити очікування через `timeout`.
>
> **Треба знати:** event loop і черги (урок 16), винятки (урок 07), дженерики (урок 13),
> записи (урок 14).

## Навіщо це

`Future<T>` у Dart — це `Promise<T>` із JS: об'єкт, який зараз не містить результату, але
колись міститиме значення типу `T` або помилку. `async`/`await` влаштовані як у
TypeScript. Якщо ти писав `const user = await api.get(...)` у Vue, синтаксис тобі знайомий.

Відмінності — у деталях, і саме вони ламають програми:

- помилка у `Future`, яку ніхто не обробив, у Dart за замовчуванням валить консольну програму
  (у JS це попередження `unhandledrejection` у браузері й, у нових версіях Node, теж падіння);
- типізація сувора: `catchError` зобов'язаний повернути значення того самого типу, що й `Future`;
- аналізатор уміє ловити «забутий `await`» — і це одна з найкорисніших перевірок у Dart.

У PHP аналога немає: `$pdo->query()` блокує процес до відповіді. Найближче — проміси ReactPHP або
Guzzle (`$client->getAsync()->then(...)`), де ідея та сама.

## Стани Future

У `Future` три стани:

| Стан | Що всередині |
|-----------|------------|
| uncompleted (не завершений) | нічого; є список підписників |
| completed with a value | значення типу `T` |
| completed with an error | об'єкт помилки і `StackTrace` |

`Future` завершується один раз і назавжди. Подивитися стан ззовні не можна: у `Future` немає
`isCompleted` чи `value`. Це свідоме рішення: код, що розгалужується на «вже готово / ще
ні», поводиться по-різному залежно від таймінгу (урок 16, розділ про «синхронно чи
асинхронно»). Єдиний спосіб отримати результат — підписатися (`then`/`await`).

```dart
import 'dart:async';

void main() {
  final f = Future.delayed(const Duration(milliseconds: 10), () => 1);
  print(f);
  FutureOr<int> x = 3;
  print(x is Future);
}
```

```
Instance of 'Future<int>'
false
```

`FutureOr<T>` — тип-об'єднання «`T` або `Future<T>`». Його приймають API, яким байдуже,
синхронний результат чи асинхронний: `then` приймає колбек, що повертає `FutureOr<R>`;
`await` працює з будь-яким значенням, не лише з `Future`.

> ⚠️ **Нюанс.** `Future<void>` і `void` — різні речі. Функція `Future<void> save() async`
> повертає об'єкт, на який можна чекати і в якого можна перехопити помилку. `void save() async`
> не повертає нічого: дочекатися її не можна, помилка з неї йде в нікуди (див. «Типові помилки»).

## then/catchError і async/await — одне й те саме

```dart
Future<int> loadCount() =>
    Future.delayed(const Duration(milliseconds: 10), () => 41);

Future<int> failing() =>
    Future.delayed(const Duration(milliseconds: 10), () => throw StateError('db is down'));

void main() {
  loadCount()
      .then((n) => n + 1)
      .then((n) => print('then: $n'))
      .whenComplete(() => print('then chain finished'));

  failing()
      .then((n) => print('never printed: $n'))
      .catchError((Object e) => print('catchError: $e'))
      .whenComplete(() => print('error chain finished'));
}
```

```
then: 42
then chain finished
catchError: Bad state: db is down
error chain finished
```

Те саме через `async`/`await`:

```dart
Future<int> loadCount() =>
    Future.delayed(const Duration(milliseconds: 10), () => 41);

Future<int> failing() =>
    Future.delayed(const Duration(milliseconds: 10), () => throw StateError('db is down'));

Future<void> main() async {
  final n = await loadCount();
  print('await: ${n + 1}');

  try {
    final m = await failing();
    print('never printed: $m');
  } on StateError catch (e) {
    print('try/catch: $e');
  } finally {
    print('finally runs either way');
  }
}
```

```
await: 42
try/catch: Bad state: db is down
finally runs either way
```

Відповідність:

| Ланцюжок | `async`/`await` |
|---------|-----------------|
| `f.then((v) => ...)` | `final v = await f; ...` |
| `.catchError(handler)` | `try { ... } catch (e) { ... }` |
| `.catchError(handler, test: (e) => e is X)` | `on X catch (e)` |
| `.whenComplete(action)` | `finally { action }` |
| `f.then(onValue, onError: h)` | `try` лише навколо `await f`, не навколо продовження |

Кожен `then` повертає **новий** `Future`. Якщо колбек повернув `Future`, новий `Future`
«розпаковує» його (як у JS, де `then` ніколи не повертає `Promise<Promise<T>>`). Якщо колбек
кинув виняток, новий `Future` завершується з помилкою, і вона тече далі ланцюжком, оминаючи
всі `then`, до першого `catchError`.

Що обирати: **`async`/`await` за замовчуванням.** Код читається згори донизу, працюють звичайні `try`,
`for`, `if`, локальні змінні видно на всіх кроках. `then` доречний для коротких
перетворень (`fetch().then(parse)`), де `async`-обгортка була б шумом.

> ⚠️ **Нюанс.** `catchError` типізований: обробник `Future<int>` має повернути `int` (або
> `Future<int>`). Аналізатор це ловить:
>
> ```
> warning - A value of type 'String' can't be returned by the 'onError' handler because it must be assignable to 'FutureOr<int>'. - invalid_return_type_for_catch_error
> warning - This 'onError' handler must return a value assignable to 'int', but ends without returning a value. Try adding a return statement. - body_might_complete_normally_catch_error
> ```
>
> Якщо обійти аналізатор через `dynamic`, у рантаймі буде `Invalid argument(s) (onError): The
> error handler of Future.catchError must return a value of the future's type`. У JS
> `.catch(() => 'oops')` мовчки перетворює `Promise<number>` на `Promise<number | string>`.

> 🔁 **У JS:** `.then/.catch/.finally` ↔ `.then/.catchError/.whenComplete`. `Promise.all` ↔
> `Future.wait`, `Promise.race` ↔ `Future.any`, `new Promise(executor)` ↔ `Completer`.

## Де перехоплюється помилка

### Помилка всередині async-функції завжди асинхронна

```dart
Future<int> parse(String s) async => int.parse(s);
```

Навіть якщо `int.parse` кидає одразу, до будь-якого `await`, виняток не вилетить із виклику `parse('x')`:
`async`-функція перехоплює його і завершує повернений `Future` з помилкою. Тому `try` навколо
виклику без `await` нічого не перехопить.

### `return` без `await` всередині `try`

```dart
Future<int> parse(String s) async => int.parse(s);

Future<int> withoutAwait(String s) async {
  try {
    return parse(s);
  } on FormatException {
    return -1;
  }
}

Future<int> withAwait(String s) async {
  try {
    return await parse(s);
  } on FormatException {
    return -1;
  }
}

Future<void> main() async {
  print('withAwait: ${await withAwait('x')}');
  try {
    print('withoutAwait: ${await withoutAwait('x')}');
  } on FormatException catch (e) {
    print('escaped to the caller: ${e.message}');
  }
}
```

```
withAwait: -1
escaped to the caller: Invalid radix-10 number
```

`return parse(s)` повертає `Future` як є; `try` завершився успішно в той момент, коли
`Future` ще не впав. Помилка виходить за межі `try` і дістається тому, хто викликав. **Усередині `try` завжди
`return await`.**

Аналізатор Dart 3.14 ловить це сам, без налаштування лінтів:

```
warning - s3.dart:5:5 - Returning a 'Future' without 'await' inside a try block. Try adding an 'await'. - unawaited_return_in_try_block
```

Старі версії аналізатора цього не вміли, і в старому коді така помилка трапляється. Поза `try`
`return f;` і `return await f;` дають тому, хто викликав, той самий результат.

### Необроблена помилка

Якщо `Future` завершився з помилкою і в нього немає жодного підписника з обробником помилки, помилка
вважається **uncaught**: вона йде в обробник поточної `Zone`. За замовчуванням для консольної
програми це друк і завершення з кодом 255:

```dart
Future<int> fails() async => throw StateError('boom');

Future<void> main() async {
  final f = fails();
  await Future.delayed(Duration.zero);
  try {
    await f;
  } catch (e) {
    print('handled late: $e');
  }
}
```

```
Unhandled exception:
Bad state: boom
#0      fails (file:///.../s8.dart:1:31)
...
```

`try`/`await` з'явилися надто пізно: `fails()` впав раніше, ніж на нього підписалися, і помилку
вже було оголошено необробленою. **Підписуйся на `Future` одразу, в тому самому синхронному
шматку коду, де його отримав.**

> ⚠️ **Нюанс.** `then` без `onError` теж створює новий `Future`, у який переходить помилка.
> `completer.future.then(print)` на `Future`, що впав, дасть uncaught error з того `Future`, який
> повернув `then`, навіть якщо початковий «оброблено» підпискою.

### Zone — куди йдуть неперехоплені помилки

`Zone` — контекст виконання, який успадковують усі колбеки, заплановані всередині нього. У
кожної зони є обробник uncaught-помилок. `runZonedGuarded` створює зону з власним
обробником:

```dart
import 'dart:async';

Future<void> sendAnalytics() async => throw StateError('offline');

void main() {
  runZonedGuarded(
    () {
      sendAnalytics(); // nobody awaits it
      print('main body done');
    },
    (error, stack) => print('zone handler: $error'),
  );
}
```

```
main body done
zone handler: Bad state: offline
```

У Flutter застосунок не падає від uncaught-помилки: фреймворк передає її в
`PlatformDispatcher.instance.onError` (асинхронні помилки) і `FlutterError.onError` (помилки в
`build`, layout, обробниках фреймворку). Туди під'єднують Sentry/Crashlytics. Це страхувальна
сітка, а не спосіб обробки: користувач однаково побачить екран, який не дочекався
даних.

## Забуті Future: unawaited і лінти

Найчастіша асинхронна помилка в Dart — виклик `Future`-функції без `await`:

```dart
Future<void> save() async {}

Future<void> handler() async {
  save(); // forgot await: the handler goes on before save finishes, errors are lost
}
```

Два лінти (їх немає в `recommended`, вмикаються в `analysis_options.yaml`):

```yaml
linter:
  rules:
    - unawaited_futures
    - discarded_futures
```

```dart
import 'dart:async';

Future<void> save() async {}

void onTap() {
  save();
}

Future<void> handler() async {
  save();
  unawaited(save());
  await save();
}

void onTap2() {
  unawaited(save());
}
```

```
info - a.dart:6:3 - 'Future'-returning calls in a non-'async' function. Try either making the enclosing function 'async' and awaiting the expression or wrapping the expression in 'unawaited'. - discarded_futures
info - a.dart:10:3 - Missing an 'await' for the 'Future' computed by this expression. Try adding an 'await' or wrapping the expression with 'unawaited' (if it is a 'Future'). - unawaited_futures
```

- `unawaited_futures` — в `async`-функції `Future` обчислено й покинуто;
- `discarded_futures` — те саме у звичайній (не `async`) функції, наприклад в `onPressed` чи
  `initState`.

`unawaited(f)` з `dart:async` нічого не робить у рантаймі, це позначка «я знаю, що не чекаю». Вона
**не** ковтає помилки: якщо `f` впаде, це однаково uncaught error. Якщо помилку справді
треба викинути — `f.ignore()`.

> ⚠️ **Нюанс.** `unawaited` — для справжнього «запустив і забув» (аналітика, прогрівання кешу). Якщо
> результат чи помилка важливі, потрібен `await` або явна обробка: `unawaited(save().catchError(...))`.

## Послідовно чи паралельно

```dart
Future<int> fetchUser(int id) =>
    Future.delayed(const Duration(milliseconds: 100), () => id);

void main() async {
  final sw = Stopwatch()..start();
  final a = await fetchUser(1);
  final b = await fetchUser(2);
  print('sequential: ${[a, b]} in ${sw.elapsedMilliseconds ~/ 100 * 100}+ ms');

  sw.reset();
  final fa = fetchUser(1);
  final fb = fetchUser(2);
  final pair = [await fa, await fb];
  print('started together: $pair in ${sw.elapsedMilliseconds ~/ 100 * 100}+ ms');

  sw.reset();
  final all = await Future.wait([for (var id = 1; id <= 5; id++) fetchUser(id)]);
  print('Future.wait: $all in ${sw.elapsedMilliseconds ~/ 100 * 100}+ ms');

  sw.reset();
  final (user, count) = await (fetchUser(7), Future.value(42)).wait;
  print('record wait: $user $count in ${sw.elapsedMilliseconds ~/ 100 * 100}+ ms');
}
```

```
sequential: [1, 2] in 200+ ms
started together: [1, 2] in 100+ ms
Future.wait: [1, 2, 3, 4, 5] in 100+ ms
record wait: 7 42 in 100+ ms
```

Операція починається в момент **виклику** функції, а не в момент `await`. `await` лише чекає на
результат. Два `await` поспіль на викликах — два послідовні запити; два виклики, а потім два
`await` — паралельні.

- `Future.wait(list)` — `List<T>` результатів у порядку списку; всі `Future` одного типу.
- `(f1, f2, f3).wait` (Dart 3.0+) — запис із результатами різних типів, зручно з деструктуризацією.
  Старі туторіали цього не знають і пишуть `Future.wait<dynamic>` із приведенням типів.
- `[f1, f2].wait` — те саме, що `Future.wait`, але для `Iterable<Future<T>>` як extension.

> ⚠️ **Нюанс.** «Паралельно» тут означає «очікування перекриваються», а не «обчислення йдуть на
> різних ядрах». Поки чекаємо на мережу чи диск, потік вільний. Важкі обчислення у `Future.wait` однаково
> виконуються по черзі в одному потоці — для них потрібні ізоляти (урок 19).

### Помилки під час паралельного очікування

```dart
import 'dart:async';

Future<int> ok(int v) => Future.delayed(const Duration(milliseconds: 20), () => v);
Future<int> bad(String m) =>
    Future.delayed(const Duration(milliseconds: 10), () => throw StateError(m));

Future<void> main() async {
  try {
    await Future.wait([ok(1), bad('first'), bad('second')]);
  } catch (e) {
    print('Future.wait: $e');
  }

  try {
    await (ok(1), bad('only')).wait;
  } on ParallelWaitError<(int?, int?), (AsyncError?, AsyncError?)> catch (e) {
    print('values: ${e.values}');
    print('errors: ${e.errors.$1}, ${e.errors.$2?.error}');
  }

  print('any: ${await Future.any([ok(1), Future.value(2)])}');
}
```

```
Future.wait: Bad state: first
values: (1, null)
errors: null, Bad state: only
any: 2
```

- `Future.wait` за замовчуванням чекає на **всі** `Future`, а потім завершується **першою** помилкою;
  решта помилок губиться (але не стає uncaught). З `eagerError: true` він падає одразу на
  першій помилці, не чекаючи на решту. Інші операції при цьому не скасовуються — вони просто
  продовжують працювати без глядача.
- `.wait` на записі чи списку кидає `ParallelWaitError`, у якому є і успішні значення, і
  всі помилки (`AsyncError` — пара «помилка + стек»). Корисно, коли частковий результат щось
  означає.
- `Future.any` — результат першого `Future`, що завершився, хай то значення чи помилка.

### Обмежена паралельність

`Future.wait` на 1000 запитів відкриє 1000 з'єднань. Серверу це не сподобається. Звичайний
прийом — фіксована кількість «воркерів», кожен бере наступний елемент зі спільного лічильника.
Лічильник без блокувань безпечний, бо потік один і між `await` ніхто не перерве
`next++`. Це вправа 3.

## Timeout

```dart
import 'dart:async';

Future<int> slowQuery() => Future.delayed(const Duration(milliseconds: 50), () {
      print('slowQuery finished anyway');
      return 1;
    });

Future<void> main() async {
  try {
    await slowQuery().timeout(const Duration(milliseconds: 10));
  } on TimeoutException catch (e) {
    print('timeout: ${e.message}');
  }
  final fallback = await slowQuery().timeout(
    const Duration(milliseconds: 10),
    onTimeout: () => -1,
  );
  print('fallback: $fallback');
  await Future.delayed(const Duration(milliseconds: 100));
}
```

```
timeout: Future not completed
fallback: -1
slowQuery finished anyway
slowQuery finished anyway
```

`timeout` повертає **новий** `Future`, який завершиться або результатом початкового, або
`TimeoutException` (чи значенням `onTimeout`). Початкова операція при цьому не скасовується: обидва
`slowQuery` дійшли до кінця. У Dart у `Future` немає скасування; операції, які можна скасувати, мають власний API
(`StreamSubscription.cancel`, `HttpClient.close`, прапорець «скасовано», який перевіряє сама
операція).

> 🔁 **У JS:** те саме: `Promise.race([fetch(), timeout()])` не скасовує `fetch`, для цього
> потрібен `AbortController`. У Dart немає вбудованого аналога `AbortController`.

## Completer — Future, який завершуєш сам

`Completer<T>` — пара «`Future` назовні + методи, щоб завершити його зсередини». Це аналог
`new Promise((resolve, reject) => ...)`, тільки `resolve` і `reject` — методи об'єкта, і їх можна
передати куди завгодно.

```dart
import 'dart:async';

/// A callback API, like a browser `FileReader` or an old plugin.
void readConfig(void Function(String) onDone, void Function(Object) onError) {
  Timer(const Duration(milliseconds: 10), () => onDone('debug=true'));
}

Future<String> readConfigAsync() {
  final completer = Completer<String>();
  readConfig(completer.complete, completer.completeError);
  return completer.future;
}

Future<void> main() async {
  print(await readConfigAsync());
  final c = Completer<int>();
  print('isCompleted: ${c.isCompleted}');
  c.complete(1);
  try {
    c.complete(2);
  } on StateError catch (e) {
    print('second complete: ${e.message}');
  }
}
```

```
debug=true
isCompleted: false
second complete: Future already completed
```

Застосування: обгортка callback-API, «очікування події» (перший кадр, відповідь із порту ізолята, урок
19), координація (вправа 4 уроку 16).

> ⚠️ **Нюанс.** На відміну від JS, де повторний `resolve` мовчки ігнорується, повторний `complete`
> кидає `StateError`. Якщо джерело може викликати колбек двічі, перевіряй `isCompleted`.

> ⚠️ **Нюанс.** Якщо `Completer` ніколи не завершать, його `Future` чекатиме вічно, і `await`
> на ньому теж. Витоки функцій, що «вічно чекають», не видно в жодних логах. Для зовнішніх джерел
> додавай `timeout`.

## Як це влаштовано всередині

- **`Future`** — об'єкт зі станом і списком слухачів. `then` додає слухача і
  повертає новий `Future`; коли початковий завершується, слухачі викликаються мікрозадачею
  (урок 16). Якщо під час завершення з помилкою немає жодного слухача, `Future` повідомляє про помилку
  зону як uncaught. Перевірка відбувається в тій самій мікрозадачі, де `Future` завершився, тому
  підписатися «потім» уже пізно.
- **`async`-функція** компілюється у скінченний автомат. Під час виклику створюється внутрішній
  `Completer`, тіло виконується до першого `await`, і тому, хто викликав, повертається
  `completer.future`. `return v` — це `completer.complete(v)`, необроблений виняток — це
  `completer.completeError(e, st)`. Тому `async`-функція не може кинути синхронно.
- **`await e`**: якщо `e` — `Future`, реєструє продовження через його `then`; якщо ні —
  обгортає в завершений `Future`. Локальні змінні переживають паузу, бо лежать в
  об'єкті автомата, а не на стеку.
- **Стек викликів** після `await` губиться: продовження викликається з event loop, а не з
  функції, що викликала. Dart VM склеює «асинхронний» стек за ланцюжком функцій, що чекають; у
  трасах це рядки `<asynchronous suspension>`.
- **Zone** — «контекст», який запам'ятовується під час планування кожного колбека (мікрозадача,
  таймер, `then`) і відновлюється під час його виклику. Через зони працюють uncaught-обробник,
  `package:test` (ловить помилки всередині тесту) і `fake_async` (підміняє таймери).

## Типові помилки

**1. `void` замість `Future<void>`.**

```dart
void save() async {
  throw StateError('save failed');
}

void main() {
  try {
    save();
  } catch (e) {
    print('caught: $e');
  }
  print('main done');
}
```

```
main done
Unhandled exception:
Bad state: save failed
```

`try` не допоміг: `save` повернула `void`, дочекатися її не можна. Пиши `Future<void> save() async`, а в
коді, що викликає, — `await save()`. Виняток — обробники, які фреймворк оголосив як
`void Function()` (`onPressed`); там помилки обробляй усередині сам.

**2. Забутий `await`.** Функція «успішно» завершилася, а збереження ще триває; помилка збереження
стає uncaught. Увімкни `unawaited_futures` і `discarded_futures`.

**3. `return` без `await` всередині `try`** — помилка проходить повз `catch` (приклад вище).
Аналізатор попереджає: `unawaited_return_in_try_block`. Не глуши це попередження.

**4. Випадкова послідовність.**

```dart
for (final id in ids) {
  users.add(await api.fetchUser(id)); // N requests, one after another
}
```

Якщо запити незалежні — `await Future.wait([for (final id in ids) api.fetchUser(id)])` (або з
обмеженням паралельності). Якщо залежні (наступному потрібен результат попереднього) —
послідовність правильна, і це варто сказати коментарем.

**5. Підписка «потім».** `final f = load(); await somethingElse(); await f;` — якщо `load` впаде,
поки чекаємо на `somethingElse`, це uncaught error. Починай чекати одразу або використовуй
`Future.wait`/`.wait`.

**6. Повторний `complete`** — `Bad state: Future already completed`. Перевіряй `isCompleted`, якщо
джерело ненадійне.

**7. Очікування, що `timeout` скасує роботу.** Не скасує. Якщо операцію треба перервати, вона
має сама підтримувати скасування.

## Контрольні запитання

1. Чому у `Future` немає властивості `isCompleted` чи `value`, а в `Completer` `isCompleted` є?
2. Що виведе програма і як вона завершиться?
   ```dart
   Future<int> parse(String s) async => int.parse(s);

   void main() async {
     try {
       parse('x');
     } catch (e) {
       print('never');
     }
     print('after try');
   }
   ```
3. Знайди помилку й виправ:
   ```dart
   Future<User?> loadUser(int id) async {
     try {
       return api.fetchUser(id);
     } on HttpException {
       return null;
     }
   }
   ```
4. Чим `void f() async` відрізняється від `Future<void> f() async` для коду, що викликає? Коли перше
   допустиме?
5. Перепиши на `async`/`await`:
   `load().then(parse).then(save).catchError((Object e) => log(e)).whenComplete(close);`
   (усі функції повертають `Future` або значення відповідних типів).
6. Скільки приблизно триватиме код і чому?
   ```dart
   final a = fetch(1); // each fetch takes 100 ms
   final b = await fetch(2);
   final c = await a;
   ```
7. Чим `Future.wait([...])` відрізняється від `(f1, f2).wait` у разі помилки? Коли потрібен другий?
8. Чому `unawaited(f)` не рятує від uncaught error, якщо `f` впаде? Що рятує?
9. Який лінт спрацює на `save();` всередині `onPressed: () { save(); }`, а який — всередині
   `Future<void> submit() async { save(); }`?
10. Сервер відповідає за 5 секунд, ти написав `await request().timeout(Duration(seconds: 1))`. Що
    відбувається із запитом після `TimeoutException`?
11. Що виведе програма?
    ```dart
    Future<int> fails() async => throw StateError('boom');

    void main() async {
      final v = await fails()
          .then((v) => v * 2)
          .catchError((Object e) => -1, test: (e) => e is StateError)
          .whenComplete(() => print('done'));
      print(v);
    }
    ```
12. Як перетворити API з колбеками `onSuccess`/`onError` на `Future`? Що зробити, якщо API може
    викликати колбек двічі або не викликати зовсім?
13. Чому лічильник `next++`, спільний для кількох «воркерів» в обмеженій паралельності, не
    треба захищати блокуванням?
14. У Flutter-застосунку `Future` впав, і його ніхто не обробив. Куди потрапить помилка і чому
    застосунок не закрився?

## Вправи

Файли: `exercises/lib/lesson_17/`. Запуск усіх: `dart test test/lesson_17_test.dart`.

### Вправа 1 ★ Передбач, хто перехопить помилку

`predict_errors.dart`, функція `predictErrors()`. `scenarioErrors()` у тому самому файлі (не змінюй її)
проганяє п'ять історій з помилками: `then` + `catchError`, `whenComplete` + `try`, `catchError`
з `test`, `return` без `await` і `then` з `onError`. Поверни список міток в очікуваному порядку.

```
dart test test/lesson_17_test.dart --name "exercise 1"
```

Підказка: таблиця відповідності ланцюжка і `try`; розділ «`return` без `await` всередині `try`».

### Вправа 2 ★★ Callback-API у Future

`callbacks.dart`, функція `readAsFuture`. `LegacyReader` викликає `onSuccess` або `onError`.
Треба повернути `Future<String>`, причому:

- помилка з `onError` або виняток, кинутий самим `read`, — це `Future`, що впав, а не
  синхронний виняток;
- якщо рідер викликав колбек повторно, другий виклик ігнорується;
- якщо задано `timeout` і колбек не прийшов, — `TimeoutException`.

```
dart test test/lesson_17_test.dart --name "exercise 2"
```

Підказка: `Completer`, його `isCompleted` і метод `Future.timeout`. Для синхронного винятку
згадай, що `async`-функція не кидає синхронно.

### Вправа 3 ★★★ Обмежена паралельність

`concurrent.dart`, функція `mapConcurrent`. Запускає асинхронне завдання для кожного елемента, але
одночасно виконується не більше `concurrency` завдань; наступне стартує, щойно
звільнилося місце. Результати в порядку елементів. Перша помилка — `Future`, що впав, нові завдання
після неї не запускаються. `concurrency < 1` — `ArgumentError`.

```
dart test test/lesson_17_test.dart --name "exercise 3"
```

Підказка: розділ «Обмежена паралельність». Не треба рахувати «хвилями» по `concurrency`
штук: хвиля чекає на найповільніше завдання, а тест перевіряє, що місце займається одразу.

### Вправа 4 ★★★ Спроєктуй AsyncLoader

`loader.dart`, клас `AsyncLoader<T>`: ліниве завантаження «один раз», яке безпечно викликати
звідки завгодно. Це відповідь на типову помилку 4 уроку 16 (два обробники одночасно почали одне й
те саме завантаження). Контракт у doc-коментарі:

- одночасні `get()` поділяють одне завантаження;
- після успіху `get()` віддає значення без нового завантаження;
- помилка не кешується: всі, хто на неї чекав, її отримують, наступний `get()` завантажує заново;
- `invalidate()` скидає кеш; результат завантаження, розпочатого до `invalidate()`, отримають ті, хто
  на нього чекав, але в кеш він не потрапить.

```
dart test test/lesson_17_test.dart --name "exercise 4"
```

Підказка: зберігай `Future` завантаження, а не лише значення. Для останнього пункту подумай, як
відрізнити «своє» завантаження від застарілого (номер покоління).

## Далі

- [Asynchronous programming: futures, async, await](https://dart.dev/libraries/async/async-await)
- [Futures and error handling](https://dart.dev/libraries/async/futures-error-handling)
- [`Future`](https://api.dart.dev/dart-async/Future-class.html),
  [`Completer`](https://api.dart.dev/dart-async/Completer-class.html),
  [`FutureRecord2.wait`](https://api.dart.dev/dart-async/FutureRecord2/wait.html)
- [Linter rules: unawaited_futures](https://dart.dev/tools/linter-rules/unawaited_futures)

Перед наступним уроком переконайся, що:

- [ ] перекладаєш ланцюжок `then`/`catchError`/`whenComplete` у `try`/`catch`/`finally` і назад;
- [ ] знаєш, чому `return await` всередині `try` обов'язковий;
- [ ] бачиш у коді випадково послідовні `await`;
- [ ] умієш обгорнути callback-API в `Completer` і не завершити його двічі;
- [ ] увімкнув у своєму проєкті `unawaited_futures` і `discarded_futures`.
