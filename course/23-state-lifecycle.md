# 23. StatefulWidget і життєвий цикл State

> **Після уроку ти зможеш:**
> - назвати порядок викликів `createState` → `initState` → `didChangeDependencies` → `build`
>   і передбачити, які з них спрацюють за нової конфігурації, `setState`, зміни ключа,
>   переїзду з `GlobalKey` і видалення;
> - пояснити, що насправді робить `setState` і чому зміну поля без нього не видно;
> - правильно запускати й зупиняти таймери, підписки й контролери, зокрема під час зміни
>   параметрів віджета (`didUpdateWidget`);
> - безпечно продовжувати роботу після `await`: `mounted`, `context.mounted`;
> - зіставити хуки Vue (`onMounted`, `onUnmounted`, `watch`) з методами `State` і сказати, де
>   зіставлення не працює.
>
> **Треба знати:** три дерева і ключі (урок 22), `Future`, `async`/`await` і `Stream`
> (уроки 17, 18), event loop (16).

## Навіщо це

У Vue стан компонента реактивний: `const count = ref(0)` і `count.value++` — Vue сам
помітить зміну і перемалює рівно ті місця, які читали `count`. Хуки життєвого циклу
(`onMounted`, `onUnmounted`) — функції, які реєструються всередині `setup()`.

У Flutter немає автоматичного відстеження залежностей. Змінюваний стан живе в
окремому об'єкті `State`, а повідомити фреймворк «перебудуй мене» треба явно — `setState`.
Хуки — це методи `State`, які перевизначають, і їх більше, ніж у Vue: `didUpdateWidget` (нові
параметри від батька), `didChangeDependencies` (змінився `InheritedWidget`), `deactivate` і
`activate` (переїзд за `GlobalKey`).

Майже всі витоки й падіння у Flutter-застосунках — через неправильний життєвий цикл: таймер
не зупинено, підписку не скасовано, `setState` після `await` у вже видаленого віджета, старий
стрим і далі слухають після того, як батько передав новий. Цей урок — про те, де що
починати і де зупиняти.

## StatefulWidget: два класи замість одного

```dart
import 'package:flutter/widgets.dart';

class Counter extends StatefulWidget {
  const Counter({super.key, this.step = 1});

  final int step; // configuration from the parent, immutable

  @override
  State<Counter> createState() => _CounterState();
}

class _CounterState extends State<Counter> {
  int _count = 0; // mutable state, survives rebuilds

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => setState(() => _count += widget.step),
      child: Text('$_count'),
    );
  }
}
```

Навіщо два класи? З уроку 22: віджет — одноразовий незмінний опис, його створюють заново
під час кожного rebuild батька. Стан має жити довше, тому він в окремому об'єкті,
який належить елементу. `Counter` — це «пропси», `_CounterState` — «екземпляр
компонента з даними».

- `widget` усередині `State` — **поточний** віджет. Після rebuild батька елемент підміняє
  його на новий, тому `widget.step` завжди свіжий. Не копіюй параметри віджета в поля
  `State` в `initState`, якщо не готовий сам стежити за їхньою зміною (розділ про
  `didUpdateWidget`).
- `context` усередині `State` — елемент (урок 25). Він доступний від моменту монтування до
  `dispose`.
- Клас `State` приватний (`_CounterState`), а `createState` повертає `State<Counter>`: так
  лінтер `library_private_types_in_public_api` з `flutter_lints` не свариться, і ззовні ніхто
  не покладається на внутрішню будову.

> 🔁 **У Vue:** `defineProps` ≈ поля `StatefulWidget`, `ref`/`reactive` у `setup` ≈ поля
> `State`. Різниця: у Vue пропси і стан живуть в одному екземплярі компонента, а у Flutter
> пропси — це окремий об'єкт, який підміняється цілком.

## Життєвий цикл крок за кроком

Нижче — порядок викликів, знятий зі справжнього фреймворку (вправа 1 відтворює кожен
рядок). `LifecycleProbe` пише в журнал ім'я кожного методу; його `build` читає
`Directionality.of(context)`.

| Що сталося | Виклики |
|---|---|
| Перша поява в дереві | `createState`, `initState`, `didChangeDependencies`, `build` |
| Батько перебудувався, новий об'єкт віджета того самого типу і ключа | `didUpdateWidget`, `build` |
| `setState` | `build` |
| Змінився `InheritedWidget`, від якого залежить `build`, сам віджет той самий | `didChangeDependencies`, `build` |
| Змінився ключ | `deactivate`, новий `createState`, `initState`, `didChangeDependencies`, `build`, старий `dispose` |
| Переїзд під іншого батька з тим самим `GlobalKey` | `deactivate`, `activate`, `didUpdateWidget`, `didChangeDependencies`, `build` |
| Видалення з дерева | `deactivate`, `dispose` |

