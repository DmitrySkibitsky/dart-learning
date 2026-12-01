# 19. Ізоляти

> **Після уроку ти зможеш:**
> - пояснити, чим ізолят відрізняється від потоку і чому в Dart немає спільної пам'яті;
> - винести важке обчислення в `Isolate.run` і не потрапити в пастку із захопленням зайвого в замиканні;
> - побудувати довгоживучий ізолят-воркер із `SendPort`/`ReceivePort` і протоколом запитів;
> - оцінити вартість передавання даних між ізолятами й вибрати спосіб передавання великих масивів байтів;
> - пояснити, коли Flutter-застосунку потрібен ізолят, а коли вистачить `async`.
>
> **Треба знати:** event loop (урок 16), `Future` і `Completer` (урок 17), потоки (урок 18),
> записи (урок 14).

## Навіщо це

З уроку 16 ти знаєш: в ізоляті один потік, і довгий синхронний код заморожує все —
таймери, введення, кадри Flutter. `async` від цього не рятує: він допомагає *чекати*, а не *рахувати*.
Якщо треба порахувати щось важке (розпарсити 20 МБ JSON, стиснути картинку, відсортувати
мільйон рядків, порахувати хеш файлу), це треба робити на іншому ядрі процесора. Для цього в Dart
є ізоляти.

> 🔁 **У JS:** ізолят — це Web Worker (або `worker_threads` у Node). Окремий глобальний
> контекст, свій event loop, спілкування через `postMessage`, дані копіюються (structured clone),
> `ArrayBuffer` можна передати без копії (transferable). Модель майже один в один. Відмінність — у
> Dart ізоляти дешевші (сотні мікросекунд на запуск) і є `Isolate.run` для «порахуй і поверни».

> 🔁 **У PHP:** під FPM паралельність — це багато процесів, кожен зі своєю пам'яттю; вони не
> ділять змінних, а спілкуються через базу, Redis, черги. Ізоляти — та сама ідея «нічого спільного»,
> тільки всередині одного процесу й з обміном повідомленнями.

## Ізолят — не потік

У Java, C#, Go потік (thread) — це ще один виконавець **у тій самій пам'яті**. Два потоки бачать
ті самі об'єкти, і будь-яке спільне змінюване поле потребує м'ютекса, інакше будуть гонки. Ізолят влаштований інакше:

- у кожного ізолята **своя купа**: об'єкти одного ізолята недоступні з іншого;
- у кожного ізолята свої **глобальні та статичні змінні** (вони ініціалізуються заново,
  а не копіюються);
- спілкуватися можна тільки **повідомленнями** через порти; повідомлення копіюється (за винятками,
  про які нижче);
- у кожного ізолята свій event loop із двома чергами (урок 16).

```dart
import 'dart:isolate';

var counter = 0;

int fib(int n) => n < 2 ? n : fib(n - 1) + fib(n - 2);

Future<void> main() async {
  final result = await Isolate.run(() {
    counter = 100; // the worker's own copy of the global
    return fib(30);
  });
  print('fib(30) = $result, counter in main = $counter');

  final list = [1, 2, 3];
  final copy = await Isolate.run(() {
    list.add(4); // changes the worker's copy
    return list;
  });
  print('main list: $list, returned: $copy, identical: ${identical(list, copy)}');
}
```

```
fib(30) = 832040, counter in main = 0
main list: [1, 2, 3], returned: [1, 2, 3, 4], identical: false
```

Ізолят змінив свою копію `list` і свою `counter`; у головному ізоляті нічого не змінилося.
Повернений список — інший об'єкт.

Чому так спроєктовано:

- **Немає гонок даних.** Усередині ізолята код, як і раніше, однопотоковий, усі правила уроку 16
  працюють, синхронізація не потрібна. Це величезне спрощення порівняно з потоками.
- **Збирання сміття без зупинки всіх.** У кожного ізолята своє молоде покоління купи, і збирання
  сміття в одному ізоляті не зупиняє решту (докладніше в уроці 21). У Flutter це
  означає: воркер може активно алокувати, не спричиняючи пауз в UI.
