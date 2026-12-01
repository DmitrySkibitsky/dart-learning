# 26. Riverpod

> **Після уроку ти зможеш:**
> - пояснити, що таке provider, контейнер і `ProviderScope`, і чим Riverpod відрізняється від
>   `InheritedWidget`, на якому він стоїть;
> - вибрати між `Provider`, `NotifierProvider`, `FutureProvider`, `StreamProvider` і
>   `AsyncNotifierProvider`;
> - правильно розставити `ref.watch`, `ref.read` і `ref.listen` і скоротити кількість rebuild через
>   `select`;
> - керувати часом життя: ліниве створення, `autoDispose`, `keepAlive`, `invalidate`,
>   параметри через `family`;
> - тестувати провайдери через `ProviderContainer.test` і підміняти залежності
>   `overrides`.
>
> **Треба знати:** `InheritedWidget` і `BuildContext` (урок 25), життєвий цикл `State`
> (23), незмінність і `==` (15), `Future` і `Stream` (17, 18), `enum` і `switch` (12, 14).
>
> Урок написано для `flutter_riverpod` 3.5 (`flutter_exercises/pubspec.yaml`). Riverpod 3.0
> вийшов у вересні 2025 року і багато що змінив: більшість статей і відповідей на форумах
> написано для 2.x, і вони використовують `StateProvider`, `StateNotifierProvider`,
> `AutoDisposeNotifier` або типи на кшталт `FutureProviderRef`, яких в основному API 3.x більше
> немає. Де це важливо, урок каже, що змінилося.

## Навіщо це

Урок 25 показав, як роздавати стан униз через `InheritedWidget`. На реальному
застосунку цьому підходу швидко бракує сил:

- кожне значення — свій клас-віджет, свій `of`, свій `StatefulWidget`-хост;
- провайдери залежать один від одного (кошик від каталогу, каталог від сесії) — порядок
  вкладеності доводиться будувати вручну, і він має збігатися з порядком залежностей;
- логіку не протестувати без дерева віджетів;
- асинхронні дані (завантаження, помилка, повтор) щоразу пишуться заново.

У Vue цю роль відіграє Pinia: store — глобальний об'єкт зі станом, геттерами і
діями, його можна використовувати з будь-якого компонента і тестувати окремо. Riverpod —
найближчий аналог у Flutter, із двома важливими відмінностями: провайдери **ліниві** і **можуть
помирати**, коли їх ніхто не слухає, а зв'язки між ними будуються тим самим механізмом
підписки, що й зв'язок віджета з provider.

| Pinia | Riverpod |
|---|---|
| `defineStore('cart', ...)` | `final cartProvider = NotifierProvider(...)` |
| `state` | `Notifier.state` (одне незмінне значення) |
| getters | похідні `Provider`, `select` |
| actions | методи `Notifier` |
| `storeToRefs` / читання в шаблоні | `ref.watch` |
| `watch(store.x, ...)`, `$subscribe` | `ref.listen` |
| `createPinia()` + `app.use(pinia)` | `ProviderScope` / `ProviderContainer` |
| `createTestingPinia`, `$patch` у тесті | `ProviderContainer.test(overrides: ...)` |

## Provider, контейнер, ProviderScope

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

