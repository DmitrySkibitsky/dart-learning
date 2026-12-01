# 25. InheritedWidget і BuildContext

> **Після уроку ти зможеш:**
> - пояснити, що таке `BuildContext` насправді і чому від того, *який* `context` ти
>   передав, залежить результат;
> - написати свій `InheritedWidget` з `of`/`maybeOf` і правильним `updateShouldNotify`;
> - вибрати між `dependOnInheritedWidgetOfExactType` і `getInheritedWidgetOfExactType` і
>   передбачити, хто перебудується;
> - зрозуміти, чому `Theme.of(context)` у `build` перебудовує віджет, коли змінюється тема;
> - знайти й виправити «context не звідти»: вище за provider, в `initState`, після `await`.
>
> **Треба знати:** три дерева (урок 22), життєвий цикл `State`, `didChangeDependencies`,
> `mounted` (урок 23).

## Навіщо це

У Vue, щоб передати дані глибоко вниз в обхід проміжних компонентів, є
`provide`/`inject`:

```js
// ancestor
provide('theme', themeRef)
// any descendant
const theme = inject('theme')
```

Якщо `themeRef` — реактивний `ref`, нащадки, які його читають, оновляться, коли він зміниться.

У Flutter те саме завдання розв'язує `InheritedWidget`. На ньому побудовано майже все, що ти
викликаєш як `X.of(context)`: `Theme.of`, `MediaQuery.of`, `Directionality.of`,
`Navigator.of`, `Localizations.of`, `DefaultTextStyle.of`. І Riverpod (урок 26) зберігає свій
контейнер в `InheritedWidget` під `ProviderScope`. Зрозуміти його — означає зрозуміти, як дані
течуть деревом і чому віджет перебудовується «сам».

## BuildContext — це Element

```dart
@override
Widget build(BuildContext context) { ... }
```

`BuildContext` — абстрактний клас, і єдина його реалізація у фреймворку — `Element`.
Об'єкт, який приходить у `build`, — це елемент цього віджета, його місце в дереві (урок 22).
Інтерфейс `BuildContext` навмисно вузький: він дає змогу шукати предків і підписуватися на них, але не
дає вручну перебудовувати чи переміщати елемент.

Звідси головний наслідок: **усе, що шукається через `context`, шукається вгору від місця цього
елемента**. Два віджети з однаковим кодом `build` у різних місцях дерева отримають різні
відповіді на `Theme.of(context)`: у кожного свої предки.

Що вміє `context`:

| Метод | Що робить | Вартість |
|---|---|---|
| `dependOnInheritedWidgetOfExactType<T>()` | найближчий `T` вище **і підписка** на нього | O(1) |
| `getInheritedWidgetOfExactType<T>()` | найближчий `T` вище, **без підписки** | O(1) |
| `findAncestorWidgetOfExactType<T>()` | найближчий предок-віджет типу `T` (будь-який) | O(глибина) |
| `findAncestorStateOfType<T>()` | найближчий `State` типу `T` | O(глибина) |
| `findRenderObject()` | render-об'єкт цього елемента або найближчого нащадка | — |
| `mounted` | чи цей елемент ще в дереві (з Flutter 3.7) | O(1) |

Чому пошук `InheritedWidget` — O(1): кожен елемент під час монтування отримує від батька
словник «тип → найближчий `InheritedElement`» (`PersistentHashMap<Type, InheritedElement>`;
незмінний, зі спільними частинами, тому копіювати його дешево). `InheritedElement` додає до
словника себе. Пошук — одне звернення до словника, без підйому деревом.

