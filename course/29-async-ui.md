# 29. Асинхронний UI

> **Після уроку ти зможеш:**
> - показувати завантаження, помилку й дані через `FutureBuilder`, `StreamBuilder` і `AsyncValue`;
> - пояснити баг «future створено в `build`» і перенести запуск роботи в правильне місце
>   життєвого циклу;
> - розрізняти в Riverpod перше завантаження, refresh і reload та показувати старі дані, поки
>   вантажаться нові;
> - не допускати `setState` після `dispose` і відкидати застарілі відповіді;
> - писати debounce для введення й перевіряти його тестом із фейковим часом.
>
> **Треба знати:** урок 16 (event loop, microtask), урок 17 (`Future`, `Completer`), урок 18
> (`Stream`, підписки), урок 23 (`initState`, `didUpdateWidget`, `dispose`, `mounted`), урок 26
> (Riverpod: провайдери, `ref.watch`, `Notifier`).

## Навіщо це

У Vue асинхронний екран пишуть так:

```js
const user = ref(null), error = ref(null), loading = ref(true)
onMounted(async () => {
  try { user.value = await api.user(id) } catch (e) { error.value = e } finally { loading.value = false }
})
```

Або через TanStack Query: `const { data, error, isPending, isFetching } = useQuery(...)`.
Скасування — `AbortController`, debounce — `lodash.debounce`.

У Flutter ті самі задачі, але з двома особливостями, які ламають перенесені звички:

1. **`build` — не шаблон, що викликається «коли треба».** Його викликають часто й непередбачувано
   (урок 23). Усе, що запускає роботу (запит, підписку, таймер), у `build` створювати не можна.
2. **`Future` у Dart не можна скасувати** (урок 17). Можна перестати чекати результат, скасувати
   джерело (підписку, таймер, HTTP-клієнт), але не сам `Future`. Тому «скасування» в UI — це
   майже завжди «проігнорувати відповідь, що запізнилася».

Урок про те, як показати три стани (завантаження, помилка, дані), де починати роботу і як із
нею прощатися.

## `FutureBuilder`

### Як він працює

`FutureBuilder<T>(future: f, builder: (context, snapshot) => ...)` підписується на `f` і
перебудовується, коли той завершиться. У `builder` приходить `AsyncSnapshot<T>`:

| `connectionState` | Що означає |
|---|---|
| `none` | `future` дорівнює `null` |
| `waiting` | чекаємо |
| `done` | завершився: є `data` або `error` |
| `active` | лише в `StreamBuilder`: потік відкритий, подія прийшла |

Усередині (скорочено, з вихідного коду Flutter 3.50):

```dart
// Simplified _FutureBuilderState from the framework.
void _subscribe() {
  final callbackIdentity = Object();
  _activeCallbackIdentity = callbackIdentity;
  widget.future!.then<void>((T data) {
    if (_activeCallbackIdentity == callbackIdentity) {
      setState(() => _snapshot = AsyncSnapshot<T>.withData(ConnectionState.done, data));
    }
  }, onError: (Object error, StackTrace stackTrace) { /* the same with withError */ });
  _snapshot = _snapshot.inState(ConnectionState.waiting);
}
```

Звідси три наслідки.

**Перший кадр — завжди `waiting`.** Навіть для вже завершеного `Future.value(42)`: колбек `then`
викликається асинхронно (урок 16: у microtask), а `build` — синхронно. Перевірено: перший кадр
отримує `waiting:null`, другий — `done:42`. Якщо результат потрібен одразу, у `FutureBuilder` є
`initialData`.

**Застаріла відповідь відкидається.** Якщо `future` замінили, `_activeCallbackIdentity` змінився, і
відповідь старого `Future` не потрапить на екран, навіть якщо прийде останньою. Це «скасування» в
тому сенсі, у якому воно можливе в Dart.