final greetingProvider = Provider<String>((ref) => 'Hello');
```

**Provider** — це не значення, а *рецепт*: незмінний глобальний об'єкт, який
описує, як значення отримати. Глобальна змінна тут безпечна: у ній немає
стану, лише функція. Саме значення живе в **контейнері** (`ProviderContainer`) — словнику
«provider → його стан». Різні контейнери (два тести, два вікна) тримають різні значення
одного й того самого provider.

```dart
void main() {
  runApp(const ProviderScope(child: MyApp()));
}
```

`ProviderScope` створює контейнер і кладе його в дерево через `InheritedWidget` (урок 25).
`WidgetRef` у віджетах знаходить контейнер саме так — через `context`.

> 🔁 **У Vue:** provider ≈ визначення `defineStore`, контейнер ≈ екземпляр Pinia, який
> `app.use(pinia)` під'єднує до застосунку. У Pinia `useCartStore()` викликає store з
> активної Pinia; у Riverpod provider завжди читають *через* `ref`, прив'язаний до контейнера.

### Ref: доступ до інших провайдерів

Функція provider отримує `Ref`:

```dart
final cartTotalProvider = Provider<int>((ref) {
  final cart = ref.watch(cartProvider); // depends on cartProvider
  return cart.totalCount;
});
```

`ref.watch` усередині provider робить його **залежним**: коли `cartProvider` зміниться,
`cartTotalProvider` перерахується. Граф залежностей будується сам, за викликами `watch`, — і
про порядок «хто кого створює» думати не треба.

> ⚠️ **Нюанс.** У Riverpod 3 є лише один тип `Ref`. Підтипи з 2.x (`FutureProviderRef`,
> `AutoDisposeRef`, `ProviderRef<T>`) видалено, а `AutoDisposeNotifier` і `FamilyNotifier`
> злилися у звичайний `Notifier`.

## Види провайдерів

### Provider: обчислене значення

```dart
final greetingProvider = Provider<String>((ref) => 'Hello');
```

Лише читання. Для констант, сервісів (`Provider<UserRepository>`) і похідних значень,
обчислених з інших провайдерів (аналог getters у Pinia).

### NotifierProvider: стан із методами

```dart
class Counter extends Notifier<int> {
  @override
  int build() => 0; // the initial state

  void increment() => state++;
}

final counterProvider = NotifierProvider<Counter, int>(Counter.new);
```

- `build()` повертає початковий стан. Усередині можна `ref.watch` інші провайдери: якщо
  вони зміняться, `build` виконається знову і стан створиться заново.
- `state` — поточне значення. Присвоєння `state = ...` сповіщає підписників, якщо нове
  значення не `==` старому.
- Методи — «дії»: єдине місце, де стан змінюється.
- Ззовні: `ref.watch(counterProvider)` — значення, `ref.read(counterProvider.notifier)` —
  об'єкт `Counter` для виклику методів.

> 🔁 **У Pinia:** `state` — реактивний об'єкт, який можна мутувати (`this.count++`,
> `this.items.push(x)`) з будь-якого місця. У Riverpod `state` — одне незмінне значення, і
> замінити його можна лише присвоєнням зсередини `Notifier`. Мутація `state.add(x)` у списку
> нікого не сповістить: посилання те саме, `==` те саме.

> ⚠️ **Нюанс.** `StateProvider` і `StateNotifierProvider` з 2.x у Riverpod 3 перенесено в
> `package:flutter_riverpod/legacy.dart`. Новому коду вони не потрібні: `Notifier` замінює обидва.

### FutureProvider: асинхронне значення

```dart
final configProvider = FutureProvider<String>((ref) async {
  final response = await ref.watch(httpClientProvider).get(configUrl);
  return response.body;
});
```

Значення — `AsyncValue<String>`: sealed-клас із трьома станами (урок 11, 14):

```dart
return switch (ref.watch(configProvider)) {
  AsyncData(:final value) => Text(value),
  AsyncError(:final error) => Text('error: $error'),
  _ => const Text('loading…'), // AsyncLoading
};
```

> ⚠️ **Нюанс.** Якщо provider упав, а ти читаєш його не як `AsyncValue`, а напряму
> (`ref.read`/`ref.watch` синхронного `Provider`, який кинув), у 3.x виняток приходить
> обгорнутим у `ProviderException` (початковий — у його полі `exception`). `on StateError catch
> (e)` зі старого коду його не впіймає.

Зіставлення зі зразком (pattern matching) за `AsyncValue` — рекомендований у 3.x спосіб замість старого
`when(data:, error:, loading:)`. `AsyncValue.value` у 3.x повертає `null` і в разі помилки, а
`valueOrNull` видалено.

> ⚠️ **Нюанс.** У Riverpod 3 provider, що впав, **автоматично повторюється**: типово
> (`ProviderContainer.defaultRetry`) до 10 спроб із затримкою від 200 мс, яка подвоюється до
> 6,4 с, і поки тривають повтори, він вважається таким, що завантажується. Не повторюються помилки-баги (підкласи
> `Error`: `StateError`, `UnimplementedError`) і `ProviderException`; повторюються винятки
> (`Exception`) і все інше, що кинули. У віджет-тестах
> відкладений повтор — це таймер, що висить, і тест падає. Вимкни повтори для тестів:
> `ProviderScope(retry: (retryCount, error) => null, ...)` або той самий параметр у
> `ProviderContainer.test`.

### StreamProvider: потік значень

```dart
final clockProvider = StreamProvider<int>((ref) {
  return Stream.periodic(const Duration(seconds: 1), (i) => i);
});
```

Теж `AsyncValue`, але значення оновлюється з кожною подією. Riverpod сам підписується і
відписується (у 3.x він ще й ставить підписку на паузу, доки provider ніхто не слухає).
Це і є те, що ти писав вручну в уроці 23 (`LiveValue`), тільки поза деревом віджетів.

### AsyncNotifierProvider: асинхронний стан із методами

```dart
class Profile extends AsyncNotifier<String> {
  @override
  Future<String> build() => ref.watch(apiProvider).loadName();