- **Ціна:** обмін даними — це копіювання, і про цю ціну треба пам'ятати.

> ⚠️ **Нюанс.** Глобальні змінні в новому ізоляті не копіюються, а ініціалізуються заново,
> як під час старту програми. Якщо `main` змінив глобальне налаштування, ізолят його не побачить.
> Передавай усе потрібне явно: аргументом або захопленням у замиканні.

## Isolate.run — порахуй і поверни

`Isolate.run(computation)` (Dart 2.19+) запускає новий ізолят, виконує в ньому функцію, повертає
її результат як `Future` і завершує ізолят. Виняток із функції приходить у код, що викликав, як
невдалий `Future`. Це основний інструмент для разової важкої роботи. У Flutter є `compute(f,
arg)` — те саме (зараз реалізовано через `Isolate.run`), з іншою сигнатурою; у старих
туторіалах трапляється частіше.

Порівняймо, що бачить event loop головного ізолята. Таймер на 16 мс грає роль кадрів Flutter:

```dart
import 'dart:async';
import 'dart:isolate';

int fib(int n) => n < 2 ? n : fib(n - 1) + fib(n - 2);

/// Runs [work] while a 16 ms "frame" timer ticks, and reports the longest gap between ticks.
Future<void> withFrames(String label, Future<int> Function() work) async {
  final sw = Stopwatch()..start();
  var last = 0;
  var longest = 0;
  final frames = Timer.periodic(const Duration(milliseconds: 16), (_) {
    final now = sw.elapsedMilliseconds;
    if (now - last > longest) longest = now - last;
    last = now;
  });
  final result = await work();
  frames.cancel();
  final sinceLast = sw.elapsedMilliseconds - last;
  if (sinceLast > longest) longest = sinceLast;
  print('$label: result $result, longest gap between frames ${longest ~/ 10 * 10}+ ms');
}

Future<void> main() async {
  await withFrames('same isolate', () async => fib(36));
  await withFrames('Isolate.run', () => Isolate.run(() => fib(36)));

  final sw = Stopwatch()..start();
  for (var i = 0; i < 20; i++) {
    await Isolate.run(() => i);
  }
  print('an empty Isolate.run takes about ${sw.elapsedMicroseconds ~/ 20 ~/ 100 * 100} us');
}
```

```
same isolate: result 14930352, longest gap between frames 170+ ms
Isolate.run: result 14930352, longest gap between frames 10+ ms
an empty Isolate.run takes about 200 us
```

(Числа змінюються від запуску до запуску й від машини до машини; на цій машині перший рядок давав
130–170 мс, порожній `Isolate.run` — 100–300 мкс.)

У тому самому ізоляті «кадри» не йшли весь час обчислення. З `Isolate.run` головний ізолят вільний,
таймер тікає як зазвичай. Запуск ізолята коштує сотні мікросекунд: виносити має сенс роботу,
яка триває довше за кілька мілісекунд.

### Що захоплює замикання

`Isolate.run` надсилає в новий ізолят **функцію разом з усім, що вона захопила**. Це
головне джерело помилок.

```dart
import 'dart:convert';
import 'dart:isolate';

class Repository {
  final _replies = ReceivePort(); // any unsendable field will do

  int _count(String json) => (jsonDecode(json) as List).length;

  // The closure calls an instance method, so it captures `this` with all its fields.
  Future<int> countBad(String json) => Isolate.run(() => _count(json));

  // A top-level function captures only `json`.
  Future<int> countGood(String json) => Isolate.run(() => _countItems(json));

  void dispose() => _replies.close();
}

int _countItems(String json) => (jsonDecode(json) as List).length;

Future<void> main() async {
  final repo = Repository();
  print('good: ${await repo.countGood('[1, 2, 3]')}');
  try {
    await repo.countBad('[1, 2, 3]');
  } on ArgumentError catch (e) {
    print(e.toString().split('\n').take(3).join('\n'));
  }
  repo.dispose();
}
```