> 🔁 **У Vue:** `inject` теж шукає вгору ланцюжком `provides` (вони успадковуються через
> прототипи об'єктів — теж практично O(1)). Ключ у Vue — рядок або `Symbol`, у Flutter —
> **тип** віджета. Тому для свого значення потрібен свій клас, а не просто ключ.

## InheritedWidget: provide

```dart
import 'package:flutter/widgets.dart';

class CounterScope extends InheritedWidget {
  const CounterScope({
    super.key,
    required this.count,
    required this.increment,
    required super.child,
  });

  final int count;
  final VoidCallback increment;

  static CounterScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CounterScope>();

  static CounterScope of(BuildContext context) {
    final scope = maybeOf(context);
    if (scope == null) {
      throw FlutterError(
        'CounterScope.of() was called with a context that has no '
        'CounterScope above it.',
      );
    }
    return scope;
  }

  @override
  bool updateShouldNotify(CounterScope oldWidget) => count != oldWidget.count;
}
```

Три частини цього шаблону:

1. **Поля** — дані, які роздаються вниз. `InheritedWidget` — теж віджет, тому
   незмінний: нові дані приходять новим об'єктом `CounterScope` під час rebuild того,
   хто його створює.
2. **`of` і `maybeOf`** — угода Flutter. `of` для випадків, коли provider мусить бути
   (помилка — баг програміста, повідомлення має сказати, чого бракує); `maybeOf` — коли
   його відсутність нормальна. Сам `dependOnInheritedWidgetOfExactType` повертає `T?`.
3. **`updateShouldNotify(oldWidget)`** — викликається, коли на місці старого `CounterScope`
   з'явився новий. `true` — усіх підписників буде перебудовано; `false` — нікого. Це **єдиний**
   фільтр сповіщень, і він твій.

Чому `updateShouldNotify` порівнює лише `count`, а не `increment`? Той, хто створює
`CounterScope`, зазвичай передає замикання `() => setState(...)`, а замикання створюється заново
під час кожного `build` і не дорівнює старому. Якщо порівнювати його, підписники перебудовуватимуться
на кожен rebuild provider, навіть коли число не змінювалося. Порівнюй те, що підписники
*показують*.

> ⚠️ **Нюанс.** Якщо поле — змінюваний об'єкт (список, який мутують на місці),
> `updateShouldNotify` порівняє той самий об'єкт сам із собою і поверне `false`. Тому в
> `InheritedWidget` кладуть незмінні значення (урок 15) або ідентифікатор версії.

### Хто тримає стан

`InheritedWidget` сам нічого не зберігає між кадрами: він незмінний. Змінюване значення
живе в `State` вище, а `InheritedWidget` роздає його знімок:

```dart
class CounterHost extends StatefulWidget {
  const CounterHost({super.key, this.initial = 0, required this.child});

  final int initial;
  final Widget child;

  @override
  State<CounterHost> createState() => _CounterHostState();
}

class _CounterHostState extends State<CounterHost> {
  late int _count = widget.initial;

  @override
  Widget build(BuildContext context) {
    return CounterScope(
      count: _count,
      increment: () => setState(() => _count++),
      child: widget.child, // the same object on every build: not rebuilt
    );
  }
}
```

Подивися на `child: widget.child`. Під час `setState` хост перебудовується і створює новий
`CounterScope`, але його дитина — той самий об'єкт, що прийшов від батька хоста. `updateChild`
бачить ідентичний віджет і пропускає піддерево (урок 22). Перебудуються **лише підписники**:
їх позначив `InheritedElement`. Це і є точкове оновлення, заради якого все задумано.

Якби хост будував піддерево сам (`child: Column(children: [...])` просто в `build`), усе
піддерево перебудовувалося б під час кожного `setState`, і `InheritedWidget` не дав би виграшу.

> 🔁 **У Vue:** `provide('counter', { count: readonly(count), increment })` у `setup` —
> один раз, а реактивність доставить зміни. У Flutter provider «передоставляє» нове
> значення під час кожного свого rebuild, а фільтр «чи змінилося» — `updateShouldNotify`.
> Аналог `readonly` не потрібен: віджет і так незмінний, змінювати значення можна лише через
> передану функцію.

## dependOn vs getInherited: inject з підпискою і без

```dart
final score = context.dependOnInheritedWidgetOfExactType<Score>()!; // subscribe
final score = context.getInheritedWidgetOfExactType<Score>()!;      // just read
```

`dependOnInheritedWidgetOfExactType` робить дві речі: знаходить віджет і **реєструє
залежність**: `InheritedElement` запам'ятовує елемент-читач у своїй множині
`_dependents`. Коли `Score` замінюють новим і `updateShouldNotify` повертає `true`, кожен
залежний елемент отримує `didChangeDependencies` і позначається брудним.

`getInheritedWidgetOfExactType` лише знаходить. Значення, прочитане так, може застаріти, і
ніхто не перебудує віджет. Застосовується для **разового** читання там, де підписка шкідлива або
неможлива: в обробнику натискання, у `dispose`, під час читання «нереактивних» частин (наприклад,
функцій-колбеків, які не змінюються).

Перевірений тестом приклад (вправа 1): хост тримає значення і дає його трьом `const`-міткам.
Значення змінюється з 1 на 2:

| Мітка | Як читає | Перебудувалася? | Показує |
|---|---|---|---|
| `WatchingLabel` | `dependOn...` | так | `watch: 2` |
| `PeekingLabel` | `getInherited...` | ні | `peek: 1` — застаріло |
| `PlainLabel` | не читає | ні | `plain` |

Повторне встановлення того самого значення 2 не перебудовує нікого: `updateShouldNotify`
повернув `false`, а `const`-мітки пропущено за ідентичністю.

> ⚠️ **Нюанс.** Підписка «липка»: елемент, який хоч раз викликав `dependOn...` у `build`,
> лишається підписником, доки його не буде демонтовано чи переміщено, навіть якщо в наступному
> `build` він більше не читає це значення. Зайвий rebuild через це можливий, помилка —
> ні.

## Theme.of(context) і чому build перебудовується сам

```dart
import 'package:material_ui/material_ui.dart';

class ThemedLabel extends StatelessWidget {
  const ThemedLabel({super.key});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Text('label', style: TextStyle(color: color));
  }
}
```

`Theme.of(context)` усередині викликає `dependOnInheritedWidgetOfExactType` для внутрішнього
`InheritedWidget` теми. Тому, коли `MaterialApp` отримує нову `theme`, `ThemedLabel`
перебудовується, хоча ні він сам, ні його батько не змінювалися. (У `MaterialApp` зміна теми
ще й анімована через `AnimatedTheme`, тому за перехід `build` викликається кілька разів.)

Звідси правила:

- читай `X.of(context)` **у `build`** (або в `didChangeDependencies`), а не в `initState` і не
  в конструкторі: там підписка заборонена або безглузда (урок 23);
- не зберігай результат `of` у полі `State` «на потім»: він застаріє.

> ⚠️ **Нюанс.** `MediaQuery.of(context)` підписує на **весь** `MediaQueryData`: розмір,
> відступи, клавіатуру, масштаб тексту. Відкрилася клавіатура — перебудувалися всі, хто читав
> `MediaQuery.of`, навіть якщо їм потрібна була лише ширина. Тому є точкові методи:
> `MediaQuery.sizeOf(context)`, `MediaQuery.paddingOf(context)` тощо. Вони побудовані на
> `InheritedModel` — розділ нижче.

`Theme.of` без `Theme` вище не падає: він повертає типову тему. Це рішення конкретного
віджета, а не правило: інші `of` (наприклад, `Navigator.of`) кидають помилку з описом, чого
бракує. Дивися документацію кожного `of`.

## InheritedModel: підписка на частину

Іноді provider роздає кілька незалежних значень, а читачеві потрібне одне з них.
`InheritedModel<T>` додає до підписки **аспект** — що саме читач використовує:

```dart
enum UserField { name, age }

class UserScope extends InheritedModel<UserField> {
  const UserScope({
    super.key,
    required this.name,
    required this.age,
    required super.child,
  });

  final String name;
  final int age;

  static String nameOf(BuildContext context) =>
      InheritedModel.inheritFrom<UserScope>(context, aspect: UserField.name)!.name;

  @override
  bool updateShouldNotify(UserScope oldWidget) =>
      name != oldWidget.name || age != oldWidget.age;

  @override
  bool updateShouldNotifyDependent(
    UserScope oldWidget,
    Set<UserField> dependencies,
  ) {
    return dependencies.any(
      (field) => switch (field) {
        UserField.name => name != oldWidget.name,
        UserField.age => age != oldWidget.age,
      },
    );
  }
}
```

`updateShouldNotify` вирішує, чи перевіряти підписників узагалі; `updateShouldNotifyDependent`
вирішує для кожного підписника за множиною аспектів, які він запросив. Аспекти — `enum`, і
`switch` за ним вичерпний: додаси поле `email` — аналізатор покаже всі місця, де його
треба врахувати.

> 🔁 **У Vue:** реактивність Vue відстежує читання кожної властивості автоматично, тому
> такої проблеми немає: компонент, що читає `user.name`, не оновиться, коли зміниться `user.age`.
> У Flutter гранулярність підписки задаєш ти — аспектами (`InheritedModel`), окремими
> provider або `select` у Riverpod (урок 26).

## Context не звідти

### Вище за provider

```dart
@override
Widget build(BuildContext context) {
  return CounterHost(
    child: Text('count: ${CounterScope.of(context).count}'), // throws
  );
}
```

`context` тут — елемент віджета, *усередині* `build` якого створюється `CounterHost`. Цей
елемент вище за хост, а пошук іде вгору: provider там немає. `CounterScope.of` кидає
`FlutterError`.

Виправлення — отримати `context` нижче за provider. Або виділити нащадка в окремий віджет,
або `Builder`:

```dart
return CounterHost(
  child: Builder(
    builder: (context) { // this context is the Builder's element, below the host
      final scope = CounterScope.of(context);
      return GestureDetector(
        onTap: scope.increment,
        child: Text('count: ${scope.count}'),
      );
    },
  ),
);
```

Класичний випадок тієї самої помилки — `Scaffold.of(context)` у `build` віджета, який сам
створює `Scaffold`.

> ⚠️ **Нюанс.** Ім'я параметра `context` у вкладеному `builder` затінює зовнішнє — так і задумано.
> Якщо назвати його інакше (`innerContext`) і помилково використати зовнішній, отримаєш ту саму
> помилку «provider немає».

### В initState

`dependOn...` в `initState` заборонено assert-ом (урок 23). Потрібне значення читають у
`didChangeDependencies` (викликається одразу після `initState` і під час кожної зміни) або в
`build`.

### Після await

```dart
Future<void> _delete(BuildContext context) async {
  await repository.delete(id);
  Navigator.of(context).pop(); // the element may be unmounted by now
}
```

За час `await` віджет могли прибрати з дерева. Елемент демонтовано, пошук угору від нього
безглуздий (у debug — помилка `Looking up a deactivated widget's ancestor is unsafe`). Лінтер
`use_build_context_synchronously` підсвічує такі місця. Виправлення:

```dart
await repository.delete(id);
if (!context.mounted) return;
Navigator.of(context).pop();
```

або прочитати потрібне **до** `await`:

```dart
final navigator = Navigator.of(context);
await repository.delete(id);
navigator.pop();
```

Другий варіант не рятує, якщо за час `await` зник сам навігатор, але для «закрити екран
після збереження» він коректний і не залежить від долі поточного елемента.

> 🔁 **У Vue:** `inject` дозволено викликати лише синхронно в `setup` — із тієї самої причини:
> після `await` Vue вже не знає, який компонент «поточний». У Flutter `context` — явний
> об'єкт, і його можна винести в асинхронний код; правило «не після `await`» перевіряєш ти (і
> лінтер).