Розберімо кожен метод.

### createState

Викликається під час створення елемента, один раз на елемент. Лише створює об'єкт `State`:
`context` і `widget` ще не під'єднані. Лінтер `no_logic_in_create_state` забороняє тут
логіку: передавати параметри в конструктор `State` теж не треба — вони доступні через
`widget`.

### initState

Один раз, одразу після того як `State` під'єднали до елемента. `widget` і `context` уже є,
`mounted == true`. Тут починають усе, що живе стільки ж, скільки віджет:

- створюють контролери (`AnimationController`, `ScrollController`, `TextEditingController`,
  `FocusNode`);
- підписуються на стрими і `Listenable`;
- запускають таймери;
- запускають завантаження даних (зберігши `Future` у полі, урок 29).

Обов'язково першим викликати `super.initState()`.

Не можна: читати `InheritedWidget` через `of(context)`. Фреймворк перевіряє це і кидає:

```
dependOnInheritedWidgetOfExactType<Directionality>() or dependOnInheritedElement() was called
before _InitBadState.initState() completed.
```

Причина: підписка на `InheritedWidget` має оновлюватися, а `initState` удруге не
викличеться. Якщо ініціалізація залежить від теми, локалі чи provider — роби її в
`didChangeDependencies`.

`setState` в `initState` помилки не спричиняє, але не має сенсу: `build` і так буде викликано одразу
після. Просто присвой поле.

### didChangeDependencies

Викликається одразу після `initState` і потім — щоразу, коли змінився `InheritedWidget`,
на який `State` підписався через `dependOnInheritedWidgetOfExactType` (тобто через
`Theme.of(context)`, `MediaQuery.of(context)` і подібні). Після нього завжди йде `build`.

Потрібен рідко: `build` і так перебудовується, коли змінюються залежності. Застосування — дорога
робота, яка залежить від `InheritedWidget` і яку не хочеться робити в кожному `build`
(наприклад, перезавантажити картинку під новий `devicePixelRatio` або створити заново об'єкт під нову
локаль).

### build

Опис інтерфейсу за поточними `widget` і полями `State`. Може викликатися дуже часто і будь-
якої миті; має бути чистим: без побічних ефектів, запитів, підписок, `setState`.

### didUpdateWidget

Батько перебудувався і дав елементу новий об'єкт віджета того самого типу і ключа. Аргумент —
**старий** віджет, `widget` — уже новий. Після нього завжди йде `build`, тому `setState`
тут не потрібен.

Це місце, де реагують на зміну параметрів, якщо від них залежить щось довгоживуче:

```dart
@override
void didUpdateWidget(LiveValue oldWidget) {
  super.didUpdateWidget(oldWidget);
  if (widget.stream != oldWidget.stream) {
    _subscription?.cancel();
    _subscribe(); // listen to the new stream
  }
}
```