```
good: 3
Invalid argument(s): Illegal argument in isolate message: object is unsendable - Library:'dart:isolate' Class: _ReceivePortImpl@1026248 (see restrictions listed at `SendPort.send()` documentation for more information)
 <- _replies in Instance of 'Repository' (from file:///.../i6.dart)
 <- field this in Repository.countBad.<anonymous closure> (from file:///.../i6.dart)
```

Виклик методу екземпляра (`_count`) неявно захоплює `this`, а з ним — усі поля об'єкта. Якщо
серед них є таке, що не можна надіслати (порт, сокет, нативний ресурс), виклик падає. Якщо все
можна надіслати — він мовчки скопіює весь об'єкт з усіма його даними, що може бути ще гірше.
У Flutter так випадково копіюють `State` віджета.

Є й менш очевидний варіант: замикання в Dart VM зберігає **контекст** — спільний об'єкт зі
змінними зовнішньої функції, які захоплює *хоч одне* замикання цієї функції. Тому
замикання може забрати з собою змінну, яку саме не використовує:

```dart
import 'dart:async';
import 'dart:isolate';

Future<void> main() async {
  final port = ReceivePort();
  final controller = StreamController<int>();
  scheduleMicrotask(() => port.close()); // this closure puts `port` into main's context
  try {
    await Isolate.run(() => controller.hashCode); // mentions only `controller`
  } on ArgumentError catch (e) {
    print(e.toString().split('\n').take(2).join('\n'));
  }
  await controller.close();
}
```

```
Invalid argument(s): Illegal argument in isolate message: object is unsendable - Library:'dart:isolate' Class: _ReceivePortImpl@1026248 (see restrictions listed at `SendPort.send()` documentation for more information)
 <- Context num_variables: 2 <- Closure: () => int (from file:///.../c1.dart)
```

Замикання `() => controller.hashCode` згадує тільки `controller`, але `controller` і `port`
лежать в одному контексті `main` (`Context num_variables: 2`), і контекст поїхав цілком.

Правила, які позбавляють сюрпризів:

1. Функція для ізолята — **top-level або `static`**, а не метод екземпляра.
2. Дані — **аргументами**, зібраними в локальну змінну безпосередньо перед викликом:
   `final json = response.body; Isolate.run(() => parse(json));`.
3. Якщо помилка все ж сталася — читай ланцюжок `<-` у повідомленні: він показує шлях від
   замикання до об'єкта, який не можна надіслати.

## Що можна надіслати

Через `SendPort.send` і `Isolate.run` можна передати майже будь-який об'єкт: числа, рядки, списки,
мапи, записи, екземпляри твоїх класів, навіть замикання (між ізолятами однієї групи, тобто
створеними через `Isolate.spawn` або `Isolate.run`). Граф об'єктів копіюється цілком, цикли й
спільні посилання зберігаються.

Не можна надіслати об'єкти, прив'язані до ресурсів ізолята або процесу: `ReceivePort`,
`RawReceivePort`, `Pointer` та інші об'єкти `dart:ffi`, `Finalizer`, об'єкти, позначені
`@pragma('vm:isolate-unsendable')`, і все, що всередині тримає такі об'єкти (сокети, відкриті
файли `RandomAccessFile`). `SendPort` надсилати можна — на цьому побудоване спілкування.

> ⚠️ **Нюанс.** Надісланий об'єкт — копія. Змін, зроблених отримувачем, відправник не
> побачить; `identical` між ними `false`. Якщо тобі потрібно, щоб зміни повернулися, їх треба
> надіслати назад повідомленням.

## Скільки коштує копіювання

Копіювання відбувається під час надсилання, і платить за нього **відправник**, синхронно, усередині `send`
(або всередині виклику `Isolate.run` для захоплених даних). Отримувач отримує готові об'єкти.
Перевірмо: 200 МБ байтів, захоплені замиканням:

```dart
import 'dart:isolate';
import 'dart:typed_data';

int sum(Uint8List bytes) {
  var s = 0;
  for (final b in bytes) {
    s += b;
  }
  return s;
}

Future<void> main() async {
  final data = Uint8List(200 * 1000 * 1000);
  for (var round = 0; round < 2; round++) {
    final sw = Stopwatch()..start();
    final future = Isolate.run(() => sum(data));
    print('Isolate.run returned after ${sw.elapsedMilliseconds} ms');
    await future;
    print('result after ${sw.elapsedMilliseconds} ms');
  }
}
```

```
Isolate.run returned after 215 ms
result after 449 ms
Isolate.run returned after 207 ms
result after 381 ms
```

Сам виклик `Isolate.run` зайняв понад 200 мс: увесь цей час головний ізолят копіював дані й
нічого іншого не робив. Якщо це UI-ізолят, це 12 пропущених кадрів — саме те, від чого ми
тікали в ізолят.

А от **результат** `Isolate.run` повертається без копіювання: усередині він використовує
`Isolate.exit`, який передає об'єкт отримувачу цілком, за O(1), бо відправник
після цього завершується й об'єкт більше нікому не потрібен. Ізоляти однієї групи ділять спільну купу на
рівні VM, тому така передача можлива.

Практичні висновки:

- **Велике — створюй у воркері, а не надсилай у нього.** Дай воркеру шлях до файлу або
  URL, а не вміст: нехай читає сам.
- **Результат `Isolate.run` безкоштовний** — повертай великі структури сміливо.
- **Довгоживучий воркер** відповідає через `send`, і за копіювання відповіді платить він сам, а не UI.
  Це теж добре: UI-ізолят лише отримує готове.
- **Рядки та інші незмінні об'єкти** VM може не копіювати, а розділяти між ізолятами
  групи: вони однаково не можуть змінитися. Змінювані списки й мапи копіюються завжди.

### TransferableTypedData

`TransferableTypedData` — контейнер для байтів, який передається між ізолятами без
копіювання даних:

```dart
import 'dart:isolate';
import 'dart:typed_data';

/// Collects chunks (as if read from the network) and sends them as one buffer.
void download(SendPort toMain) {
  final chunks = [
    for (var i = 0; i < 4; i++) Uint8List.fromList(List.filled(1000, i)),
  ];
  toMain.send(TransferableTypedData.fromList(chunks)); // the only copy
}

Future<void> main() async {
  final port = ReceivePort();
  await Isolate.spawn(download, port.sendPort);
  final transferable = await port.first as TransferableTypedData;
  final bytes = transferable.materialize().asUint8List(); // no copy
  print('${bytes.length} bytes, last byte ${bytes.last}');
  try {
    transferable.materialize();
  } on ArgumentError catch (e) {
    print('second materialize: ${e.message}');
  }
}
```

```
4000 bytes, last byte 3
second materialize: Attempt to materialize object that was transferred already.
```

- `fromList` копіює передані списки (можна кілька чанків) в один зовнішній буфер — це і
  є єдине копіювання;
- надсилання й `materialize()` — O(1); `materialize` можна викликати один раз, після цього
  контейнер порожній;
- корисний, коли байти збираються з багатьох чанків (мережа, файл) у воркері й ідуть в UI одним
  буфером, коли дані проходять через кілька ізолятів, або між ізолятами різних груп
  (`Isolate.spawnUri`), де звичайне надсилання копіює ще й на боці отримувача.

> ⚠️ **Нюанс.** На Dart 3.14 (Linux x64) `fromList` на 200 МБ у воркері зупинив event loop
> **головного** ізолята приблизно на той самий час (близько 200 мс), а звичайний `send` того самого
> `Uint8List` з воркера — лише на 10–20 мс. Поки триває це копіювання, VM не може провести
> збирання сміття, потрібне іншим ізолятам групи. Вимірюй на своїх даних і версії, перш ніж
> вибирати (урок 21).

## Довгоживучий ізолят: SendPort і ReceivePort

`Isolate.run` створює ізолят на одне завдання. Якщо завдань багато (кожен кадр карти, кожен запит
до локальної бази), а у воркера є дорогий стан (відкрита база, завантажена модель,
кеш), потрібен довгоживучий ізолят.