## Як це влаштовано всередині

`InheritedElement` — елемент `InheritedWidget`:

```dart
class InheritedElement extends ProxyElement {
  final Map<Element, Object?> _dependents = HashMap<Element, Object?>();

  // mount/activate: _inheritedElements = parent's map + {widget.runtimeType: this}

  // updated(oldWidget):
  //   if (widget.updateShouldNotify(oldWidget)) notifyClients(oldWidget);
  //   notifyClients: for each dependent -> dependent.didChangeDependencies()
  //   (an Element.didChangeDependencies marks the element dirty;
  //    a StatefulElement also calls State.didChangeDependencies before build)
}
```

Ланцюжок цілком:

1. Під час монтування кожен елемент копіює посилання на словник `_inheritedElements` батька;
   `InheritedElement` додає себе під ключем свого типу.
2. `dependOnInheritedWidgetOfExactType<T>()` бере `_inheritedElements[T]`, додає себе до
   `_dependents` знайденого елемента, а його — до своїх `_dependencies`, і повертає віджет.
3. Provider перебудувався, на місці `InheritedWidget` новий об'єкт того самого типу → `update` →
   `updated(old)` → `updateShouldNotify`.
4. `true` → `notifyClients` → у кожного залежного `didChangeDependencies` → `markNeedsBuild`.
   У цьому ж кадрі залежні перебудовуються (вони глибше за provider, а build іде згори донизу).