**Новий `future` → знову `waiting`.** Коли `future` змінюється, знімок переходить у `waiting`, але
**зберігає** попередні `data`/`error`. Тому порядок перевірок у `builder` важливий: якщо спершу
перевірити `hasData`, старі дані буде видно під час нового завантаження; якщо спершу
`connectionState == waiting` — буде індикатор завантаження.

### Баг: future створено в `build`

```dart
class UserPage extends StatefulWidget {
  const UserPage({super.key, required this.api});

  final UserApi api;

  @override
  State<UserPage> createState() => _UserPageState();
}

class _UserPageState extends State<UserPage> {
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: widget.api.loadUser(), // wrong: a new request on every build
      builder: (context, snapshot) => Text(snapshot.data ?? 'loading'),
    );
  }
}
```

Кожен `build` викликає `loadUser()` — новий `Future`, `FutureBuilder` бачить інший об'єкт,
відписується від старого й чекає на новий. Перевірено у вправі 1: перший показ і три `setState` —
чотири запити. У застосунку `build` викликають ще й зміна теми, відкриття клавіатури (змінюється
`MediaQuery`), анімація батька. Симптоми: зайві запити на сервер, індикатор, що блимає,
нескінченне завантаження, якщо rebuild'и йдуть частіше, ніж відповідає сервер.

> 🔁 **У Vue:** це як викликати `fetch()` просто в шаблоні: `{{ await api.user() }}`. У Vue так
> не напишеш, а у Flutter — легко, бо `build` виглядає як звичайна функція.

Правильно — створити `Future` там, де починається життя даних, і зберігати в `State`:

```dart
class _UserPageState extends State<UserPage> {
  late Future<String> _user;

  @override
  void initState() {
    super.initState();
    _user = widget.api.loadUser();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _user,
      builder: (context, snapshot) => switch (snapshot) {
        AsyncSnapshot(connectionState: ConnectionState.waiting) =>
          const CircularProgressIndicator(),
        AsyncSnapshot(:final error?) => Text('Error: $error'),
        AsyncSnapshot(:final data) => Text(data ?? ''),
      },
    );
  }
}
```

- Змінився параметр, від якого залежить запит (`userId`) → новий `Future` у
  `didUpdateWidget`, якщо значення справді інше.
- Користувач натиснув «Повторити» → новий `Future` у `setState`.

`switch` по `AsyncSnapshot` з патернами об'єктів (урок 14) читається краще за ланцюжок `if`, а
порядок гілок явно задає пріоритет: очікування важливіше за стару помилку.

> ⚠️ **Нюанс.** `setState(() => _user = api.loadUser())` падає: стрілка повертає значення
> присвоєння, тобто `Future`, а `setState` перевіряє, що колбек не повернув `Future`:
> «setState() callback argument returned a Future. The setState() method on ... was called with
> a closure or method that returned a Future. Maybe it is marked as "async".» Пиши тіло блоком:
> `setState(() { _user = api.loadUser(); })`. Цю помилку знайшли, коли писали вправу 2.

## `StreamBuilder`

`StreamBuilder<T>(stream: s, builder: ...)` підписується на потік в `initState`, відписується в
`dispose`, перепідписується, якщо `stream` замінили. Правила ті самі: потік не створюють у `build`
(`Stream.periodic(...)` у `build` — нова підписка й новий таймер на кожен rebuild).

Головна відмінність від `Future`: **подій може бути більше, ніж кадрів**. Builder викликається не на
кожну подію, а в кожному кадрі, де стан змінився, — і бачить лише останню.

```dart
StreamBuilder<int>(
  stream: Stream.fromIterable([1, 2, 3]),
  builder: (context, snapshot) {
    print('${snapshot.connectionState.name}:${snapshot.data}');
    return const SizedBox();
  },
)
```

Перевірено: друкує `waiting:null`, потім одразу `done:3`. Події 1 і 2 прийшли в microtask'ах до
наступного кадру; кожна викликала `setState`, але `build` один на кадр. Якщо потрібна кожна порція
(лог, чат), накопичуй їх у стані (список у `State` або провайдері), а не покладайся на builder.