- `ReceivePort` — «поштова скринька»: потік (`Stream`) вхідних повідомлень. Поки він відкритий, ізолят
  живий.
- `SendPort` (`receivePort.sendPort`) — адреса скриньки; її можна надіслати в інший ізолят.
- `Isolate.spawn(entryPoint, message)` — запустити ізолят із top-level/`static` функцією та одним
  початковим повідомленням (зазвичай `SendPort` для відповіді).

Порти односпрямовані. Щоб говорити в обидва боки, потрібне рукостискання: головний ізолят
надсилає воркеру свій `SendPort`, воркер створює свій `ReceivePort` і першим повідомленням
надсилає його `SendPort` назад.

```dart
import 'dart:isolate';

/// Runs in the worker isolate: answers every number with its square.
void worker(SendPort toMain) {
  final inbox = ReceivePort();
  toMain.send(inbox.sendPort);
  inbox.listen((message) {
    if (message == null) {
      inbox.close();
      return;
    }
    final (int id, int n) = message as (int, int);
    toMain.send((id, n * n));
  });
}

Future<void> main() async {
  final fromWorker = ReceivePort();
  await Isolate.spawn(worker, fromWorker.sendPort);
  final events = fromWorker.asBroadcastStream();
  final toWorker = await events.first as SendPort;

  for (var i = 1; i <= 3; i++) {
    toWorker.send((i, i * 10));
  }
  await for (final message in events) {
    final (int id, int square) = message as (int, int);
    print('reply $id: $square');
    if (id == 3) break;
  }
  toWorker.send(null);
  fromWorker.close();
}
```

```
reply 1: 100
reply 2: 400
reply 3: 900
```

Що тут важливо:

- **`ReceivePort` — single-subscription потік.** Нам треба прочитати перше повідомлення (`SendPort`)
  і потім решту, тому `asBroadcastStream()` (урок 18).
- **Ідентифікатор запиту.** Якщо запити йдуть паралельно, відповіді треба зіставляти із запитаннями.
  Звичайний прийом — номер запиту в повідомленні й `Map<int, Completer>` на боці клієнта
  (вправа 3).
- **Закриття.** Воркер живе, поки відкритий його `ReceivePort`. Протокол має містити повідомлення
  «завершись» (тут `null`), а клієнт — закрити свій порт. Інакше програма не завершиться, а в
  Flutter ізолят залишиться висіти.
- **Помилки.** Необроблений виняток у воркері за замовчуванням друкується в консоль і
  завершує воркер. Головний ізолят про це не дізнається (якщо не передав `onError`/`onExit` в
  `Isolate.spawn`), і всі його незавершені запити чекатимуть вічно. Тому помилки ловлять
  усередині обробника й надсилають у відповіді.

> ⚠️ **Нюанс.** Повідомлення з одного ізолята в інший приходять у порядку надсилання. Але відповіді на
> паралельні запити можуть прийти в будь-якому порядку, якщо воркер обробляє їх асинхронно.
> Не покладайся на порядок відповідей — зіставляй за ідентифікатором.

## Коли Flutter-застосунку потрібен ізолят

Потрібен, якщо робота **синхронна й довша за кілька мілісекунд** на UI-ізоляті:

- парсинг великого JSON (понад кілька сотень КБ) — `jsonDecode` синхронний;
- обробка зображень, стиснення, шифрування, хеші великих файлів;
- сортування, фільтрування, пошук серед десятків тисяч записів;
- підготовка даних для великої таблиці чи графіка.

Не потрібен, якщо робота — **очікування**:

- HTTP-запити, читання файлу, запити до бази — мережеве й дискове введення-виведення виконується поза
  Dart-потоком, `await` і так не блокує UI;
- короткі обчислення (мілісекунда й менше) — запуск ізолята дорожчий за саму роботу.