  Future<void> rename(String name) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref.read(apiProvider).saveName(name));
  }
}

final profileProvider = AsyncNotifierProvider<Profile, String>(Profile.new);
```

`AsyncValue.guard` перетворює виняток на `AsyncError`, а результат — на `AsyncData`.

## ref.watch, ref.read, ref.listen

Це найважливіша відмінність уроку, і Riverpod її не пробачає.

| | Що робить | Де |
|---|---|---|
| `ref.watch(p)` | повертає значення **і підписується**: змінилося — перебудувати віджет / перерахувати provider | у `build` віджета, у функції provider, у `Notifier.build` |
| `ref.read(p)` | повертає значення **без підписки** | в обробниках подій і методах `Notifier` |
| `ref.listen(p, (prev, next) {})` | викликає колбек у разі зміни, **нічого не перебудовуючи** | у `build` віджета (для побічних ефектів: діалог, навігація, повідомлення), у provider |

```dart
class CounterLabel extends ConsumerWidget {
  const CounterLabel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(counterProvider); // rebuild when it changes
    ref.listen(counterProvider, (previous, next) {
      if (next == 10) debugPrint('ten'); // a side effect, no rebuild
    });
    return GestureDetector(
      onTap: () => ref.read(counterProvider.notifier).increment(), // one-off
      child: Text('$count'),
    );
  }
}
```

Чому так:

- **`watch` в обробнику** натискання створює підписку поза `build`: віджет почне
  перебудовуватися від provider, якого він не показує, а в `autoDispose`-provider
  час життя стане непередбачуваним. Документація `WidgetRef.watch` прямо називає це
  помилкою: «Don't use watch outside of the build method».
- **`read` у `build`** читає значення один раз: у разі зміни віджет не перебудується і
  показуватиме старе. Класична помилка «чому не оновлюється».
- **`listen` замість `watch`** для побічних ефектів: показувати діалог із `build` не можна
  (урок 22: `build` чистий), а `listen` викликає колбек поза фазою build, рівно один раз на
  зміну. `ref.listen` у `build` безпечний: Riverpod не дублює підписку під час rebuild.

Віджети отримують `WidgetRef` трьома способами:

- `ConsumerWidget` — `build(context, ref)` замість `StatelessWidget`;
- `ConsumerStatefulWidget` + `ConsumerState` — `ref` як поле `State`, доступне в
  `initState` (там — `ref.listenManual` або `ref.read`, але не `watch`);
- `Consumer(builder: (context, ref, child) => ...)` — точкова підписка всередині великого
  віджета, з параметром `child` для частини, яка не перебудовується (урок 22).

> 🔁 **У Vue:** `ref.watch` у `build` ≈ читання store в шаблоні або `computed`; `ref.listen`
> ≈ `watch(() => store.count, (next, prev) => ...)`; `ref.read` ≈ звернення до store в
> обробнику. Різниця в тому, що Vue відстежує читання сам і не дає «прочитати без
> підписки» помилково; у Riverpod вибір явний.

### select: підписка на частину

```dart
final count = ref.watch(cartProvider.select((cart) => cart.totalCount));
```

Віджет перебудовується лише тоді, коли змінився **результат функції** (за `==`), а не за
будь-якої зміни кошика. Застосування купона не зачіпає лічильник — лічильник не перебудовується.
Це аналог `InheritedModel` з уроку 25, лише без окремого класу на кожен аспект.

`select` працює і з `listen`: `ref.listen(cartProvider.select((c) => c.totalCount), ...)`
викликає колбек лише тоді, коли змінюється число.

> ⚠️ **Нюанс.** Функція в `select` має повертати значення з осмисленим `==`. Якщо вона
> повертає новий список (`cart.items.keys.toList()`), він завжди «не дорівнює» попередньому, і
> `select` нічого не заощаджує.

## Незмінний стан і copyWith

Riverpod 3 порівнює старий і новий стан через `==` і не сповіщає, якщо вони рівні.
Звідси правило: **стан — незмінні значення, зміна — новий об'єкт**.

```dart
class Todo {
  const Todo({required this.id, required this.title, this.done = false});