5. Під час демонтування елемент вилучається з `_dependents` усіх, від кого залежав.

Чому так:

- **Немає глобального реєстру і рефлексії** — лише типи, відомі компілятору, і словник.
- **Перебудовуються лише підписники**, а проміжні віджети (між provider і
  читачем) не зачіпаються — за умови, що provider отримує піддерево як `child`.
- **Незмінність** робить порівняння в `updateShouldNotify` чесним: старе і нове значення —
  різні об'єкти, їх можна порівняти.

## Типові помилки

### updateShouldNotify, який завжди true

```dart
@override
bool updateShouldNotify(CounterScope oldWidget) => true;
```

Працює, але кожен `build` provider перебудовує всіх підписників, навіть якщо значення
те саме. Порівнюй значення, які показують підписники.

### Змінюване значення в InheritedWidget

```dart
final items = <String>[];
// ...
setState(() => items.add('x'));
return ItemsScope(items: items, child: widget.child);
// updateShouldNotify: items != oldWidget.items -> the same list, false
```

Підписники не дізнаються про зміну. Створюй новий список (`[...items, 'x']`) або зберігай версію.

### Provider, який будує піддерево сам

```dart
return CounterScope(count: _count, increment: _increment, child: const HomePage());
```

`const HomePage()` тут рятує. Без `const` (`HomePage(title: title)`) кожен `setState`
перебудовує всю сторінку, і вигода від точкових підписок втрачається. Передавай піддерево
параметром `child`.