> ⚠️ **Нюанс.** `didUpdateWidget` викликається під час *кожного* rebuild батька, навіть якщо
> параметри не змінилися (батько створив новий об'єкт із тими самими полями). Тому завжди
> порівнюй старе і нове значення, а не перезапускай усе підряд.

> ⚠️ **Нюанс.** Якщо віджет — той самий *об'єкт* (`const` або переданий згори), `updateChild`
> пропускає елемент, і `didUpdateWidget` не викликається (рядок «Змінився `InheritedWidget`»
> у таблиці). У debug-збірці два однакові `const`-вирази в різних рядках коду — різні
> об'єкти (урок 22, нюанс про `--track-widget-creation`).

> 🔁 **У Vue:** `watch(() => props.stream, (next, prev) => ...)`. Відмінність: Vue викликає
> watcher лише за реальної зміни (порівняння через `Object.is`), а `didUpdateWidget` —
> завжди, і порівняння — твоя турбота.

### setState

```dart
void setState(VoidCallback fn)
```

Що робить насправді (за вихідним кодом `State.setState`):

1. Перевіряє, що `State` змонтовано (інакше помилка `setState() called after dispose()`).
2. Синхронно викликає `fn`.
3. Перевіряє, що `fn` не повернув `Future` (інакше помилка
   `setState() callback argument returned a Future.`): `setState(() async {...})` — часта
   помилка, зміни всередині після `await` не потраплять у кадр.
4. Викликає `_element!.markNeedsBuild()`: елемент позначається брудним, рушій просять намалювати
   кадр.

І все. Жодного порівняння старого і нового стану, жодного перемальовування просто зараз.
`build` виконається у фазі build наступного кадру, один раз, скільки б `setState` не було
викликано (урок 22).

Звідси два наслідки, перевірені тестом:

```dart
state.n = 5;          // a field changed, nobody was told
await tester.pump();  // the screen still shows the old value

state.n++;
state.setState(() {}); // the same as setState(() => n++)
// the screen is unchanged until the next frame
await tester.pump();   // now it shows 6
```

Колбек потрібен не фреймворку, а читачеві: він показує, яка зміна вимагає rebuild.
Технічно `setState(() {})` після зміни рівнозначний.

> 🔁 **У Vue:** реактивність Vue — це проксі, які записують, хто що читав, і під час запису
> оновлюють лише залежні ефекти. `setState` — грубіший і простіший: «увесь мій `build` застарів».
> Дрібність оновлень у Flutter досягається тим, що ти ділиш інтерфейс на маленькі
> віджети, кожен зі своїм `State`, і тим, що `build` дешевий (урок 22). Найближчий аналог
> реактивного `ref` — `ValueNotifier` з `ValueListenableBuilder`, а для стану застосунку —
> Riverpod (урок 26).

### deactivate і activate

`deactivate` — елемент вийняли з дерева. Це ще не кінець: якщо в цьому ж кадрі віджет із тим
самим `GlobalKey` з'явиться в іншому місці, елемент вставлять туди, і буде викликано `activate`. Якщо
ні — наприкінці кадру буде `dispose`.

Для звичайного коду обидва методи майже не потрібні. `deactivate` використовують, коли треба відв'язатися від
чогось, що залежить від положення в дереві (наприклад, від предка, знайденого через `context`),
а `activate` — щоб прив'язатися знову.

### dispose

Останній виклик: елемент остаточно видалено, `State` більше ніколи не використовуватиметься.
Тут зупиняють усе, що почали в `initState`: скасовують таймери й підписки, викликають
`dispose()` у контролерів, знімають слухачів. `super.dispose()` — останнім.

Після `dispose` `mounted == false`, а `setState` кидає помилку:

```
setState() called after dispose(): _LateState#690a5(lifecycle state: defunct, not mounted)
This error happens if you call setState() on a State object for a widget that no longer appears
in the widget tree (e.g., whose parent widget no longer includes the widget in its build). ...
```

> 🔁 **У Vue:** `onUnmounted`. Важлива відмінність: Vue сам зупиняє `watch` і `computed`,
> створені в `setup`, а Flutter нічого не зупиняє за тебе. Кожна підписка — твоя
> відповідальність.

## Де починати і де зупиняти

Правило: **що почато в `initState`, закінчується в `dispose`; що залежить від параметра
віджета, перезапускається в `didUpdateWidget`**.

### Таймер

```dart
class _CountdownState extends State<Countdown> {
  Timer? _timer;
  late int _left;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(Countdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.seconds != oldWidget.seconds) _start();
  }

  void _start() {
    _timer?.cancel();
    _left = widget.seconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _left--);
      if (_left == 0) timer.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Text('$_left');
}
```

Без `cancel` у `dispose` таймер і далі тікатиме після видалення віджета й викличе `setState`
у мертвого `State`. У тестах `flutter_test` таке ловиться одразу: після тесту він перевіряє, що
таймерів не лишилося, і падає з `A Timer is still pending even after the widget tree was
disposed.`

### Підписка на стрим

```dart
StreamSubscription<int>? _subscription;

void _subscribe() {
  _subscription = widget.stream.listen((value) {
    setState(() => _value = value);
  });
}

@override
void dispose() {
  _subscription?.cancel();
  super.dispose();
}
```

Для простого відображення останнього значення є готовий `StreamBuilder`: він робить рівно
це (підписка, повторна підписка в `didUpdateWidget`, скасування в `dispose`). Написати це вручну один
раз (вправа 3) корисно, щоб розуміти, що `StreamBuilder` робить за тебе, і не
створювати стрим просто в `build`: `StreamBuilder(stream: repo.watch())` у `build` дає новий
стрим під час кожного rebuild і, отже, повторну підписку.

### Контролери

Контролер — змінюваний об'єкт, який тримає ресурси (тікер, слухачів, нативні
канали). Створюється в `initState` (або просто в ініціалізаторі поля, це теж виконується один
раз), знищується в `dispose`:

```dart
class _PulseState extends State<Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this, // the State provides the ticker, muted when the route is hidden
    duration: const Duration(seconds: 1),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(opacity: _controller, child: widget.child);
  }
}
```

`late final` з ініціалізатором — ліниве поле: об'єкт створюється під час першого звернення (у
першому `build`), один раз. `SingleTickerProviderStateMixin` дає `State` змогу створювати
`Ticker` — джерело сигналів кадру для анімації, яке саме вимикається, коли віджет не
видно (`TickerMode`).

> ⚠️ **Нюанс.** Контролер, отриманий *від батька* через параметр віджета, ти не створював —
> тож і не знищуй: `dispose` викликає той, хто створив. Якщо параметр може змінитися
> (`widget.controller != oldWidget.controller`), у `didUpdateWidget` зніми слухача зі старого
> і повісь на новий.

### Щось після першого кадру

`initState` виконується **до** першого `build`: віджета ще немає на екрані, розмірів немає.
Якщо треба зробити щось після того, як кадр намальовано (виміряти розмір, прокрутити список,
запросити фокус), заплануй колбек:

```dart
@override
void initState() {
  super.initState();
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
  });
}
```

> 🔁 **У Vue:** `onBeforeMount` ≈ `initState` (даних ще немає на екрані), `onMounted` ≈
> `initState` + `addPostFrameCallback` (DOM уже вставлено). Новачки з Vue часто вважають
> `initState` еквівалентом `onMounted` і дивуються, що розміри недоступні.

## Асинхронні розриви і mounted

```dart
Future<void> _save() async {
  setState(() => _status = _SaveStatus.saving);
  await widget.onSave(); // the gap: anything can happen here
  setState(() => _status = _SaveStatus.saved); // the State may already be disposed
}
```

Між `await` і наступним рядком минає скільки завгодно часу: користувач міг піти з
екрана, батько міг прибрати віджет. Тоді другий `setState` кине `setState() called after
dispose()`. Перевірка:

```dart
await widget.onSave();
if (!mounted) return;
setState(() => _status = _SaveStatus.saved);
```

`mounted` — це просто `_element != null`. `State` отримує елемент під час створення і втрачає його
під час `dispose`. Видалений `State` ніколи не повертається в дерево, тому перевірка після
`await` надійна.

Те саме стосується `context` після `await`: `Navigator.of(context)`, `Theme.of(context)`
після розриву можуть звернутися до вже демонтованого елемента. Лінтер
`use_build_context_synchronously` (його ввімкнено у `flutter_lints`) підсвічує такі місця.
Усередині `State` перевіряють `mounted`, у функції, якій передали `BuildContext`, —
`context.mounted` (з Flutter 3.7). Докладніше — в уроці 25.

> ⚠️ **Нюанс.** `mounted` рятує від помилки, але не від зайвої роботи: запит однаково
> виконався до кінця. Якщо роботу можна скасувати (підписка, таймер, операція, що скасовується),
> краще скасувати її в `dispose`, а перевірку `mounted` залишити для того, що скасувати не можна
> (звичайний `Future`).

> 🔁 **У Vue:** та сама ситуація (`await` в обробнику, компонент тим часом
> демонтовано) зазвичай мовчазна: присвоєння в `ref` демонтованого компонента не
> спричиняє помилки, просто його більше ніхто не малює. Flutter у debug гучно падає — це
> допомагає знайти роботу, яка пережила екран.

## Як це влаштовано всередині

`StatefulElement` — елемент для `StatefulWidget`. Спрощено:

```dart
class StatefulElement extends ComponentElement {
  StatefulElement(StatefulWidget widget)
    : _state = widget.createState(), // createState
      super(widget) {
    _state._element = this;
    _state._widget = widget;
  }

  // mount -> _firstBuild:
  //   state.initState();
  //   state.didChangeDependencies();
  //   rebuild() -> build()

  // update(newWidget):
  //   final old = state._widget; state._widget = newWidget;
  //   state.didUpdateWidget(old);
  //   rebuild() -> build()

  // unmount: state.dispose(); state._element = null;
}
```

З цієї моделі виводяться всі рядки таблиці:

- `createState` викликається в **конструкторі** елемента — тому під час зміни ключа новий
  `State` створюється одразу (у фазі build), а старий `dispose` викликається наприкінці кадру, коли
  демонтуються неактивні елементи. Звідси порядок «новий `initState` раніше за старий
  `dispose`». Не розраховуй, що старий `State` звільнив ресурс (файл, порт, глобальний
  слухач) на момент `initState` нового.
- `didChangeDependencies` викликається, якщо під час оновлення елемента в нього виставлено прапорець «мої
  залежності змінилися». Прапорець ставить `InheritedElement`, коли його віджет змінився і
  `updateShouldNotify` повернув `true` (урок 25), а також `activate` — після переїзду
  залежності могли стати іншими.
- `mounted` — це `_element != null`, а `unmount` обнуляє посилання.

І чому життєвий цикл влаштований так, а не як у Vue:

- **Немає компілятора шаблонів і проксі.** Dart компілюється AOT, і Flutter не використовує
  рефлексію; відстежувати читання полів, як проксі Vue, нема чим. Явний `setState` — дешевий і
  передбачуваний механізм.
- **Rebuild дешевий**, тому груба гранулярність «перебудуй увесь `build`» на практиці
  швидка, якщо віджети маленькі.
- **Переїзди за `GlobalKey`** потребують проміжного стану «вийнятий, але ще живий» — звідси
  `deactivate`/`activate`, яких немає у Vue (крім `<KeepAlive>` з
  `onDeactivated`/`onActivated`, і то з іншої причини).

## Типові помилки

### Робота в build замість initState

```dart
@override
Widget build(BuildContext context) {
  final subscription = widget.stream.listen(print); // a new subscription per rebuild
  return const SizedBox();
}
```

Кожен rebuild — нова підписка, старі не скасовуються. Підписки — в `initState`,
скасування — в `dispose`.

### Параметр скопійовано в initState і забуто

```dart
late int _left;

@override
void initState() {
  super.initState();
  _left = widget.seconds;
}
// no didUpdateWidget
```

Батько передав нове значення `seconds` — екран показує старе, бо `initState`
удруге не викликається. Або читай `widget.seconds` просто в `build`, або обробляй зміну в
`didUpdateWidget`.

### async-колбек у setState

```dart
setState(() async {
  _items = await repository.load();
});
```

Помилка `setState() callback argument returned a Future.` Правильно: спершу `await`, потім
перевірка `mounted`, потім синхронний `setState`.

### setState після await без перевірки

`setState() called after dispose()` у логах — ознака того, що асинхронна робота пережила
віджет. Додай `if (!mounted) return;` після кожного `await`, а краще — скасовуй роботу в
`dispose`.

### Не викликано super

`super.initState()` — першим рядком, `super.dispose()` — останнім. Анотація
`@mustCallSuper` на цих методах змушує аналізатор попередити
(`must_call_super`), якщо виклик забуто.

### dispose чужого контролера

```dart
@override
void dispose() {
  widget.controller.dispose(); // created by the parent, not by this State
  super.dispose();
}
```

Батько й далі користуватиметься знищеним контролером. Знищує той, хто створив.

## Контрольні запитання

1. Чому `StatefulWidget` має два класи? Що було б, якби змінюваний стан жив у
   полях самого віджета?
2. Перелічи виклики під час першої появи віджета в дереві, по порядку.
3. Батько перебудувався і створив `Counter(step: 1)` — точнісінько такий, як минулого разу.
   Які методи `State` викличуться? Як зробити, щоб не викликався жоден?
4. Що робить `setState`, крок за кроком? Коли виконається `build`?
5. Передбач, що покаже екран:
   ```dart
   onTap: () {
     _count++;
     setState(() {});
     _count++;
   }
   ```
6. Чому `Theme.of(context)` не можна викликати в `initState`, а в `didChangeDependencies` можна?
7. Віджету змінили ключ. Що станеться зі старим `State`, і в якому порядку відносно
   `initState` нового?
8. Знайди помилку:
   ```dart
   class _ClockState extends State<Clock> {
     @override
     void initState() {
       super.initState();
       Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
     }

     @override
     Widget build(BuildContext context) => Text('${DateTime.now()}');
   }
   ```
9. Віджет отримує `Stream<int>` параметром і підписується в `initState`. Батько передав
   інший стрим. Що побачить користувач, якщо не перевизначити `didUpdateWidget`?