  final int id;
  final String title;
  final bool done;

  Todo copyWith({String? title, bool? done}) =>
      Todo(id: id, title: title ?? this.title, done: done ?? this.done);

  @override
  bool operator ==(Object other) =>
      other is Todo && other.id == id && other.title == title && other.done == done;

  @override
  int get hashCode => Object.hash(id, title, done);
}

class TodosNotifier extends Notifier<List<Todo>> {
  @override
  List<Todo> build() => const [];

  void toggle(int id) {
    state = [
      for (final todo in state)
        if (todo.id == id) todo.copyWith(done: !todo.done) else todo,
    ];
  }
}
```

Незмінність дає:

- сповіщення працюють (новий об'єкт ≠ старий);
- старе значення, яке слухач отримав як `previous`, не змінюється заднім числом;
- `select` і `==` порівнюють значення чесно;
- тести можуть тримати знімок стану і порівнювати його після дії.

> ⚠️ **Нюанс.** `List` у Dart порівнюється за ідентичністю. Новий список із тими самими елементами
> не `==` старому, тому «порожня» дія, яка створює список заново, однаково сповістить
> підписників. Якщо дія нічого не змінює — не чіпай `state`.

`copyWith` у реальних проєктах часто генерує `freezed` або його пишуть вручну; для порівняння за
значенням є ще записи (records, урок 14), у яких `==` за полями вбудовано.

## Час життя

### Лінивість

Provider нічого не робить, доки його не прочитали. Перевірено тестом (вправа 1):

```dart
final container = ProviderContainer.test();
// nothing has been built yet
container.read(doubledProvider); // log: doubled build, counter build
container.read(doubledProvider); // nothing: the value is cached
```

`doubledProvider` будується першим і в процесі `ref.watch(counterProvider)` будує
залежність.

### Перерахунок

Змінився `counterProvider` — залежні провайдери позначаються застарілими (їхній `onDispose`
викликається одразу), а перераховуються:

- **ліниво**, під час наступного читання, якщо їх ніхто не слухає;
- **у наступному такті event loop**, якщо їх слухають. Кілька змін поспіль дають один
  перерахунок: слухач `doubledProvider` після двох синхронних `increment()` отримає одне нове
  значення, а не два.

### autoDispose

```dart
final searchProvider = FutureProvider.autoDispose.family<List<String>, String>(
  (ref, query) => ref.watch(apiProvider).search(query),
);
```

Provider з `autoDispose` знищується, коли в нього не лишається слухачів (віджет зник з
екрана, підписку закрито); під час наступного читання він створюється заново. Без `autoDispose`
значення живе, доки живий контейнер. У 3.x те саме записується параметром:
`Provider<int>((ref) => 1, isAutoDispose: true)`.

Коли що:

- без `autoDispose` — глобальний стан застосунку: сесія, налаштування, кошик;
- з `autoDispose` — дані екрана, результати пошуку, усе, що з `family`: інакше кожен
  параметр, який будь-коли запитували, лишиться в пам'яті назавжди.

Керування часом життя всередині provider:

- `ref.onDispose(cb)` — звільнити ресурси (таймер, підписку, контролер);
- `ref.keepAlive()` — не знищувати, навіть якщо слухачів немає; повертає посилання, `close()`
  якого знову дозволяє знищення (наприклад, кеш на 30 секунд);
- `ref.invalidate(p)` / `container.invalidate(p)` — викинути значення: `onDispose`, потім
  перерахунок під час наступного читання (або одразу, якщо слухають);
- `ref.mounted` — чи ще живий цей екземпляр provider після `await` (аналог `mounted` у
  `State`, урок 23).

> 🔁 **У Pinia:** store живе, доки жива Pinia; видалити його можна лише `$dispose()`
> вручну. `autoDispose` — те, чого в Pinia немає: Riverpod рахує слухачів і звільняє
> пам'ять сам.

### family: provider із параметром

```dart
final userNameProvider = FutureProvider.autoDispose.family<String, int>((ref, id) {
  return ref.watch(userRepositoryProvider).fetchName(id);
});