Обмеження ізолятів у Flutter: у фоновому ізоляті не можна чіпати віджети й `dart:ui` для
малювання (це робить тільки UI-ізолят); плагіни (platform channels) у фоновому ізоляті
працюють після `BackgroundIsolateBinaryMessenger.ensureInitialized(token)` (Flutter 3.7+). У
вебі `dart:isolate` не підтримується, а `compute` у Flutter web виконує функцію в тому самому
потоці.

## Як це влаштовано всередині

- **Isolate group.** Ізоляти, створені через `Isolate.spawn`/`Isolate.run`, входять до однієї групи:
  вони ділять скомпільований код і одну керовану купу на рівні VM, але кожен ізолят бачить
  тільки свої об'єкти, і в кожного своє молоде покоління (урок 21). Тому запуск дешевий
  (код не завантажується заново), а `Isolate.exit` може передати об'єкт без копіювання.
  `Isolate.spawnUri` створює ізолят нової групи — з окремим завантаженням коду.
- **Надсилання** обходить граф об'єктів відправника й будує копію одразу в спільній купі групи;
  отримувач «усиновлює» готовий граф. Звідси «платить відправник». Глибоко незмінні
  об'єкти (рядки, константи, незмінні типізовані дані) можна не копіювати.
- **Порти** — черги повідомлень у VM. Повідомлення в порт ізолята — це подія в його event queue
  (урок 16). Поки в ізолята є відкритий порт, він вважається живим.
- **Потоки ОС.** VM запускає ізоляти на пулі потоків. Ізолят без роботи не займає потік. Скільки
  ізолятів можуть рахувати одночасно, визначає кількість ядер; запускати сотню ізолятів для
  сотні завдань безглуздо — краще пул із `Platform.numberOfProcessors - 1` воркерів.
- **Немає спільної пам'яті для Dart-об'єктів.** Навіть в одній групі ізолят не може отримати посилання на
  об'єкт іншого ізолята. Спільну пам'ять дають тільки нативні механізми через `dart:ffi`, і це
  поза звичайним кодом.

## Типові помилки

**1. «async = фон».** `Future<Data> parse(String s) async => Data.fromJson(jsonDecode(s));` однаково
виконується на UI-ізоляті. Для фону — `Isolate.run`.

**2. Метод екземпляра в `Isolate.run`.** Захоплює `this` з усіма полями: падає на полі, яке не можна
надіслати, або мовчки копіює зайве. Використовуй top-level функції.

**3. Надсилання великих даних у воркер з UI-ізолята.** Копіювання йде синхронно на
відправнику й заморожує UI. Давай шлях або URL, нехай воркер прочитає сам.

**4. Очікування, що ізолят бачить глобальні змінні головного.** Вони ініціалізуються заново.
Налаштування передавай явно.

**5. Ізолят на кожну дрібницю.** 100–300 мкс на запуск плюс копіювання. Роботу на 50 мкс швидше
зробити на місці.

**6. Воркер без протоколу завершення.** Відкритий `ReceivePort` тримає ізолят живим.

**7. Відповіді без ідентифікатора.** За паралельних запитів відповідь може дістатися не тому, хто
питав.

## Контрольні запитання

1. Чим ізолят відрізняється від потоку в Java/Go? Чому в Dart не потрібні м'ютекси навіть за
   кількох ізолятів?
2. Що виведе програма?
   ```dart
   import 'dart:isolate';

   var mode = 'debug';

   Future<void> main() async {
     mode = 'release';
     print(await Isolate.run(() => mode));
   }
   ```
3. Що виведе програма?
   ```dart
   import 'dart:isolate';

   Future<void> main() async {
     final settings = {'mode': 'debug'};
     settings['mode'] = 'release';
     final seen = await Isolate.run(() {
       final mode = settings['mode'];
       settings['mode'] = 'test';
       return mode;
     });
     print('$seen ${settings['mode']}');
   }
   ```
4. Чому `Isolate.run(() => _parse(json))` усередині методу класу може впасти з
   `object is unsendable`, хоча `json` — звичайний рядок? Як виправити?
5. Хто платить за копіювання під час `sendPort.send(bigList)` — відправник чи отримувач? Що з
   цього випливає для UI-ізолята у Flutter?
