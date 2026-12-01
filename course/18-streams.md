# 18. Streams

> **Після уроку ти зможеш:**
> - вибрати між single-subscription і broadcast stream і пояснити, чим вони відрізняються;
> - підписуватися через `listen` і `await for`, ставити підписку на паузу та скасовувати її;
> - писати генератори `async*` і збирати потоки зі `StreamController`, не забуваючи його закрити;
> - будувати ланцюжки `map`/`where`/`expand`/`asyncMap` і розуміти, куди йдуть помилки;
> - пояснити, чому нескасована підписка — це витік, і де її скасовувати у Flutter.
>
> **Треба знати:** event loop (урок 16), `Future` і `async`/`await` (урок 17).

## Навіщо це

`Future` — одне значення колись. `Stream<T>` — **послідовність** значень у часі:
події натискань, чанки файлу, повідомлення websocket, зміни запису в базі, тіки таймера. Потік
може закінчитися (`done`), може надіслати помилку, а може не закінчитися ніколи.

У Vue ти зустрічав це в трьох виглядах:

- `addEventListener` / `EventEmitter` (Node) / `mitt` — «гарячі» події: хто підписаний, той
  отримав, хто підписався пізніше, той пропустив;
- RxJS `Observable` — «холодний» потік, який починає роботу під час підписки і який можна
  перетворювати операторами `map`, `filter`, `switchMap`;
- `watch(source, cb)` — повертає функцію зупинки, яку треба викликати в `onUnmounted`.

`Stream` у Dart об'єднує все це в одному типі стандартної бібліотеки. У PHP аналогів майже немає:
генератори (`yield`) — синхронний аналог `Iterable`, а «потік подій» з'являється тільки в
ReactPHP.

У Flutter потоки всюди: `StreamBuilder`, `Stream` від Firebase/Supabase, `WebSocketChannel.stream`, `Stream` з `dart:io` для файлів і процесів. І
головна помилка новачка у Flutter — підписатися в `initState` і не скасувати підписку в `dispose`.

## Iterable і Stream

| | Синхронно | Асинхронно |
|---|-----------|------------|
| одне значення | `T` | `Future<T>` |
| багато значень | `Iterable<T>` (`sync*`, `for`) | `Stream<T>` (`async*`, `await for`) |