> 🔁 **У JS:** те саме було б із `ref` у Vue: три синхронні присвоєння — один рендер.
> Тут так само, тільки «синхронно» означає «до наступного кадру».

## Asynchronous state у Riverpod: `AsyncValue`

Урок 26 познайомив із `FutureProvider` і `Notifier`. Тут — як показати їхній асинхронний стан.

### Три класи й патерни

`ref.watch(futureProvider)` повертає `AsyncValue<T>` — sealed-клас (урок 11) із трьома
підкласами: `AsyncData`, `AsyncError`, `AsyncLoading`. Оскільки він sealed, `switch` перевіряється
на повноту:

```dart
final userProvider = FutureProvider<String>((ref) => ref.watch(apiProvider).loadUser());

class UserLabel extends ConsumerWidget {
  const UserLabel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(userProvider)) {
      AsyncData(:final value) => Text(value),
      AsyncError(:final error) => Text('Error: $error'),
      AsyncLoading() => const CircularProgressIndicator(),
    };
  }
}
```

Порівняй із `FutureBuilder`: жодного `State`, `initState`, зберігання `Future`. Провайдер
створюється один раз під час першої підписки й живе, поки на нього підписані; `build` віджета
може викликатися скільки завгодно — запит не повториться. Баг «future у `build`» тут неможливий
за самою будовою.

> 🔁 **У Vue:** `AsyncValue` — це стан `useQuery` з TanStack Query, зібраний в один
> sealed-тип замість трьох окремих прапорців. Три прапорці (`isPending`, `error`, `data`) допускають
> безглузді комбінації; sealed-клас — ні: в `AsyncData` значення є завжди.

### Завантаження поверх даних: refresh і reload

Значення є, і його треба оновити. Чи показувати спінер замість старих даних? Riverpod
розрізняє два випадки. Перевірено на `riverpod 3.5`:

| Ситуація | Тип | `isLoading` | `value` | `when(...)` за замовчуванням |
|---|---|---|---|---|
| перше завантаження | `AsyncLoading` | true | null | `loading` |
| завантажено | `AsyncData` | false | 1 | `data:1` |
| `ref.invalidate(p)` (refresh) | `AsyncData` | true | 1 | `data:1` |
| змінилася залежність із `ref.watch` (reload) | `AsyncLoading` | true | 0 | `loading` |

- **Refresh** — «те саме, але свіже» (кнопка «Оновити», pull-to-refresh). Тип лишається
  `AsyncData` зі старим значенням і прапорцем `isLoading`. Показувати старі дані — правильно.
- **Reload** — «уже інше» (змінився фільтр, від якого залежить провайдер). Тип — `AsyncLoading`,
  але старе значення доступне через `.value`. За замовчуванням це завантаження.

Гетери `isRefreshing` і `isReloading` розрізняють ці випадки. У `when` є параметри
`skipLoadingOnRefresh` (за замовчуванням `true`) і `skipLoadingOnReload` (за замовчуванням `false`).

З патернами те саме пишеться явно:

```dart
Widget build(BuildContext context, WidgetRef ref) {
  final user = ref.watch(userProvider);
  return Column(
    children: [
      switch (user) {
        AsyncValue(:final value?) => Text(value), // data, also while refreshing or reloading
        AsyncError(:final error) => Text('Error: $error'),
        AsyncLoading() => const CircularProgressIndicator(),
      },
      if (user.isLoading && user.hasValue) const LinearProgressIndicator(),
    ],
  );
}
```

Перша гілка `AsyncValue(:final value?)` збіжиться з будь-яким підкласом, у якого є значення, —
зокрема з `AsyncLoading` під час reload. Порядок гілок — знову пріоритет.

### Повтори після помилок (Riverpod 3)

Це важлива відмінність Riverpod 3 від другої версії та всіх старих статей. Провайдер, що кинув
**виняток** (`Exception`), за замовчуванням перезапускається сам зі зростаючою затримкою: 200 мс,
400 мс, 800 мс... до 6,4 с, максимум 10 повторів. `Error` (помилки програміста, урок 7) не
повторюються. Перевірено:

```
after the first failure: AsyncLoading, retrying=true, hasError=true, when → loading
after 200 ms: 2 calls;  after 600 ms: 3 calls
after 60 s: 11 calls, AsyncError
```

Тобто поки тривають повтори, стан — `AsyncLoading`, що зберігає помилку (`hasError == true`), і
`when` показує завантаження; `AsyncError` настане приблизно за 38 секунд. Для мережевих помилок
це добре: короткий збій минає сам. Для UI, який має одразу показати «немає мережі,
повторити?», і для тестів (повтори — це таймери) повтори вимикають:

```dart
ProviderScope(
  retry: (retryCount, error) => null, // no retries in this scope
  child: const App(),
)

final profileProvider = FutureProvider<String>(
  (ref) => ref.watch(apiProvider).loadProfile(),
  retry: (retryCount, error) => retryCount < 2 ? const Duration(seconds: 1) : null,
);
```

> ⚠️ **Нюанс.** Помилку можна показати й під час повторів: `user.hasError` і `user.error` працюють
> і в `AsyncLoading`. Якщо хочеш «помилка + триває повтор», перевір `user.retrying`.

### `family`: провайдер на кожен параметр

```dart
final userNameProvider = FutureProvider.family<String, int>(
  (ref, id) => ref.watch(apiProvider).userName(id),
);

// In a widget:
ref.watch(userNameProvider(42));
```

`userNameProvider(42)` і `userNameProvider(43)` — різні провайдери з різними станами; два
віджети з однаковим id ділять один запит. Параметр повинен мати осмислене `==` (урок 15): число,
рядок, запис або клас із перевизначеною рівністю, інакше кожен виклик — новий провайдер.

## Скасування і прощання з роботою

### `mounted` після `await`

Будь-який `await` у `State` — точка, після якої віджета може вже не бути:

```dart
Future<void> _save() async {
  setState(() => _saving = true);
  await widget.repository.save(_draft);
  if (!mounted) return; // the user may have closed the page meanwhile
  setState(() => _saving = false);
}
```

Без перевірки — виняток у debug-режимі (перевірено):

```
setState() called after dispose(): _DyingState#45c16(lifecycle state: defunct, not mounted)
This error happens if you call setState() on a State object for a widget that no longer appears
in the widget tree ...
```

Сам `save` при цьому не скасовується: дані збережуться, просто показувати результат нікому. Зазвичай
це правильно — запис уже пішов.

### Скасувати джерело

Коли роботу *можна* зупинити, зупиняй її в `dispose`:

- підписка на `Stream` — `subscription.cancel()`;
- `Timer` — `timer.cancel()`;
- `AnimationController`, `TextEditingController`, `FocusNode` — `dispose()` (уроки 23, 27);
- HTTP-клієнт (`package:http`) — `client.close()` обриває незавершені запити.

У Riverpod те саме — в `ref.onDispose`:

```dart
final clockProvider = StreamProvider.autoDispose<DateTime>((ref) {
  final controller = StreamController<DateTime>();
  final timer = Timer.periodic(const Duration(seconds: 1), (_) => controller.add(DateTime.now()));
  ref.onDispose(() {
    timer.cancel();
    controller.close();
  });
  return controller.stream;
});
```

`autoDispose` знищує провайдер, коли на нього ніхто не підписаний (пішли з екрана), — тоді й
спрацьовує `onDispose`. Без `autoDispose` провайдер живе до кінця `ProviderScope`.

Після `await` усередині `Notifier` діє те саме правило, що й із `mounted`: провайдер міг бути
знищений або створений наново. У Riverpod 3 для цього є `ref.mounted`:

```dart
Future<void> rename(String name) async {
  await ref.read(apiProvider).rename(name);
  if (!ref.mounted) return;
  state = AsyncData(name);
}
```