// in a widget
ref.watch(userNameProvider(42));
```

`userNameProvider(42)` створює об'єкт provider для аргументу 42. Два виклики з рівними
аргументами дають **рівні** провайдери (`==`, хоча й не `identical`), і контейнер зберігає один
стан на аргумент. Тому аргумент мусить мати правильний `==`: число, рядок, запис,
`enum` або клас із перевизначеним `==`. Список як аргумент (`family<..., List<int>>`) —
помилка: кожен новий список — новий provider.

Для `Notifier` із параметром аргумент приходить у конструктор:

```dart
class TodoItem extends Notifier<String> {
  TodoItem(this.id);

  final int id;

  @override
  String build() => 'todo $id';
}

final todoItemProvider = NotifierProvider.family<TodoItem, String, int>(
  TodoItem.new,
);
```

### Пауза

У Riverpod 3 підписка віджета, якого не видно (вкладка `IndexedStack`, екран під
іншим у `Navigator`; Riverpod дізнається це через `TickerMode`), ставиться на паузу: provider,
який слухають лише такі віджети, не перераховується і не тримає стрим відкритим. Старі
статті про це не знають.

## Overrides і тести

### ProviderContainer.test

```dart
test('increment', () {
  final container = ProviderContainer.test();
  container.read(counterProvider.notifier).increment();
  expect(container.read(counterProvider), 1);
});
```

`ProviderContainer.test()` (з 3.0) створює контейнер і сам реєструє його `dispose` в
`addTearDown`. Логіку провайдерів тестують узагалі без віджетів. У віджет-тестах контейнер
під `ProviderScope` дістає `tester.container()`.

### Підміна залежностей

```dart
final userRepositoryProvider = Provider<UserRepository>(
  (ref) => throw UnimplementedError('override userRepositoryProvider'),
);

// main.dart
runApp(
  ProviderScope(
    overrides: [userRepositoryProvider.overrideWithValue(HttpUserRepository())],
    child: const MyApp(),
  ),
);