### of з контекстом вище за provider

Помилка «немає provider», хоча він «просто тут». Використай `Builder` або винеси нащадка в
окремий віджет.

### getInherited там, де потрібна підписка

Значення не оновлюється, коли змінюється. У `build` майже завжди потрібен `dependOn...` (через `of`).

## Контрольні запитання

1. Що за об'єкт приходить у `build` як `BuildContext`? Чому результат `Theme.of(context)`
   залежить від того, який це `context`?
2. Чому пошук `InheritedWidget` через `context` — O(1), а `findAncestorWidgetOfExactType` —
   O(глибина)?
3. Чим `dependOnInheritedWidgetOfExactType` відрізняється від `getInheritedWidgetOfExactType`?
   Наведи місце, де доречний другий.
4. Що вирішує `updateShouldNotify` і коли він викликається? Чому в `CounterScope` він не
   порівнює `increment`?
5. Хост тримає число і будує `CounterScope(count: _count, child: widget.child)`. Після
   `setState` у хості які віджети перебудуються? А якби `child` будувався просто в `build`
   хоста?
6. Чому `ThemedLabel` перебудовується, коли змінюється тема, хоча його батько не перебудовувався?
7. Знайди помилку:
   ```dart
   Widget build(BuildContext context) {
     return CounterHost(child: Text('${CounterScope.of(context).count}'));
   }
   ```
   Запропонуй два виправлення.