Stream — це «асинхронний Iterable». Але є принципова різниця: `Iterable` **тягнуть**
(споживач викликає `moveNext`, коли хоче), а `Stream` **штовхає** (джерело віддає події,
коли вони з'явилися). Тому в підписки є `pause`: споживач не керує темпом безпосередньо, а
може лише попросити джерело зачекати.

## Підписка: listen і StreamSubscription

```dart
import 'dart:async';

Future<void> main() async {
  final controller = StreamController<int>(
    onListen: () => print('onListen'),
    onPause: () => print('onPause'),
    onResume: () => print('onResume'),
    onCancel: () => print('onCancel'),
  );
  controller.add(1);
  controller.add(2);
  print('added before listen');
  final sub = controller.stream.listen((v) => print('got $v'));
  await Future(() {});
  sub.pause();
  controller.add(3);
  print('added while paused');
  await Future(() {});
  sub.resume();
  await Future(() {});
  await sub.cancel();
  print('isClosed=${controller.isClosed} hasListener=${controller.hasListener}');
  await controller.close();
  try {
    controller.add(5);
  } on StateError catch (e) {
    print('add after close: ${e.message}');
  }
}
```

```
added before listen
onListen
got 1
got 2
onPause
added while paused
got 3
onResume
onCancel
isClosed=false hasListener=false
add after close: Cannot add event after closing
```

- `listen(onData, {onError, onDone, cancelOnError})` повертає `StreamSubscription<T>`. Це
  «ручка» підписки: `pause()`, `resume()`, `cancel()`, `onData(...)` (замінити обробник),
  `asFuture()` (чекати на `done`).
- Single-subscription controller **буферизує** події, доки немає слухача (1 і 2 прийшли після
  `listen`) і доки підписка на паузі (3 прийшло після `resume`). Буфер віддається під час `resume`
  раніше, ніж викликається `onResume`.
- `cancel()` повертає `Future`: скасування може вимагати асинхронного прибирання (закрити файл,
  сокет). На нього варто чекати, якщо далі йде код, який залежить від звільнення ресурсу.
- Скасування підписки не закриває контролер: закриває тільки його власник (`close()`).

> ⚠️ **Нюанс.** Звичайний `StreamController` доставляє події асинхронно: `add` кладе подію в
> microtask queue, а обробник викликається пізніше.
>
> ```dart
> import 'dart:async';
>
> void main() {
>   final c = StreamController<int>();
>   c.stream.listen((v) => print('async controller got $v'));
>   c.add(1);
>   print('after add (async)');
>   final s = StreamController<int>(sync: true);
>   s.stream.listen((v) => print('sync controller got $v'));
>   s.add(1);
>   print('after add (sync)');
> }
> ```
>
> ```
> after add (async)
> sync controller got 1
> after add (sync)
> async controller got 1
> ```
>
> `sync: true` викликає слухача просто всередині `add`. Це швидше, але слухач виконується
> посеред коду, який викликав `add`, — ті самі проблеми, що й з «іноді синхронним» колбеком з
> уроку 16. Використовуй `sync: true` лише тоді, коли `add` викликається в самому кінці обробки
> події (так написані трансформери потоків).

## Single-subscription і broadcast

**Single-subscription** (за замовчуванням): рівно один слухач за все життя. Повторний `listen`:

```
Bad state: Stream has already been listened to.
```

Такий потік — «одна послідовність даних»: вміст файлу, відповідь HTTP, результат
запиту. Другий слухач не мав би сенсу: половина чанків файлу пішла б одному, половина
іншому. Натомість потік буферизує події до підписки й підтримує паузу: файл не читається швидше,
ніж споживач устигає.

**Broadcast**: скільки завгодно слухачів, кожен отримує події, що прийшли **після** його
підписки; без слухачів події губляться; пауза одного слухача не гальмує джерело.

```dart
import 'dart:async';

Future<void> main() async {
  final controller = StreamController<String>.broadcast();
  controller.stream.listen((e) => print('A got $e'));
  controller.add('one');
  await Future(() {});
  controller.stream.listen((e) => print('B got $e'));
  controller.add('two');
  await controller.close();
  print('closed');
}
```

```
A got one
A got two
B got two
closed
```

Це події «як вони є»: натискання, сповіщення, зміни стану.

`stream.isBroadcast` каже, який перед тобою потік. Single-subscription можна перетворити на
broadcast через `asBroadcastStream()`:

```dart
import 'dart:async';

Future<void> main() async {
  final controller = StreamController<int>();
  final stream = controller.stream.asBroadcastStream();
  stream.listen((v) => print('first $v'));
  stream.listen((v) => print('second $v'));
  controller.add(1);
  await controller.close();
  final single = Stream.value(1);
  print('isBroadcast: ${single.isBroadcast} ${stream.isBroadcast}');
}
```

```
first 1
second 1
isBroadcast: false true
```

> 🔁 **У JS:** single-subscription схожий на «холодний» RxJS `Observable` (робота починається під час
> підписки), але в RxJS кожен підписник холодного `Observable` запускає свою копію роботи, а в
> Dart другий підписник просто заборонений. Broadcast схожий на `Subject` або `EventEmitter`: усі
> слухачі отримують ту саму подію, ті, хто запізнився, її не бачать. `BehaviorSubject` (новий
> підписник одразу отримує останнє значення) у стандартній бібліотеці немає — його ти напишеш у
> вправі 4.

> ⚠️ **Нюанс.** У Flutter `StreamBuilder` підписується на потік за кожної зміни `stream`. Якщо
> передати йому `controller.stream` single-subscription потоку, а віджет перебудується з новим
> `StreamBuilder` (або потік знадобиться двом віджетам), буде `Bad state: Stream has already been
> listened to.` Віддавай назовні broadcast-потік або створюй потік один раз у `State`, а не в
> `build`.

## await for

`await for` — цикл по `Stream` усередині `async`-функції. Він підписується, отримує події по
одній (поки тіло циклу виконується, підписка на паузі), а `break`, `return` або виняток
**скасовують підписку**.

```dart
import 'dart:async';

Stream<int> count(int n) async* {
  print('generator started');
  try {
    for (var i = 1; i <= n; i++) {
      print('yield $i');
      yield i;
    }
  } finally {
    print('generator finally');
  }
}

Future<void> main() async {
  final s = count(3);
  print('stream created');
  await for (final v in s) {
    print('got $v');
    if (v == 2) break;
  }
  print('loop done');
  try {
    s.listen(print);
  } on StateError catch (e) {
    print('second listen: ${e.message}');
  }
}
```

```
stream created
generator started
yield 1
got 1
yield 2
got 2
generator finally
loop done
second listen: Stream has already been listened to.
```

Тут видно одразу кілька правил:

- генератор **лінивий**: виклик `count(3)` нічого не виконав, тіло стартувало лише під час підписки;
- джерело і споживач чергуються: `yield 1`, `got 1`, `yield 2`, `got 2`;
- `break` скасував підписку, і генератор зупинився на `yield`, виконавши `finally`; `yield 3` не
  сталося;
- потік, на який одного разу підписалися, повторно не слухається.

`await for` підходить, коли події обробляються по порядку і цикл має закінчитися (потік
скінченний або є `break`). Для нескінченних потоків в UI (натискання, зміни) зазвичай потрібен
`listen` зі збереженою підпискою: `await for` по нескінченному потоку «підвісить» функцію назавжди.

> ⚠️ **Нюанс.** `await for` не можна використовувати у звичайній функції: тільки в `async`. А ще він
> працює з одним потоком за раз; щоб слухати два потоки одночасно, потрібен `listen` (або
> два незалежні `async`-цикли).

## Генератори async* і yield*

`async*`-функція повертає `Stream<T>`. `yield v` надсилає подію, `yield* stream` надсилає
всі події іншого потоку, `return` (або кінець тіла) закриває потік, виняток надсилається
як подія-помилка і теж закриває потік.

```dart
import 'dart:async';

Stream<int> inner(int base) async* {
  yield base;
  yield base + 1;
}

Stream<int> outer() async* {
  yield 0;
  yield* inner(10);
  yield* Stream.fromIterable([20, 21]);
}

Future<void> main() async {
  print(await outer().toList());
  final ticks = Stream.periodic(const Duration(milliseconds: 10), (i) => i).take(3);
  await for (final t in ticks) {
    print('tick $t');
  }
  final first = await Stream.fromIterable(['a', 'b']).first;
  print('first: $first');
}
```

```
[0, 10, 11, 20, 21]
tick 0
tick 1
tick 2
first: a
```

Генератор сам поважає паузу і скасування: на кожному `yield` він перевіряє, чи не на паузі підписка (і
чекає на `resume`), чи не скасована вона (і тоді виходить, виконавши `finally`). Тому `async*` —
бажаний спосіб написати потік: ти пишеш звичайний цикл, а протокол підписки
дотримується автоматично.

Усередині `async*` можна `await` і `await for`. Типовий «оператор» над потоком:

```dart
Stream<T> everyOther<T>(Stream<T> source) async* {
  var keep = true;
  await for (final value in source) {
    if (keep) yield value;
    keep = !keep;
  }
}
```

> ⚠️ **Нюанс.** `async*` створює single-subscription потік. Кожен виклик функції — новий потік з
> новим запуском тіла. Це як холодний `Observable`: два виклики `count(3)` порахують двічі.

> 🔁 **У PHP:** `function gen() { yield 1; yield 2; }` — це `sync*` у Dart (`Iterable`), а не
> `async*`. У JS `async function*` і `for await (... of ...)` — прямі аналоги `async*` і
> `await for`.

## StreamController

Коли події надходять «ззовні» (колбек плагіна, сокет, твій власний об'єкт стану),
генератор не підходить — потрібен `StreamController<T>`:

- `controller.stream` — потік, який віддаєш назовні;
- `add(v)`, `addError(e)`, `addStream(s)` — надіслати події;
- `close()` — закрити потік (слухачі отримають `done`); повертає `Future`, який завершиться,
  коли `done` доставлено;
- `onListen`, `onPause`, `onResume`, `onCancel` — колбеки, щоб починати й припиняти роботу
  саме тоді, коли є слухач (підписатися на джерело в `onListen`, відписатися в
  `onCancel`);
- `hasListener`, `isClosed`, `isPaused`.

Правила володіння:

1. Хто створив контролер, той його і закриває — зазвичай у своєму `dispose()`/`close()`.
2. Назовні віддається тільки `stream`, а не сам контролер: інакше будь-хто зможе викликати `add` і `close`.
3. Після `close()` будь-який `add` — це `Bad state: Cannot add event after closing`. Якщо події можуть
   прийти після закриття (асинхронний колбек), перевіряй `isClosed`.

> ⚠️ **Нюанс.** Незакритий контролер — це не завжди витік пам'яті (збирач сміття прибере його
> разом зі слухачами, якщо на них немає посилань), але це завжди «вічний» потік: `await for` по ньому
> ніколи не закінчиться, а `stream.toList()` ніколи не поверне результат.

## Перетворення

У `Stream` є майже ті самі методи, що й в `Iterable`, і кожен повертає новий потік:

```dart
Future<void> main() async {
  final s = Stream.fromIterable([1, 2, 3, 4, 5])
      .where((n) => n.isOdd)
      .map((n) => n * 10)
      .expand((n) => [n, n + 1])
      .asyncMap((n) => Future.delayed(const Duration(milliseconds: 1), () => 'v$n'));
  print(await s.toList());
}
```

```
[v10, v11, v30, v31, v50, v51]
```

| Метод | Що робить |
|-------|------------|
| `map`, `where`, `expand` | як в `Iterable` |
| `asyncMap(f)` | `f` повертає `Future`; наступна подія обробляється після завершення попередньої, порядок зберігається |
| `asyncExpand(f)` | `f` повертає `Stream`; його події вставляються по черзі |
| `take(n)`, `skip(n)`, `takeWhile`, `skipWhile` | обмеження; `take` скасовує підписку на джерело, отримавши `n` подій |
| `distinct()` | пропускає повтори поспіль |
| `handleError(f)` | ловить події-помилки, не пропускаючи їх далі |
| `timeout(d)` | помилка, якщо між подіями минає більше `d` |
| `transform(t)` | застосувати `StreamTransformer` (декодери `dart:convert`) |
| `first`, `last`, `single`, `toList()`, `length`, `fold`, `forEach` | перетворюють потік на `Future` |

`transform` із декодерами — основний спосіб читати текст із байтів:

```dart
import 'dart:convert';

Future<void> main() async {
  final bytes = Stream<List<int>>.fromIterable([
    utf8.encode('first li'),
    utf8.encode('ne\nсекунда\nthi'),
    utf8.encode('rd'),
  ]);
  final lines = bytes.transform(utf8.decoder).transform(const LineSplitter());
  await for (final line in lines) {
    print('line: $line');
  }
}
```

```
line: first line
line: секунда
line: third
```

Чанки ріжуть рядки й навіть багатобайтові символи будь-де; декодер і `LineSplitter` збирають їх
назад. Так читається `File(path).openRead()` або `stdin`.

> ⚠️ **Нюанс.** Без `Stream<List<int>>` цей приклад не скомпілюється: `utf8.encode`
> повертає `Uint8List`, потік виводиться як `Stream<Uint8List>`, а `utf8.decoder` — це
> `StreamTransformer<List<int>, String>`:
>
> ```
> Error: The argument type 'Utf8Decoder' can't be assigned to the parameter type 'StreamTransformer<Uint8List, dynamic>'.
> ```
>
> Дженерики в Dart коваріантні, але параметр `transform` залежить від `T` потоку, і
> `StreamTransformer<List<int>, ...>` не є `StreamTransformer<Uint8List, ...>`.
> `File.openRead()` уже повертає `Stream<List<int>>`.

> ⚠️ **Нюанс.** У стандартній бібліотеці немає `debounce`, `switchMap`, `combineLatest`. Їх дають
> пакети `stream_transform` (від команди Dart) і `rxdart`. Не тягни `rxdart` заради одного оператора:
> часто вистачає `async*` на десять рядків.

## Помилки в потоках

Помилка в потоці — це **подія**, а не кінець потоку. Що з нею буде, вирішує споживач:

```dart
Future<void> main() async {
  final parsed = Stream.fromIterable(['1', '2', 'x', '4']).map(int.parse);
  parsed.listen(
    (v) => print('value $v'),
    onError: (Object e) => print('error ${e.runtimeType}'),
    onDone: () => print('done'),
  );
  await Future.delayed(const Duration(milliseconds: 10));

  try {
    await for (final v in Stream.fromIterable(['1', '2', 'x', '4']).map(int.parse)) {
      print('loop value $v');
    }
  } on FormatException catch (e) {
    print('await for threw: ${e.message}');
  }

  final skipped = await Stream.fromIterable(['1', 'x', '3'])
      .map(int.parse)
      .handleError((Object e) => print('handled ${e.runtimeType}'))
      .toList();
  print(skipped);
}
```

```
value 1
value 2
error FormatException
value 4
done
loop value 1
loop value 2
await for threw: Invalid radix-10 number
handled FormatException
[1, 3]
```

- `listen` з `onError` отримує помилку і **далі** отримує події (`value 4`). З
  `cancelOnError: true` підписка скасується на першій помилці.
- `listen` без `onError` надсилає помилку в зону як uncaught — те саме, що `Future`, який упав, без
  обробника.
- `await for` кидає помилку як виняток, цикл переривається, підписка скасовується.
- `handleError` перетворює помилки на «нічого» (можна з фільтром `test:`).
- Виняток у колбеку `map`/`where` стає подією-помилкою цього потоку.

## Чому підписку треба скасовувати

Підписка тримає обидві сторони: джерело зберігає посилання на слухача, а слухач (замикання)
тримає все, що захопив, — у Flutter це `State` віджета з усім його піддеревом.

```dart
import 'dart:async';

void main() {
  final sub = Stream.periodic(const Duration(milliseconds: 100), (i) => i)
      .listen((i) => print('tick $i'));
  Future.delayed(const Duration(milliseconds: 350), () {
    sub.cancel();
    print('cancelled');
  });
}
```

```
tick 0
tick 1
tick 2
cancelled
```

Без `cancel` програма друкувала б тіки вічно й ніколи не завершилася: активний таймер усередині
`Stream.periodic` тримає ізолят живим (урок 16).

Наслідки нескасованої підписки у Flutter:

- віджет зник з екрана, а обробник і далі викликається та робить `setState` на
  розмонтованому `State` (`setState() called after dispose()`);
- `State`, його контролери й усе піддерево не збираються збирачем сміття, доки живе джерело
  (а глобальний сервіс або Firebase-потік живе весь час роботи застосунку);
- джерело продовжує роботу (websocket, геолокація, слухач бази) і витрачає батарею.

Правило: **кожен `listen` має пару `cancel`**, і обидва рядки видно поруч: `listen` в
`initState` — `cancel` у `dispose`; `listen` у конструкторі сервісу — `cancel` у його `dispose()`.
`await for` і `first`/`toList` скасовують підписку самі, коли закінчуються.

> 🔁 **У Vue:** те саме правило: `const stop = watch(...)` і `onUnmounted(stop)`;
> `addEventListener` і `removeEventListener`. У Vue `watch` усередині `setup` зупиняється сам під час
> розмонтування; у Flutter такої магії немає, `StreamBuilder` — єдиний, хто скасовує підписку за
> тебе.

## Як це влаштовано всередині

- **`Stream`** — абстрактний клас з одним головним методом `listen`. Усі оператори (`map`, `where`)
  — це потоки-обгортки: під час `listen` вони підписуються на джерело й передають події далі,
  перетворюючи їх. Підписка на ланцюжок `a.map(f).where(g)` створює ланцюжок підписок, а `cancel` на
  останній скасовує їх усі аж до джерела.
- **Single-subscription controller** зберігає стан: «немає слухача (буфер подій)»,
  «є слухач», «скасовано», «закрито». Пауза — лічильник: кожен `pause` збільшує його, `resume`
  зменшує; події накопичуються в буфері, доки лічильник більший за нуль. `onPause`/`onResume` дають
  джерелу шанс перестати виробляти (файл перестає читатися з диска).
- **Broadcast controller** зберігає список підписок і під час `add` роздає подію всім. Буфера й паузи
  на рівні джерела немає: підписка на паузі буферизує сама.
- **Доставка подій** у звичайного контролера йде мікрозадачами; тому подія, додана в
  обробнику іншої події, обробиться пізніше, а не рекурсивно.
- **`async*`** компілюється в автомат, схожий на `async`, плюс контролер. `yield v` = `add(v)` +
  перевірка паузи/скасування; якщо підписка на паузі, генератор призупиняється до `resume`; якщо
  скасована — вихід із тіла з виконанням `finally`.
- **`await for`** — синтаксичний цукор над `StreamIterator`: підписка, `moveNext()` ставить на паузу між
  подіями, вихід із циклу викликає `cancel()`.

## Типові помилки

**1. Повторний `listen` на single-subscription потоці** — `Bad state: Stream has already been
listened to.` Частий випадок — `StreamBuilder` з потоком, створеним у `build` або спільним для
кількох віджетів. Зроби потік broadcast або створи його один раз.

**2. Очікування подій, що прийшли до підписки, на broadcast-потоці.** Broadcast не буферизує:
подія без слухачів втрачена (`'lost'` у вправі 1). Якщо потрібен «останній відомий»
результат — зберігай його окремо й віддавай новому слухачеві (вправа 4).

**3. `listen` без пари `cancel`.**

```dart
@override
void initState() {
  super.initState();
  service.changes.listen((v) => setState(() => value = v));
}
```

Витік `State` і `setState() called after dispose()`. Збережи підписку в поле і скасуй її в
`dispose()`.

**4. Незакритий контролер.** `await for` по його потоку і `toList()` ніколи не завершаться.

**5. `add` після `close`** — `Bad state: Cannot add event after closing`. Зазвичай це асинхронний
колбек, що прийшов після `dispose`. Перевіряй `isClosed` або скасовуй джерело раніше, ніж
закриваєш контролер.

**6. `await for` по нескінченному потоку** у функції, після якого є код: код після циклу не
виконається ніколи.

**7. Помилка без обробника в `listen`.** Без `onError` помилка потоку — uncaught error.

## Контрольні запитання

1. Чим `Stream` відрізняється від `Iterable` з погляду того, хто керує темпом? Навіщо через це
   потрібен `pause`?
2. Чому файл читається single-subscription потоком, а натискання кнопки — broadcast?
3. Що виведе програма?
   ```dart
   import 'dart:async';

   Future<void> main() async {
     final c = StreamController<int>.broadcast();
     c.add(1);
     c.stream.listen(print);
     c.add(2);
     await c.close();
   }
   ```
4. Генератор `async*` викликано, але на потік ніхто не підписався. Чи виконається хоч один рядок його
   тіла? Чому так спроєктовано?
5. Що відбувається з генератором `async*`, коли цикл `await for` по ньому робить `break`? Чи виконається
   його `finally`?
6. Слухач підписаний через `listen(onData)` без `onError`, потік надіслав помилку. Що буде? А якщо
   `onError` є — чи отримає слухач наступні події?
7. Чим відрізняються `map` і `asyncMap`? У якому порядку вийдуть результати `asyncMap`, якщо перша
   подія обробляється довше за другу?
8. Знайди помилку:
   ```dart
   class Counter {
     final _controller = StreamController<int>();
     Stream<int> get changes => _controller.stream;
     int _value = 0;
     void increment() => _controller.add(++_value);
   }
   ```
   Сервіс використовують два віджети, обидва підписуються на `changes`. Які дві проблеми тут є?
9. Чому `StreamController(sync: true)` небезпечний у звичайному коді?
10. Чому `cancel()` повертає `Future`?
11. Як порівняти Dart `Stream` з RxJS `Observable` і Node `EventEmitter`? Що в Dart є аналогом
    `BehaviorSubject`?
12. У Flutter `State` підписався на потік сервісу в `initState`, а `dispose` не написано. Перелічи
    наслідки.
13. Як прочитати текстовий файл порядково, не завантажуючи його цілком? Які перетворення потрібні і
    чому недостатньо `utf8.decode` на кожному чанку?

## Вправи

Файли: `exercises/lib/lesson_18/`. Запуск усіх: `dart test test/lesson_18_test.dart`.

### Вправа 1 ★ Передбач порядок: генератор, broadcast і скасування

`predict_stream.dart`, функція `predictStream()`. `scenarioStream()` (не змінюй) створює
генератор і broadcast-контролер, пише події до і після підписки, перериває `await for`
через `break`. Поверни мітки в очікуваному порядку.

```
dart test test/lesson_18_test.dart --name "exercise 1"
```

Підказка: генератор лінивий; broadcast не буферизує; події звичайного контролера доставляються
мікрозадачами; `break` скасовує підписку.

### Вправа 2 ★ Узяти до умови й відписатися

`take_until.dart`, функція `takeUntil`. Збирає події потоку в список до першої, для
якої `isLast` поверне `true` (вона входить у результат), і **скасовує підписку** — потік може
бути нескінченним. Якщо потік закінчився раніше — повертає все, що було. Помилка потоку —
`Future`, що впав.

```
dart test test/lesson_18_test.dart --name "exercise 2"
```

Підказка: розділ «await for». Тест перевіряє, що в джерела викликався `onCancel`.

### Вправа 3 ★★ Генератор пачок

`chunked.dart`, функція `chunked`. Групує події в списки по `size`; останній список може
бути коротшим; порожніх списків не буває. Помилка джерела проходить далі. Функція має бути
лінивою і скасовуватися разом із підпискою.

```
dart test test/lesson_18_test.dart --name "exercise 3"
```

Підказка: `async*` + `await for` + `yield`; що робити із залишком після кінця циклу?

### Вправа 4 ★★★ Спроєктуй Store (BehaviorSubject)

`store.dart`, клас `Store<T>`. Зберігає поточне значення й віддає потік змін, на який
можуть підписатися кілька слухачів; **новий слухач спочатку отримує поточне значення**,
потім кожну зміну. Вимоги в doc-коментарі: повторне встановлення того самого значення не
надсилає подію; після `close()` слухачі отримують `done`, а зміна значення — `StateError`;
скасування підписки одним слухачем не заважає іншим.

```
dart test test/lesson_18_test.dart --name "exercise 4"
```

Підказка: broadcast-контролер дасть «кілька слухачів», але не «поточне значення під час
підписки». Подивися на конструктор `Stream.multi` в API: він викликає твою функцію для кожного
нового слухача.

## Далі

- [Asynchronous programming: Streams](https://dart.dev/libraries/async/using-streams)
- [Creating streams in Dart](https://dart.dev/libraries/async/creating-streams)
- [`Stream`](https://api.dart.dev/dart-async/Stream-class.html),
  [`StreamController`](https://api.dart.dev/dart-async/StreamController-class.html),
  [`Stream.multi`](https://api.dart.dev/dart-async/Stream/Stream.multi.html)

Перед наступним уроком переконайся, що:

- [ ] вибираєш між single-subscription і broadcast за змістом даних;
- [ ] пишеш оператори над потоками через `async*`;
- [ ] у кожного `listen` у твоєму коді є видимий `cancel`;
- [ ] у кожного `StreamController` є власник, який його закриває;
- [ ] знаєш, куди піде помилка потоку при `listen` з `onError`, без нього і в `await for`.