// a test
await tester.pumpWidget(
  ProviderScope(
    overrides: [userRepositoryProvider.overrideWithValue(FakeRepository())],
    child: const UserNameText(id: 1),
  ),
);
```

Provider-заглушка, який кидає без перевизначення, — частий прийом для того, що
створюється під час старту асинхронно (база даних, `SharedPreferences`) або має бути різним у
застосунку і тестах.

Види перевизначень (перевірено на 3.5):

| | Що підміняє |
|---|---|
| `p.overrideWithValue(v)` | значення `Provider` (для `FutureProvider`/`StreamProvider` — `AsyncValue`) |
| `p.overrideWith((ref) => ...)` | функцію provider; для `NotifierProvider` — фабрику notifier'а: `overrideWith(FakeCounter.new)` |
| `p.overrideWithBuild((ref, notifier) => 7)` | лише `build` у `Notifier`, методи лишаються справжніми |
| `family.overrideWith((ref, arg) => ...)` | функціональну сім'ю цілком |
| `notifierFamily.overrideWith2((arg) => ...)` | сім'ю `Notifier`'ів (`overrideWith` у неї в 3.2 позначено застарілим) |

Тип `Override` (наприклад, для параметра своєї функції-обгортки `host(..., overrides: ...)`)
експортується з `package:flutter_riverpod/misc.dart`, а не з основного імпорту.

> 🔁 **У Pinia:** `createTestingPinia({ initialState, stubActions })`. Overrides у Riverpod
> точніші: підміняється будь-який provider у графі, а ті, що від нього залежать, використовують підміну
> автоматично.

## Як це влаштовано всередині

1. **Контейнер** зберігає для кожного прочитаного provider `ProviderElement` — об'єкт із
   поточним станом, списком тих, кого він слухає, і тих, хто слухає його. Це окреме
   від дерева віджетів дерево (точніше, граф).
2. **`ref.watch(p)`** у provider `A`: знайти або створити елемент `p`, додати `A` до його
   слухачів, повернути значення. Саме так будується граф.
3. **Зміна** (`state = ...`): якщо нове значення не `==` старому, елемент сповіщає
   слухачів. Залежні провайдери позначаються застарілими і викликають `onDispose`; перерахунок
   планується на наступний такт, якщо в них є слухачі, або відкладається до читання.
4. **Віджети.** `ConsumerWidget` — це `StatefulWidget` під капотом; `WidgetRef` знаходить
   контейнер через `InheritedWidget` від `ProviderScope` (урок 25) і підписується на елементи
   провайдерів. Сповіщення викликає `markNeedsBuild` в елемента віджета — той самий механізм, що
   й у `setState`.
5. **autoDispose.** Коли кількість слухачів падає до нуля, елемент планує знищення
   (після поточного такту, щоб віджет, який переїхав в інше місце, встиг підписатися знову).

Чому спроєктовано так:

- **Provider-и — глобальні константи, стан — у контейнері.** Глобальні змінні
  дають доступ звідусіль і перевірку типів компілятором без `context`, а контейнер робить
  стан ізольованим: свій контейнер у кожного тесту.
- **Граф будується за `watch`, а не за вкладеністю віджетів.** Тому немає проблеми «provider
  вище чи нижче» і немає `ProviderNotFoundException`, як у пакеті `provider`.
- **Явні `watch`/`read`/`listen`** замість проксі, як у Vue: Dart компілюється AOT, без
  рефлексії, і явна підписка дешевша й передбачуваніша.

## Типові помилки

### read у build

```dart
final count = ref.read(counterProvider); // in build
```

Віджет показує перше значення і більше не оновлюється. У `build` — `watch`.

### watch в обробнику

```dart
onTap: () => ref.watch(counterProvider.notifier).increment(),
```

Підписка поза `build` (документація називає це помилкою); в обробниках — `read`.

### Мутація стану

```dart
void add(Todo todo) {
  state.add(todo); // the same list: nobody is notified
}
```

Якщо `state` — незмінний `const []`, це ще й `Unsupported operation: Cannot add to an
unmodifiable list`. Правильно: `state = [...state, todo];`.

### Побічний ефект у build

```dart
if (ref.watch(cartProvider).totalCount >= 10) showLimitDialog(context); // in build
```

`build` може виконатися багато разів; діалог відкриється багаторазово або під час збирання. Для
ефектів — `ref.listen`.

### family без autoDispose

`FutureProvider.family<User, int>` без `autoDispose`: кожен відкритий профіль лишається в
пам'яті назавжди. Майже завжди `family` йде з `autoDispose`.

### Аргумент family без ==

```dart
ref.watch(itemsProvider([1, 2, 3])); // a new list on every build
```

Кожен rebuild — новий provider, нове завантаження, нескінченний цикл «завантаження →
rebuild → завантаження». Аргумент — значення з `==`: запис `(1, 2)`, рядок, свій клас.

### Повтори, що висять у тестах

Тест `FutureProvider`, що впав, падає зі скаргою на таймер: Riverpod 3 планує повтор.
`retry: (retryCount, error) => null` у `ProviderScope` або `ProviderContainer.test`.

## Контрольні запитання

1. Чому провайдери можна оголошувати глобальними змінними й при цьому тестувати
   ізольовано? Де живе значення?
2. Як `WidgetRef` знаходить контейнер? Який механізм з уроку 25 для цього використовується?
3. Чим відрізняються `ref.watch`, `ref.read` і `ref.listen`? Для кожного назви місце, де він
   доречний, і місце, де він — помилка.
4. Передбач журнал:
   ```dart
   final container = ProviderContainer.test();
   container.read(doubledProvider);
   container.read(doubledProvider);
   ```
   (провайдери — як у вправі 1).
5. Слухач підписаний на `doubledProvider`. `increment()` викликали двічі поспіль. Скільки
   разів викличеться слухач і з якими значеннями? Чому?
6. Чому `state.add(todo)` у `Notifier<List<Todo>>` не оновлює інтерфейс? Як правильно?
7. Навіщо `select`? Наведи приклад, де він заощаджує rebuild, і приклад, де він марний.
8. Що робить `autoDispose`? Коли його не треба ставити, а коли без нього витік?
9. Чому аргумент `family` мусить мати правильний `==`? Що буде зі списком як
   аргументом?
10. Provider репозиторію кидає `UnimplementedError` без перевизначення. Навіщо так
    робити? Як підставити справжній репозиторій у застосунку і фейковий у тесті?
11. Чому віджет-тест із `FutureProvider`, що впав, може впасти через таймер і як це
    виправити?
12. Зістав із Pinia: state, getters, actions, `watch`, `createTestingPinia`. Де аналогія
    ламається?
13. Чим `ref.listen` у `build` кращий за виклик діалогу просто в `build` після `ref.watch`?
14. Що змінилося в Riverpod 3 порівняно з 2.x? Назви три речі, які зламають код зі
    старої статті.

## Вправи

Файли — у `flutter_exercises/lib/lesson_26/`, тести — у
`flutter_exercises/test/lesson_26_test.dart`. Тести логіки використовують
`ProviderContainer.test()`, віджет-тести — `ProviderScope` з `retry`, що вимикає повтори.

### Вправа 1 ★ — передбач, що зроблять провайдери

Файл `predict_providers.dart`. Три провайдери пишуть у журнал, коли будуються і
знищуються. Впиши журнал для п'яти сценаріїв: подвійне читання, зміна без слухачів і
читання після, значення, які отримає слухач після двох змін поспіль, `autoDispose`
без слухачів, `invalidate`.

`flutter test test/lesson_26_test.dart --name "exercise 1"`

Підказки: розділ «Час життя». Коли перераховується provider, якого ніхто не слухає?

### Вправа 2 ★★ — список справ на Notifier

Файл `todos.dart`. `Todo.copyWith`; `TodosNotifier` з `add`, `toggle`, `remove` (id зростають з
1 і не перевикористовуються; невідомий id лишає той самий список); похідні
`remainingCountProvider` і `visibleTodosProvider` за фільтром із `todoFilterProvider`.

`flutter test test/lesson_26_test.dart --name "exercise 2"`

Підказки: стан ніколи не мутується; `switch` за `TodoFilter`.

### Вправа 3 ★★ — асинхронна сім'я і підміна репозиторію

Файл `users.dart`. `userRepositoryProvider` кидає без перевизначення;
`userNameProvider(id)` завантажує ім'я з репозиторію, один раз на id, доки його слухають, і
забуває, коли не слухають; `UserNameText` показує `loading…`, ім'я або `error: ...`.

`flutter test test/lesson_26_test.dart --name "exercise 3"`

Підказки: `FutureProvider`, `autoDispose`, `family`, `switch` за `AsyncValue`. Тести
підставляють `FakeRepository` через `overrideWithValue`.

### Вправа 4 ★★★ — select і listen

Файл `cart.dart`. Спроєктуй `CartNotifier` (`add`, `applyCoupon`), `CartBadge` (показує
`N items` і перебудовується лише тоді, коли змінюється число) і `CartLimitWatcher` (викликає
`onLimitReached` щоразу, коли число переходить через `limit` знизу, і сам при цьому не
перебудовується).

`flutter test test/lesson_26_test.dart --name "exercise 4"`

Підказки: `select`; `ref.listen` отримує `previous` і `next`; що має бути в `build`, а
що — ні.

## Далі

- [Riverpod: Getting started](https://riverpod.dev/docs/introduction/getting_started).
- [What's new in Riverpod 3.0](https://riverpod.dev/docs/whats_new) — список змін
  відносно 2.x.
- [Riverpod: Testing](https://riverpod.dev/docs/how_to/testing) — `ProviderContainer.test`,
  overrides, віджет-тести.
- [Riverpod: auto dispose](https://riverpod.dev/docs/concepts2/auto_dispose) — час життя,
  `keepAlive`, `onDispose`.

Перед наступним уроком переконайся, що:

- [ ] розрізняєш provider (рецепт) і контейнер (значення);
- [ ] не замислюючись ставиш `watch` у `build`, `read` в обробниках, `listen` для ефектів;
- [ ] змінюєш стан лише присвоєнням нового незмінного значення;
- [ ] знаєш, коли потрібен `autoDispose`, і що аргумент `family` мусить мати `==`;
- [ ] можеш протестувати provider без віджетів і підмінити його залежність.