8. Чому `CounterScope.of(context)` не можна викликати в `initState`? Де прочитати значення,
   потрібне для ініціалізації?
9. Що може піти не так в `await save(); Navigator.of(context).pop();`? Два способи
   виправити.
10. В `InheritedWidget` лежить `List<String>`, яку хост змінює через `add`. Чому
    підписники не оновлюються?
11. Навіщо `MediaQuery.sizeOf(context)`, якщо є `MediaQuery.of(context).size`?
12. Що дає `InheritedModel` порівняно з `InheritedWidget`? Чому аспекти зручно робити
    `enum`?
13. Порівняй `provide`/`inject` у Vue і `InheritedWidget`: ключ пошуку, реактивність,
    гранулярність оновлень.

## Вправи

Файли — у `flutter_exercises/lib/lesson_25/`, тести — у
`flutter_exercises/test/lesson_25_test.dart`.

### Вправа 1 ★ — передбач, хто перебудується

Файл `predict_rebuilds.dart`. `ScoreHost` роздає `Score` трьом `const`-міткам: одна читає з
підпискою, одна без, одна не читає. Впиши, які мітки перебудуються, коли значення зміниться, і
коли встановлять те саме значення, і що покажуть мітки після зміни.

`flutter test test/lesson_25_test.dart --name "exercise 1"`

Підказки: таблиця в розділі «dependOn vs getInherited». Чому не перебудовується сам
`Column`?

### Вправа 2 ★★ — свій provider

Файл `counter_scope.dart`. Напиши `CounterScope` (`of` кидає `FlutterError` з іменем класу
в повідомленні, `maybeOf` повертає `null`, підписники отримують сповіщення лише тоді, коли змінюється
`count`) і `CounterHost` (тримає число, роздає його разом з `increment`; перебудовуються
лише підписники).

`flutter test test/lesson_25_test.dart --name "exercise 2"`

Підказки: розділ «Хто тримає стан». Тест перевіряє, що віджет, який не читає
`CounterScope`, будується один раз.

### Вправа 3 ★★ — контекст нижче за provider

Файл `counter_scope.dart`, клас `SelfContainedCounter`. Один віджет будує `CounterHost` і
під ним текст `count: N`, натискання збільшує число. Число читай через `CounterScope.of`.
Спершу напиши з `context` зі свого `build` і прочитай помилку.

`flutter test test/lesson_25_test.dart --name "exercise 3"`

### Вправа 4 ★★★ — підписка на частину

Файл `user_scope.dart`. Спроєктуй `UserScope` з `nameOf(context)` і `ageOf(context)`: той,
хто читає лише ім'я, не перебудовується, коли змінюється вік, і навпаки; без змін
не перебудовується ніхто; без provider — `FlutterError`.

`flutter test test/lesson_25_test.dart --name "exercise 4"`

Підказки: `InheritedModel`, `InheritedModel.inheritFrom`, `updateShouldNotifyDependent`,
`switch` за `enum`.

## Далі

- [`InheritedWidget`](https://api.flutter.dev/flutter/widgets/InheritedWidget-class.html) —
  шаблон `of`/`maybeOf` і `updateShouldNotify`.
- [`InheritedModel`](https://api.flutter.dev/flutter/widgets/InheritedModel-class.html).
- [`BuildContext`](https://api.flutter.dev/flutter/widgets/BuildContext-class.html) — які
  методи можна викликати і коли.
- [Simple app state management](https://docs.flutter.dev/data-and-backend/state-mgmt/simple)
  — від `InheritedWidget` до пакетів керування станом.

Перед наступним уроком переконайся, що:

- [ ] розумієш, що `context` — це місце в дереві, і пошук іде вгору від нього;
- [ ] можеш написати `InheritedWidget` з `of`, `maybeOf` і чесним `updateShouldNotify`;
- [ ] знаєш, чому provider отримує піддерево параметром `child`;
- [ ] знаходиш «context не звідти»: вище за provider, в `initState`, після `await`.