> ⚠️ **Нюанс.** Riverpod 3 ще й **призупиняє** підписки віджетів, яких не видно: якщо
> `Consumer` перебуває під `TickerMode(enabled: false)` (так `Navigator` вимикає екрани під
> верхнім маршрутом), його підписки ставляться на паузу (так описано в документації `Consumer` у
> вихідному коді `flutter_riverpod 3.5`). Екран під діалогом не витрачає ресурси на оновлення, яких
> ніхто не бачить.

### Відкинути застарілу відповідь

Користувач шукає «a», потім «ab». Запит «a» повільний і відповідає **після** «ab». Якщо просто
записувати відповідь у стан, на екрані опиняться результати «a» під полем з «ab». `Future` не
скасуєш, тож відповідь треба розпізнати як застарілу:

```dart
var _generation = 0;

Future<void> _search(String query) async {
  final generation = ++_generation;
  final results = await api.search(query);
  if (generation != _generation) return; // a newer search has started since
  state = AsyncData(results);
}
```

`FutureBuilder` робить саме це через `_activeCallbackIdentity`.

> 🔁 **У JS:** `AbortController` скасовує сам `fetch`. У Dart аналога для `Future` немає; у
> `package:http` скасування — закрити клієнт. Тому лічильник поколінь — звичайний прийом, а не
> милиця.

## Debounce: чекати паузи у введенні

Пошук під час введення не повинен надсилати запит на кожну літеру. Debounce — запускати роботу,
лише коли введення не змінювалося заданий час:

```dart
class SearchNotifier extends Notifier<AsyncValue<List<String>>> {
  Timer? _debounce;

  @override
  AsyncValue<List<String>> build() {
    ref.onDispose(() => _debounce?.cancel());
    return const AsyncData([]);
  }

  void setQuery(String query) {
    _debounce?.cancel(); // every keystroke restarts the wait
    _debounce = Timer(const Duration(milliseconds: 300), () => _search(query));
  }

  Future<void> _search(String query) async { /* ... */ }
}
```

- `cancel` + новий `Timer` на кожен виклик: спрацьовує лише останній.
- `ref.onDispose` скасовує очікування, інакше таймер спрацює у знищеного провайдера.
- Debounce живе в стані, а не у віджеті: віджет лише повідомляє про введення
  (`onChanged: ref.read(searchProvider.notifier).setQuery`). Так логіку перевіряють без UI.

Throttle — родич: виконувати не частіше ніж раз на N мс (прокручування, resize). Debounce чекає
паузи, throttle пропускає зайве.

### Час у тестах

`Timer` на 300 мс у тесті не треба чекати насправді. `testWidgets` виконує тіло в зоні з
**фейковим часом** (`FakeAsync`): таймери спрацьовують, коли тест посуває годинник через
`tester.pump(duration)`:

```dart
notifier.setQuery('a');
await tester.pump(const Duration(milliseconds: 200));
notifier.setQuery('ab');
await tester.pump(const Duration(milliseconds: 299));
expect(queries, isEmpty);
await tester.pump(const Duration(milliseconds: 1));
expect(queries, ['ab']);
```

Тест триває мілісекунди й перевіряє поведінку з точністю до мілісекунди. Докладно про фейковий
час — урок 30.

## Як це влаштовано всередині

**Чому `FutureBuilder` не починає роботу сам.** Він приймає готовий `Future`, а не функцію,
яка його створює. Отже, він не володіє роботою: хто створив `Future`, той і вирішує, коли почати
й повторити. Ціна — баг «future у `build`», якого не було б в API вигляду `FutureBuilder(load:
...)`. У Riverpod навпаки: провайдер отримує функцію і сам вирішує, коли її викликати (під час
першої підписки, під час `invalidate`, коли змінюються залежності).

**Шлях значення від провайдера до екрана.** Провайдер змінює стан → `ProviderContainer`
сповіщає підписників → `ConsumerWidget` позначає елемент як такий, що потребує перебудови → у
наступному кадрі `build`. Частину цієї роботи Riverpod планує сам (на таймерах і кадрах), тому
у віджет-тесті після зміни стану `Notifier` одного `tester.pump()` іноді замало. Перевірено
у вправі 4: після відповіді сервера перший кадр ще показує `loading`, другий — результати.
Звідси порада: після асинхронної зміни провайдера у віджет-тесті — `pumpAndSettle()` (якщо
на екрані немає нескінченної анімації) або два `pump()`.