6. Чому результат `Isolate.run` повертається без копіювання, а захоплені дані — з
   копіюванням?
7. Чим `TransferableTypedData` відрізняється від надсилання `Uint8List`? Скільки разів копіюються байти в
   кожному випадку?
8. Навіщо під час спілкування з довгоживучим ізолятом потрібне рукостискання? Чому одного порту замало?
9. Навіщо в повідомлення додають ідентифікатор запиту?
10. Застосунку треба завантажити 5 МБ JSON і показати список. Що з цього варто винести в ізолят, а
    що ні?
11. Як порівняти ізоляти з Web Workers? Назви дві спільні риси й одну відмінність.
12. Консольна програма з воркером надрукувала всі відповіді, але не завершується. Чому?
13. Чому тисяча `Isolate.run` для тисячі маленьких завдань — погана ідея? Що зробити натомість?

## Вправи

Файли: `exercises/lib/lesson_19/`. Запуск усіх: `dart test test/lesson_19_test.dart`.

### Вправа 1 ★ Передбач, що бачить кожен ізолят

`predict_isolate.dart`, функція `predictIsolate()`. `scenarioIsolate()` (не змінюй) змінює
глобальні змінні й локальний список у головному ізоляті, потім в `Isolate.run` змінює їх же й
повертає те, що бачить воркер. Поверни список рядків, який поверне сценарій.

```
dart test test/lesson_19_test.dart --name "exercise 1"
```

Підказка: що копіюється (захоплені локальні змінні), а що ініціалізується заново
(глобальні)? Якого типу виняток прийде з `Isolate.run`?

### Вправа 2 ★★ Підрахунок слів у фоні

`word_count.dart`. Функцію `wordCount` уже написано: вона рахує частоти слів і збільшує
глобальний лічильник викликів `wordCountCalls`. Напиши `wordCountInBackground`, яка виконує
`wordCount` в іншому ізоляті. Тест перевіряє результат і те, що лічильник **головного** ізолята не
змінився — доказ, що робота йшла в окремій купі.

```
dart test test/lesson_19_test.dart --name "exercise 2"
```

Підказка: `Isolate.run`; що захоплює замикання?

### Вправа 3 ★★★ Спроєктуй довгоживучий воркер

`checksum_worker.dart`, клас `ChecksumWorker`. Ізолят запускається один раз (`spawn`) і
відповідає на запити `checksum(text)`, які можуть іти паралельно. Контракт у doc-коментарі:

- відповіді зіставляються із запитами (паралельні запити отримують свої відповіді);
- виняток у воркері — невдалий `Future` з тією самою помилкою, а воркер продовжує жити;
- `close()` завершує ізолят; `checksum` після `close()` — `StateError`;
- `handled` — скільки запитів обробив цей ізолят: доказ, що ізолят один на всі
  запити.

```
dart test test/lesson_19_test.dart --name "exercise 3"
```

Підказка: розділ «Довгоживучий ізолят». Повідомлення-запит — запис `(id, text)`; відповідь — запис
з `id` і результатом або помилкою. На боці клієнта — `Map<int, Completer<int>>`. Функцію
`fnv1a` уже написано; її й викликай у воркері.

## Далі

- [Concurrency in Dart](https://dart.dev/language/concurrency)
- [Isolates](https://dart.dev/language/isolates) — приклади з `Isolate.run` і портами
- [Concurrency and isolates у Flutter](https://docs.flutter.dev/perf/isolates)
- [`SendPort.send`](https://api.dart.dev/dart-isolate/SendPort/send.html) — що можна надіслати

Перед наступним уроком переконайся, що:

- [ ] відрізняєш «чекати» (потрібен `async`) від «рахувати» (потрібен ізолят);
- [ ] пишеш функцію для `Isolate.run` як top-level і передаєш їй тільки потрібне;
- [ ] знаєш, що за копіювання платить відправник, а результат `Isolate.run` безкоштовний;
- [ ] можеш побудувати воркер із рукостисканням, ідентифікаторами запитів і завершенням.