10. Навіщо перевіряти `mounted` після `await`? Чому перевірки достатньо, тобто чому
    видалений `State` не може «повернутися»?
11. Чим `initState` відрізняється від `onMounted` у Vue? Як отримати поведінку `onMounted`?
12. Коли викликаються `deactivate` і `activate`? Чому у Vue немає прямого аналога?
13. Контролер прийшов від батька параметром. Хто має викликати його `dispose`? Що робити в
    `didUpdateWidget`?
14. Чому `didUpdateWidget` викликається навіть тоді, коли параметри не змінилися, а watcher у
    Vue — ні?

## Вправи

Файли — у `flutter_exercises/lib/lesson_23/`, тести — у
`flutter_exercises/test/lesson_23_test.dart`.

### Вправа 1 ★ — передбач порядок викликів

Файл `predict_lifecycle.dart`. `LifecycleProbe` пише в `lifecycleLog` ім'я кожного методу
життєвого циклу. Для семи кроків (монтування, нова конфігурація, `setState`, зміна
`Directionality`, зміна ключа, переїзд з `GlobalKey`, видалення) впиши, що з'явиться в журналі.
Спершу дай відповідь, не дивлячись у таблицю уроку, потім перевір.

`flutter test test/lesson_23_test.dart --name "exercise 1"`

Підказки: який із трьох результатів `updateChild` (урок 22) відбувається на кожному кроці? Де
створюється `State` нового елемента і коли демонтується старий?

### Вправа 2 ★★ — зворотний відлік

Файл `countdown.dart`. `Countdown(seconds: N, onDone: ...)` показує секунди, що лишилися,
раз на секунду зменшує їх до `0`, там зупиняється й один раз викликає `onDone`. Якщо
батько передав інше `seconds`, відлік починається заново з нового значення; якщо те саме —
триває далі. Жоден таймер не переживає віджет.

`flutter test test/lesson_23_test.dart --name "exercise 2"`

Підказки: `Timer.periodic` з `dart:async`. У тестах час віртуальний:
`tester.pump(const Duration(seconds: 1))` зсуває годинник, і спрацьовують таймери. Що робити з
`seconds: 0`?

### Вправа 3 ★★ — значення зі стриму

Файл `live_value.dart`. `LiveValue(stream: ...)` показує `waiting`, доки стрим нічого не
надіслав, потім `value: N`. Коли батько змінює стрим — відписатися від старого, показати
`waiting`, слухати новий. Під час видалення — відписатися. Не використовуй `StreamBuilder`.

`flutter test test/lesson_23_test.dart --name "exercise 3"`

Підказки: `StreamSubscription` з `listen`, `cancel()`. Тест перевіряє
`StreamController.hasListener`. Подія стриму приходить у microtask, а rebuild — у
наступному кадрі, тому тест після `add` викликає `pumpAndSettle`.

### Вправа 4 ★★★ — кнопка через асинхронний розрив

Файл `save_button.dart`. Спроєктуй `SaveButton(onSave: ...)`: текст `save`; після натискання
`saving…`, доки виконується `onSave`; потім `saved` або `failed`, якщо `onSave` кинув
виняток. Натискання під час збереження ігноруються, після завершення можна зберегти знову.
Якщо кнопку прибрали з дерева, поки триває збереження, завершення не має спричинити помилку.

`flutter test test/lesson_23_test.dart --name "exercise 4"`

Підказки: стан кнопки — закритий набір значень; згадай урок 12 і зроби його `enum` з
підписом у полі. Розділ «Асинхронні розриви і mounted».

## Далі

- [`State` class](https://api.flutter.dev/flutter/widgets/State-class.html) — опис
  життєвого циклу в документації API.
- [`StatefulWidget`](https://api.flutter.dev/flutter/widgets/StatefulWidget-class.html) —
  розділ про продуктивність stateful-віджетів.
- [`State.setState`](https://api.flutter.dev/flutter/widgets/State/setState.html).
- [Adding interactivity](https://docs.flutter.dev/ui/interactivity) — де зберігати стан:
  у самому віджеті, у батьківському чи змішано.

Перед наступним уроком переконайся, що:

- [ ] можеш напам'ять написати таблицю викликів для монтування, `setState`, нової
  конфігурації і видалення;
- [ ] знаєш, що `setState` лише позначає елемент, а не перемальовує;
- [ ] для таймера, підписки і контролера знаєш, де почати, де перезапустити і де
  зупинити;
- [ ] після кожного `await` у `State` перевіряєш `mounted`.