**Чому повторюють винятки, а не помилки.** `Exception` у Dart — очікуваний збій зовнішнього світу
(мережа, файл), `Error` — баг у коді (урок 7). Повтор допомагає від першого й марний для
другого — `RangeError` не зникне за 200 мс.

## Типові помилки

**1. `Future` або `Stream` у `build`.** `FutureBuilder(future: api.load())`,
`StreamBuilder(stream: Stream.periodic(...))`. Кожен rebuild — новий запит або підписка. Створюй
в `initState`/`didUpdateWidget` або переходь на провайдер.

**2. `setState` після `await` без `mounted`.** Помилка «setState() called after dispose()».
Перевіряй `mounted` після кожного `await` (а в `Notifier` — `ref.mounted`).

**3. `setState(() => _future = load())`.** Стрілка повертає `Future`, `setState` кидає
виняток. Тіло блоком.

**4. Спінер замість даних під час оновлення.**

```dart
if (snapshot.connectionState == ConnectionState.waiting) return const CircularProgressIndicator();
```

для «Оновити» ховає дані, які в користувача вже є, і екран блимає. Вирішуй явно:
старі дані + тонкий індикатор (`LinearProgressIndicator`) або повне завантаження.

**5. «Помилка не показується» в Riverpod 3.** Провайдер кидає `Exception`, а екран крутить
спінер пів хвилини: тривають автоматичні повтори. Або показуй `hasError` в `AsyncLoading`, або
налаштуй `retry`.

**6. Відповідь на старий запит поверх нового.** Лічильник поколінь або перевірка, що параметр досі
той самий, після кожного `await`.

**7. Таймер без скасування.** `Timer` у `State` або провайдері без `cancel` у `dispose`/`onDispose`.
У тестах це ще й падіння: «A Timer is still pending even after the widget tree was disposed».

## Контрольні запитання

1. Чому `FutureBuilder(future: Future.value(42), ...)` у першому кадрі показує `waiting`, а не
   `42`? Як отримати значення в першому кадрі?
2. Що станеться із запитами, якщо створити `Future` у `build`, а батько перебудовується 10 разів
   на секунду?
3. Де створити `Future` для `FutureBuilder`, якщо він залежить від `widget.userId`? Назви обидва
   місця.
4. `FutureBuilder` отримав новий `future`, а старий відповів пізніше за новий. Що покаже екран і
   чому?
5. Що надрукує `StreamBuilder` для `Stream.fromIterable([1, 2, 3])` за два кадри? Чому
   builder не бачить `1` і `2`?
6. Знайди помилку:

   ```dart
   TextButton(
     onPressed: () => setState(() => _report = api.loadReport()),
     child: const Text('Retry'),
   )
   ```

7. Чим refresh відрізняється від reload у Riverpod? Який тип має `AsyncValue` у кожному випадку і
   що покаже `when` за замовчуванням?
8. Напиши `switch` по `AsyncValue<String>`, який показує дані, якщо вони є (навіть під час
   завантаження), інакше помилку, інакше спінер. Чому важливий порядок гілок?
9. Провайдер кидає `Exception('offline')`. Що побачить користувач за секунду в Riverpod 3 з
   налаштуваннями за замовчуванням? А якщо провайдер кидає `StateError`?
10. Чому `Future` не можна скасувати і що тоді означає «скасувати запит» у Flutter? Назви три
    прийоми.
11. Навіщо `ref.onDispose` у провайдері з таймером? Що буде без нього і без `autoDispose`?
12. Чим debounce відрізняється від throttle? Що з них потрібно для пошуку під час введення, а
    що — для обробки прокручування?
13. Чому таймер на 300 мс у `testWidgets` не змушує тест чекати 300 мс?
14. Два варіанти: debounce у `State` віджета пошуку або в `Notifier`. Що обереш і чому?

## Вправи

```bash
cd flutter_exercises
flutter test test/lesson_29_test.dart --name "exercise 1"
```

### 1. ★ Передбач: builders і `AsyncValue`

Файл: `lib/lesson_29/predictions.dart`. П'ять прогнозів: скільки разів виконається `load`, коли
`Future` у `build`; що отримає перший кадр завершеного `Future`; які кадри побачить
`StreamBuilder`; що покаже `when` під час refresh; що покаже `when` після першої помилки в
Riverpod 3.

`--name "exercise 1"`.

### 2. ★★ Картка користувача на `FutureBuilder`

Файл: `lib/lesson_29/user_card.dart`, `UserCard`. Завантаження саме тоді, коли треба: під час
появи, коли змінюється `userId`, за «Retry»; застаріла відповідь не показується.

`--name "exercise 2"`. Підказки: розділ «Баг: future створено в `build`»; який метод `State`
викликається, коли змінюються параметри віджета (урок 23); нюанс про `setState` і стрілку.

### 3. ★★ Ім'я користувача на Riverpod

Файл: `lib/lesson_29/user_name_view.dart`: `userNameProvider` (family) і `UserNameView`.
«Reload» і «Retry» залишають попереднє ім'я або помилку на екрані й додають
`LinearProgressIndicator`.

`--name "exercise 3"`. Підказки: таблиця refresh/reload; чим викликати повторне завантаження;
`isLoading` разом із `hasValue`/`hasError`. Подивися в тесті, як `ProviderScope` підміняє
репозиторій і вимикає повтори — урок 30 розбере це докладно.

### 4. ★★★ Спроєктуй: пошук із debounce

Файл: `lib/lesson_29/search.dart`: `SearchNotifier` і `SearchPanel`. Debounce 300 мс, порожній
запит очищає одразу, застарілі відповіді відкидаються, знищення провайдера скасовує очікування.

`--name "exercise 4"`. Підказки: розділ «Debounce»; лічильник поколінь; `AsyncValue.guard`
перетворює `Future` на `AsyncData` або `AsyncError` без `try`; `ref.mounted` після `await`.
Подумай, чому провайдер оголошено `autoDispose` і що від цього залежить.

### 5. ★★ Кнопка збереження

Файл: `lib/lesson_29/save_button.dart`, `SaveButton`: стани idle/saving/saved/failed,
захист від подвійного натискання, жодних помилок, якщо віджет зник під час збереження.

`--name "exercise 5"`. Підказки: закритий набір станів — enum (урок 12), а не кілька
`bool`; `onPressed: null` вимикає кнопку; де потрібен `mounted`, якщо `save` завершився помилкою.

## Далі

- [FutureBuilder](https://api.flutter.dev/flutter/widgets/FutureBuilder-class.html) — розділ
  «Managing the future».
- [StreamBuilder](https://api.flutter.dev/flutter/widgets/StreamBuilder-class.html).
- [Riverpod: автоматичні повтори](https://riverpod.dev/docs/concepts2/retry) — чому provider
  із помилкою спершу показує завантаження і як вимкнути повтори в тестах.
- [Riverpod: скасування роботи](https://riverpod.dev/docs/how_to/cancel) — як зупинити запит,
  коли provider більше ніхто не слухає.
- [Riverpod: auto-dispose](https://riverpod.dev/docs/concepts2/auto_dispose).

Перед наступним уроком переконайся, що:

- [ ] ніколи не створюєш `Future`, `Stream`, `Timer` у `build`;
- [ ] перевіряєш `mounted` (або `ref.mounted`) після кожного `await` перед зміною стану;
- [ ] умієш показати старі дані під час оновлення й розрізняєш refresh і reload;
- [ ] знаєш про автоматичні повтори в Riverpod 3 і вмієш їх налаштувати;
- [ ] скасовуєш таймери й підписки в `dispose`/`onDispose` і відкидаєш застарілі відповіді.
