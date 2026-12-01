# 22. Три дерева: Widget, Element, RenderObject

> **Після уроку ти зможеш:**
> - пояснити, чим відрізняються `Widget`, `Element` і `RenderObject` і хто з них що зберігає;
> - передбачити, чи збережеться `State` після rebuild, за `runtimeType`, ключем і позицією;
> - вибрати між `ValueKey`, `ObjectKey` і `GlobalKey` і виправити «стан переїхав до іншого
>   елемента списку»;
> - пояснити, навіщо віджету `const` і чому створювати віджети заново на кожен `build` дешево;
> - розкласти кадр на фази build → layout → paint → composite і сказати, що запускає кожну.
>
> **Треба знати:** класи й конструктори, `const` і канонізацію (уроки 08, 15), рівність
> значень (15), event loop (16).

## Навіщо це

У Vue ти пишеш шаблон, компілятор перетворює його на render-функцію, вона повертає дерево
VNode (virtual DOM), а runtime порівнює нове дерево зі старим і змінює справжній DOM. Компонент
живе, доки його VNode лишається «на тому самому місці» з тим самим типом і `key`.

Flutter влаштований дуже схоже, і це добра новина: інтуїція з Vue майже вся знадобиться. Але
у Flutter немає браузера і DOM. Усе, що робить DOM (розкладку, відмальовування, hit testing), Flutter
робить сам, у своєму третьому дереві. Тому дерев три:

| Flutter        | Що це                                       | Аналог у Vue                          |
|----------------|---------------------------------------------|---------------------------------------|
| `Widget`       | незмінний опис «що показати»                 | VNode, результат render-функції        |
| `Element`      | живий екземпляр на місці в дереві            | екземпляр компонента (`ComponentInternalInstance`) |
| `RenderObject` | рахує розміри, позиції й малює               | DOM-вузол разом із рушієм розкладки браузера |

Доки ти не бачиш цих дерев, Flutter здається магією: «чому позначка перескочила на сусідній
пункт списку», «чому `initState` не викликався вдруге», «чому `const` щось пришвидшує».
Після уроку це стануть передбачувані наслідки одного алгоритму.

## Перед початком: як імпортувати віджети у Flutter 3.50

У всіх старих туторіалах перший рядок — `import 'package:flutter/material.dart';`. У
Flutter 3.50 аналізатор на нього свариться:

```
info • 'package:flutter/material.dart' is deprecated and shouldn't be used.
Use package:material_ui/material_ui.dart instead. This feature was deprecated after
v3.47.0-0.0.pre. • deprecated_member_use
```

Починаючи з Flutter 3.47 компоненти Material Design (кнопки, `Scaffold`, `Theme`, `AppBar`,
`MaterialApp`) винесено з SDK в окремий пакет `material_ui` (а Cupertino — у
`cupertino_ui`). SDK залишив собі тільки фундамент. Старий імпорт поки що працює, але позначений
`@Deprecated` і з часом зникне. Заміна:

```dart
import 'package:material_ui/material_ui.dart'; // instead of package:flutter/material.dart
```

Пакет треба додати в `pubspec.yaml` (`flutter pub add material_ui`); у
`flutter_exercises/pubspec.yaml` курсу він уже є. Імпортувати пакет, який прийшов лише
транзитивно (наприклад, разом із `flutter_riverpod`), не можна: лінтер
`depend_on_referenced_packages` з `flutter_lints` вимагає прямої залежності. Як і старий
`material.dart`, `material_ui.dart` реекспортує `package:flutter/widgets.dart`, тож
другий імпорт поруч із ним не потрібен. Класи й імена ті самі, переписувати код не треба — змінюється
лише рядок імпорту. У старих туторіалах і відповідях на форумах ти всюди побачиш
`package:flutter/material.dart`: подумки замінюй.

Отже, два імпорти:

- `package:flutter/widgets.dart` — базові віджети: `Text`, `Row`, `Column`, `Padding`,
  `GestureDetector`, `Directionality`, `StatefulWidget`, `InheritedWidget`, ключі. Частина SDK.
- `package:material_ui/material_ui.dart` — Material поверх них (і вони самі).

Уроки 22–26 про механіку фреймворку, і Material у їхніх вправах не потрібен: вони імпортують
лише `package:flutter/widgets.dart`, а Material (`Theme`, `MaterialApp`) з'являється в
прикладах уроку 25 через `material_ui`. Тому в тестах ти побачиш `Directionality` навколо
віджета: зазвичай її ставить `MaterialApp` або `WidgetsApp`, а `Text` без напрямку тексту
працювати не може.

> 🔁 **У Vue:** схожий поділ — ядро `vue` і UI-бібліотеки (Vuetify, PrimeVue) окремими
> пакетами. Відмінність: у Flutter Material довго був частиною SDK, і майже весь код в інтернеті
> імпортує його старим шляхом.

## Widget: незмінний опис

Віджет — це звичайний Dart-об'єкт із полями `final`. Він нічого не малює і нічого не пам'ятає між
кадрами. Він лише *описує*, що має бути на екрані зараз.

```dart
import 'package:flutter/widgets.dart';

class Greeting extends StatelessWidget {
  const Greeting({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Text('Hello, $name'),
    );
  }
}
```

`Greeting('Ann')` — це не «компонент на екрані», а записка: «тут має бути відступ 8 і
текст Hello, Ann». Метод `build` — та сама render-функція з Vue: за вхідними даними повертає
дерево описів.

Чому віджети незмінні:

1. **Порівняння дешеве.** Якщо опис не може змінитися після створення, то «той самий об'єкт»
   означає «той самий опис». Фреймворк перевіряє `identical(old, new)` і пропускає все
   піддерево, не зазираючи всередину (докладно — у розділі про `const`).
2. **Повторне створення дешеве.** Віджет — кілька полів і вказівник на клас. Створити сотню таких
   об'єктів за кадр — мікросекунди; Dart-алокатор і збирач молодого покоління розраховані
   саме на це (урок 21: короткоживучі об'єкти майже безкоштовні).
3. **Жодних прихованих зв'язків.** Віджет можна вставити в дерево двічі, зберігати у змінній,
   передати як параметр. Він не знає, де він у дереві, — це знає `Element`.

> ⚠️ **Нюанс.** `Widget.operator ==` оголошено як `@nonVirtual`, і він порівнює за ідентичністю
> (`identical`). Перевизначити його у своєму віджеті не можна: аналізатор повідомляє
> `The member '==' is declared non-virtual in 'Widget' and can't be overridden in subclasses`
> (`invalid_override_of_non_virtual_member`). Це зроблено
> навмисно: глибоке порівняння двох дерев віджетів коштувало б O(N²), а «той самий об'єкт» —
> одна перевірка вказівника.

> 🔁 **У Vue:** VNode теж створюються заново під час кожного рендеру і теж вважаються дешевими. Але
> у Vue стан компонента (`ref`, `reactive`) зазвичай живе в замиканні `setup()`. У
> Flutter у віджета стану немає зовсім: він живе в окремому об'єкті `State`, який
> належить `Element` (урок 23).

## Element: живий екземпляр на місці

Коли віджет уперше потрапляє в дерево, фреймворк викликає `widget.createElement()` і вставляє
отриманий `Element` у дерево елементів. Саме `Element`:

- знає батька й дітей (віджет не знає);
- тримає посилання на поточний віджет (`element.widget`) і підміняє його під час rebuild;
- для `StatefulWidget` тримає об'єкт `State`;
- для віджетів, які малюють, тримає `RenderObject`;
- і є тим самим `BuildContext`, який приходить у `build` (урок 25).

Віджетів багато, і вони одноразові. Елементи довгоживучі: елемент створюється один раз і потім
багато кадрів отримує нові віджети-описи для того самого місця.

### Як build перетворюється на оновлення елементів

Припустимо, у `StatefulWidget` викликали `setState`. У наступному кадрі його елемент викликає
`build()` і отримує новий віджет `newWidget`. Елемент уже має дитину `child` зі старим
віджетом. Далі працює `Element.updateChild` (спрощено, за вихідним кодом Flutter 3.50):

```dart
if (newWidget == null) {
  // the child is gone: deactivate the old element
} else if (child.widget == newWidget) {
  // identical widget: nothing to do, the subtree is skipped
} else if (Widget.canUpdate(child.widget, newWidget)) {
  child.update(newWidget); // same element, new description
} else {
  // deactivate the old element, inflate a new one from newWidget
}
```

І сама перевірка:

```dart
static bool canUpdate(Widget oldWidget, Widget newWidget) {
  return oldWidget.runtimeType == newWidget.runtimeType &&
      oldWidget.key == newWidget.key;
}
```

Три можливі результати:

1. **Той самий об'єкт** (`identical`) — піддерево пропускається цілком, `build` дітей не
   викликається.
2. **Той самий `runtimeType` і той самий `key`** — елемент залишається, йому віддають новий віджет. Його
   `State` зберігається, `RenderObject` оновлюється (`updateRenderObject`), а не створюється
   заново.
3. **Інакше** — старий елемент з усім піддеревом (і з усіма `State` всередині) знищується,
   на його місці створюється новий.

Зверни увагу, чого в перевірці **немає**: полів віджета. `Text('a')` і `Text('b')` для
фреймворку — «той самий елемент, новий опис». Позиція у списку дітей і тип — ось що
визначає ідентичність, доки немає ключів.

> 🔁 **У Vue:** алгоритм `patch` перевіряє `isSameVNodeType(n1, n2)`: той самий `type` і той самий
> `key`. Це точнісінько `Widget.canUpdate`. Різниця в тому, що у Vue `type` — це об'єкт компонента
> або ім'я тега, а у Flutter — клас віджета.

### Діти без ключів зіставляються за позицією

Для списку дітей (`Column`, `Row`, `Stack`) `MultiChildRenderObjectElement` викликає
`updateChildren`. Без ключів він іде старим і новим списком одночасно з початку (і з
кінця) та зіставляє дітей за позицією, доки збігається `runtimeType`. Ключі дають змогу знайти
пару для дитини, яка переїхала.

Візьмімо плитку, яка рахує натискання у своєму `State`:

```dart
class Tile extends StatefulWidget {
  const Tile({super.key, required this.label});

  final String label;

  @override
  State<Tile> createState() => _TileState();
}

class _TileState extends State<Tile> {
  int _taps = 0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => setState(() => _taps++),
      child: Text('${widget.label}:$_taps'),
    );
  }
}
```

Було `Column(children: [Tile(label: 'a'), Tile(label: 'b')])`, на плитку `a` натиснули двічі,
екран показує `a:2`, `b:0`. Батько перебудувався і поміняв плитки місцями:
`[Tile(label: 'b'), Tile(label: 'a')]`. Що на екрані?

Перша позиція: старий віджет `Tile`, новий віджет `Tile`, ключів немає → `canUpdate` істинне.
Перший елемент (зі `State`, де `_taps == 2`) отримує віджет з `label: 'b'`. Друга позиція
аналогічно. На екрані `b:2`, `a:0`: **підписи переїхали, а лічильники лишилися на місці**.
Це і є знаменитий баг «стан переїхав не до того елемента». (Тест вправи 1 перевіряє
кожен такий сценарій на справжньому фреймворку.)

## Ключі

Ключ — це те, що фреймворк порівнює разом із `runtimeType`. Ключ каже: «ця дитина —
та сама, навіть якщо вона переїхала».

### ValueKey і ObjectKey: локальні ключі

```dart
Column(
  children: [
    for (final todo in todos) TodoRow(key: ValueKey(todo.id), todo: todo),
  ],
)
```

- `ValueKey(value)` дорівнює іншому `ValueKey` того самого типу, якщо `value == value`. Підходить для
  ідентифікаторів: `id` з бази, ім'я файлу, UUID.
- `ObjectKey(object)` порівнює через `identical(object, other)`. Потрібен, коли в об'єкта немає
  поля-ідентифікатора, але сам екземпляр живе стільки ж, скільки елемент списку.
- `UniqueKey()` дорівнює лише самому собі. Якщо створити його в `build`, ключ буде новим під час
  кожного rebuild, і елемент щоразу створюватиметься заново. Іноді саме це й потрібно (скинути
  стан), але частіше це помилка.

Локальні ключі унікальні лише серед **братів** (дітей одного батька). Два однакові
ключі в дітей одного `Column` — помилка:

```
Duplicate keys found.
If multiple keyed widgets exist as children of another widget, they must have unique keys.
Column(direction: vertical, mainAxisAlignment: start, crossAxisAlignment: center) has
multiple children with key [<1>].
```

> ⚠️ **Нюанс.** Ключ ставлять на той віджет, який є *безпосередньою дитиною*
> списку. Якщо `Column` містить `Padding(child: TodoRow(key: ...))`, зіставляються
> `Padding`-и (за позицією!), а ключ усередині вже нічого не рятує: він порівнюється лише з
> єдиною дитиною свого `Padding`. Ключ — на `Padding`.

> ⚠️ **Нюанс.** Індекс у списку як ключ (`ValueKey(index)`) нічого не дає: він збігається з
> позицією, а зіставлення за позицією й так працює без ключів. Ключ має походити з даних.

> 🔁 **У Vue:** `v-for` без `:key` (або з `:key="index"`) дає той самий баг: Vue перевикористовує
> DOM-вузли та екземпляри компонентів за позицією, і локальний стан (введений текст,
> `ref` усередині дочірнього компонента) лишається на місці. Правило те саме: ключ — із даних.

### GlobalKey: переїзд між батьками

Локальний ключ працює лише серед братів. Якщо віджет переносять під іншого батька,
наприклад обгортають у `Padding`, то на старому місці дитина іншого типу (`Padding` замість
`Tile`), і `State` губиться: плитка `a`, на яку натиснули двічі, після обгортання показує `a:0`.

`GlobalKey` унікальний у всьому застосунку. Фреймворк веде реєстр «ключ → елемент», і коли
віджет із тим самим `GlobalKey` з'являється в іншому місці дерева в тому самому кадрі, елемент разом зі
`State` і піддеревом **переноситься** туди, а не створюється заново:

```dart
final key = GlobalKey(); // created once, kept in a State field

// first build
Column(children: [Tile(key: key, label: 'a'), const Tile(label: 'b')]);
// later build: the same element moves under the Padding, a:2 survives
Column(children: [
  Padding(padding: const EdgeInsets.all(1), child: Tile(key: key, label: 'a')),
  const Tile(label: 'b'),
]);
```

Ціна `GlobalKey`:

- переїзд — це `deactivate` і повторний `activate` піддерева, перерахунок залежностей від
  `InheritedWidget` (урок 25). Дорожче за звичайне оновлення;
- ключ мусить жити довше за один `build`: зберігай його в полі `State`, а не створюй у `build`,
  інакше кожен кадр — новий ключ і новий елемент;
- той самий `GlobalKey` у двох віджетів в одному кадрі — помилка (для братів Flutter
  повідомляє її як `Duplicate keys found`, у різних місцях дерева — як `Multiple widgets used
  the same GlobalKey`).

Ще одне застосування `GlobalKey` — дістати елемент ззовні: `key.currentContext`,
`key.currentState`, `key.currentWidget`. Так влаштовані `Form` (`formKey.currentState!.validate()`)
і `Navigator`. Користуйся цим рідко: доступ до `State` ззовні ламає односпрямований потік
даних.

> 🔁 **У Vue:** найближче — `<KeepAlive>` або `<Teleport>`, але точного аналога немає. У Vue
> компонент, перенесений до іншого батька в шаблоні, завжди створюється заново.

## RenderObject: розкладка і відмальовування

Не кожен елемент щось малює. Віджети бувають двох видів:

- **складені** (`StatelessWidget`, `StatefulWidget`, `InheritedWidget`, `Builder`): їхній
  елемент (`ComponentElement` або `ProxyElement`) не має власного `RenderObject`, вони лише
  будують інші віджети;
- **ті, що малюють** (`RenderObjectWidget`: `Padding`, `SizedBox`, `ColoredBox`, `Row`, `RichText`):
  їхній `RenderObjectElement` створює і тримає `RenderObject`.

Тому дерево render-об'єктів коротше за дерево елементів. Для
`_Wrapper(child: ColoredBox(child: SizedBox()))`, де `_Wrapper` — `StatelessWidget`, три
елементи і два render-об'єкти (`_RenderColoredBox` і `RenderConstrainedBox`). Вправа 4 рахує це програмно.

`RenderObject` (майже завжди його підклас `RenderBox`) робить те, що в браузері робить рушій:

- **layout** — отримує від батька обмеження (`BoxConstraints`), вибирає собі розмір,
  розкладає дітей (урок 24);
- **paint** — малює себе на `Canvas` і просить дітей намалюватися зі зміщенням;
- **hit test** — відповідає, чи влучила в нього точка дотику.

Render-об'єкти змінювані й довгоживучі: під час оновлення віджета елемент викликає
`widget.updateRenderObject(context, renderObject)`, і той змінює поля. Якщо поле впливає на
розмір, сетер викликає `markNeedsLayout()`, якщо лише на вигляд — `markNeedsPaint()`. Так
зміна кольору не перераховує розкладку, а зміна відступу перераховує.

Як це виглядає зсередини, на власному render-об'єкті:

```dart
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

class Dot extends LeafRenderObjectWidget {
  const Dot({super.key, required this.size});

  final double size;

  @override
  RenderDot createRenderObject(BuildContext context) => RenderDot(size);

  @override
  void updateRenderObject(BuildContext context, RenderDot renderObject) {
    renderObject.dotSize = size;
  }
}

class RenderDot extends RenderBox {
  RenderDot(this._size);

  double _size;

  set dotSize(double value) {
    if (value == _size) return; // same value: no layout, no paint
    _size = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    size = constraints.constrain(Size.square(_size));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    context.canvas.drawRect(offset & size, Paint());
  }
}
```

Якщо додати в `build` батька, `updateRenderObject`, `performLayout` і `paint` запис у
журнал і прогнати в тесті, вийде (вивід зі справжнього запуску):

```
first frame:                 [build, layout, paint]
setState, size 10 -> 20:     [build, updateRenderObject, layout, paint]
setState, size unchanged:    [build, updateRenderObject]
```

Останній рядок — головне: rebuild віджетів **не означає** перемальовування. Якщо опис
не змінив render-об'єкт, layout і paint не запускаються взагалі.

## const-віджети

Якщо фреймворк пропускає піддерево, коли віджет — той самий *об'єкт*, лишається отримувати той самий
об'єкт на кожному `build`. Саме це й робить `const`:

```dart
@override
Widget build(BuildContext context) {
  return Column(
    children: [
      const ExpensiveBanner(), // the same canonical instance on every build
      Text('clicks: $_clicks'),
    ],
  );
}
```

Константний вираз обчислюється під час компіляції, і всі однакові `const`-вирази в
програмі вказують на один канонічний об'єкт (урок 15). Кожен виклик `build` повертає
той самий екземпляр `ExpensiveBanner`, `updateChild` бачить `child.widget == newWidget`
(`identical`), і `build` у банера не викликається. Без `const` банер — новий об'єкт, перевірка
`identical` не проходить, `canUpdate` проходить, і елемент банера перебудовується.

Той самий ефект без `const` дає віджет, створений *вище* і переданий параметром:

```dart
class ClickCounterWithChild extends StatefulWidget {
  const ClickCounterWithChild({super.key, required this.child});

  final Widget child;
  // ...
}

// in the State:
Column(children: [widget.child, Text('clicks: $_clicks')]);
```

`setState` перебудовує лише `ClickCounterWithChild`. `widget.child` — той самий об'єкт, що
прийшов від батька, а батько не перебудовувався. Цей прийом («передай піддерево ззовні»)
використовують `AnimatedBuilder`, `ValueListenableBuilder` і `Consumer` у Riverpod: параметр
`child` у них саме для цього.

> ⚠️ **Нюанс.** `const` працює, лише якщо *весь* вираз константний. `Text('$count')`
> константою бути не може, а `Padding(padding: EdgeInsets.all(8), child: Text('x'))` може, якщо
> всі конструктори мають `const`. Лінтер `prefer_const_constructors` підказує такі
> місця; у `flutter_lints` 6 його вимкнено (там є лише
> `prefer_const_constructors_in_immutables`), його вмикають в `analysis_options.yaml`.

> ⚠️ **Нюанс.** У debug-збірці (`flutter run`, `flutter test`) увімкнено відстеження
> створення віджетів (`--track-widget-creation`, на ньому працює інспектор DevTools): компілятор
> додає до кожного виклику конструктора віджета прихований аргумент із місцем у вихідному коді. Тому
> `identical(const Probe(), const Probe())`, записані у двох різних рядках, у тесті дають
> `false`, а з `flutter test --no-track-widget-creation` і в release — `true`. На `const` усередині
> `build` це не впливає: там одне місце в коді, і кожен виклик повертає один об'єкт. Але не
> будуй логіку на тому, що дві константи з різних місць коду ідентичні.

> ⚠️ **Нюанс.** Не треба ховати все за `const` заради швидкості за будь-яку ціну. Rebuild
> `StatelessWidget` із парою полів коштує менше за мікросекунду. `const` важливий для великих
> піддерев усередині віджетів, що часто перебудовуються (анімація, введення, скрол). Профілюй,
> перш ніж ускладнювати (урок 31).

> 🔁 **У Vue:** компілятор шаблонів сам робить те саме: статичні вузли піднімаються
> (static hoisting) і перевикористовуються між рендерами, а `v-once` і `v-memo` дають ручний
> контроль. У Flutter компілятора шаблонів немає, тому «підняти» маєш ти сам — словом
> `const`.

## Кадр: build → layout → paint → composite

Flutter не перебудовує дерево в момент виклику `setState`. Він лише позначає елемент
«брудним» і просить рушій про кадр. Усе інше відбувається, коли рушій надсилає vsync:

1. **Animate** (`handleBeginFrame`): тікають анімації (`Ticker`), вони можуть викликати
   `setState`.
2. **Build** (`BuildOwner.buildScope`): брудні елементи перебудовуються згори донизу (від
   меншої глибини до більшої), кожен один раз за кадр, скільки б `setState` не було.
3. **Layout** (`PipelineOwner.flushLayout`): render-об'єкти, позначені `markNeedsLayout`,
   перераховують розміри.
4. **Compositing bits**: визначається, де потрібні окремі шари.
5. **Paint** (`flushPaint`): позначені `markNeedsPaint` малюють у свої шари.
6. **Composite**: дерево шарів (`Layer`) перетворюється на сцену (`Scene`) і йде в рушій,
   а растеризація в пікселі (Impeller) відбувається в окремому потоці (raster thread).
7. **Finalize**: елементи, вилучені в цьому кадрі й нікуди не перенесені, демонтуються
   (`unmount`, у `State` — `dispose`).

```dart
state.setState(() => state.size = 20);
// nothing has run yet: the log is empty here
await tester.pump(); // one frame: build, updateRenderObject, layout, paint
```

У тесті `tester.pump()` і є «прийшов vsync, намалюй кадр». Поза тестами кадр приходить від
рушія, зазвичай 60 або 120 разів на секунду, але лише якщо хтось попросив
(`scheduleFrame`). Нерухомий застосунок кадрів не малює.

Чому так:

- **Пакетна обробка.** Десять `setState` поспіль дають один rebuild.
- **Порядок.** Layout не може початися, доки не побудовано дерево, paint — доки немає розмірів.
  Фази гарантують, що кожна бачить завершений результат попередньої.
- **Перевірки.** Усередині фази заборонено дії, які зламали б її порядок: `setState`
  у *предка* під час `build` нащадка спричиняє помилку `setState() or markNeedsBuild() called
  during build` (предка вже побудовано в цьому кадрі, і фреймворк до нього не повернеться), зміна
  розкладки під час paint — теж помилка.

> 🔁 **У Vue:** зміна `ref` теж не оновлює DOM синхронно: Vue ставить оновлення в
> чергу і виконує його в microtask (`nextTick`). Відмінність — у Flutter черга
> розбирається не в microtask, а за сигналом кадру (vsync), і після build ідуть ще layout і
> paint, які у Vue робить браузер.

## Як це влаштовано всередині

Зберімо модель, за якою можна передбачити поведінку в незнайомій ситуації.

1. **Корінь.** `runApp(widget)` прикріплює віджет до кореневого елемента (`RootElement`
   поверх `View`). Кореневий `RenderView` отримує розмір вікна.
2. **Inflate.** Для нового віджета фреймворк викликає `createElement()`, елемент
   монтується (`mount`), для `ComponentElement` одразу викликається `build` (через
   `performRebuild`), для `RenderObjectElement` — `createRenderObject` і вставлення render-об'єкта
   до найближчого render-предка (`attachRenderObject`). І так рекурсивно до листків.
3. **Dirty.** `setState`, зміна `InheritedWidget`, гаряче перезавантаження позначають елементи
   брудними (`markNeedsBuild`) і додають їх до списку `BuildOwner`.
4. **Rebuild.** У фазі build кожен брудний елемент викликає свій `build`, а для результату
   — `updateChild`: identical → пропуск; `canUpdate` → `update`; інакше → `deactivate` старого,
   `inflate` нового. Для списків — `updateChildren` з урахуванням ключів.
5. **Render.** Оновлені `RenderObjectElement`-и викликають `updateRenderObject`; render-об'єкти
   самі вирішують, чи потрібні їм розкладка або відмальовування.
6. **Inactive.** Елементи, викинуті з дерева, спершу стають неактивними: протягом
   кадру `GlobalKey` може «підібрати» такий елемент в іншому місці. Непідібрані
   демонтуються наприкінці кадру.

Звідси три запитання, які варто ставити собі, дивлячись на rebuild:

- Чи це той самий **об'єкт** віджета? Так → нічого не відбувається.
- Чи збігаються **тип і ключ** на цій позиції? Так → елемент і `State` зберігаються.
- Ні → усе піддерево і всі `State` у ньому створюються заново.

І чому спроєктовано саме так:

- **Hot reload.** Код змінюється, а елементи і `State` живуть у пам'яті. Hot reload замінює
  класи й викликає `reassemble` + rebuild усього дерева: нові `build` повертають нові
  описи, а стан лишається в елементах. Якби стан жив у віджетах, його не
  було б куди зберегти.
- **AOT і продуктивність.** Немає рефлексії й диффу за полями: лише порівняння типу,
  ключа і вказівника. Усе це швидко в AOT-коді.
- **Поділ відповідальності.** Rebuild (дешевий, частий) відокремлений від розкладки і
  відмальовування (дорогих). Ти можеш перебудовувати віджети на кожен кадр анімації, а
  render-об'єкти робитимуть рівно ту роботу, яка змінилася.

## Типові помилки

### Стан в елементі списку без ключа

```dart
Column(children: [for (final todo in todos) TodoRow(todo: todo)])
```

Видаляєш перший пункт — позначка «зроблено» лишається на першому рядку, хоча пункт інший.
Виправлення: `TodoRow(key: ValueKey(todo.id), todo: todo)`. Ключ — із даних, унікальний
серед братів.

### Ключ за полем, яке може збігтися

```dart
TodoRow(key: ValueKey(todo.title), todo: todo)
```

Два пункти «зателефонувати» — і помилка `Duplicate keys found`. Ключ має бути унікальним
ідентифікатором, а не текстом, що відображається.

### GlobalKey або UniqueKey, створені в build

```dart
@override
Widget build(BuildContext context) {
  return Tile(key: GlobalKey(), label: 'a'); // a new key on every build
}
```

Кожен rebuild дає новий ключ, `canUpdate` хибне, елемент і `State` створюються заново,
`initState` викликається кожен кадр. Виправлення: створити ключ один раз у полі `State`
(`final _tileKey = GlobalKey();`).

### Очікування, що build — це відмальовування

«У мене `build` викликається 60 разів на секунду, усе гальмує» — найчастіше ні. Rebuild
`StatelessWidget` дешевий, а layout і paint запускаються, лише якщо render-об'єкти
змінилися. Спершу виміряй (DevTools, урок 31), потім виноси піддерева в `const` або в
`child`.

### Важка робота в build

```dart
@override
Widget build(BuildContext context) {
  final sorted = [...items]..sort(compare); // on every rebuild
  return ListView(children: [for (final i in sorted) Text(i.name)]);
}
```

`build` може викликатися дуже часто і будь-якої миті (зміна теми, розмірів вікна, батько
перебудувався). Сортування, розбір даних, запити роби заздалегідь: у `State`, у provider
(урок 26), із кешуванням.

## Контрольні запитання

1. Чим `Widget` відрізняється від `Element`? Хто з них знає свого батька і хто зберігає
   `State`?
2. Чому віджети можна створювати заново на кожен `build`, а render-об'єкти — ні?
3. Що перевіряє `Widget.canUpdate` і чого він *не* перевіряє? До чого це призводить для
   `Text('a')` → `Text('b')`?
4. Було `Column(children: [Tile(label: 'a'), Tile(label: 'b')])`, на `a` натиснули двічі (див.
   `Tile` в уроці). Потім стало `Column(children: [Tile(label: 'b')])`. Що на екрані і чому?
5. Чим `ValueKey(todo.id)` кращий за `ValueKey(index)`? А чим гірший `ObjectKey(todo)`, якщо список
   приходить із сервера заново під час кожного оновлення?
6. Знайди помилку:
   ```dart
   Column(children: [
     for (final todo in todos)
       Padding(
         padding: const EdgeInsets.all(4),
         child: TodoRow(key: ValueKey(todo.id), todo: todo),
       ),
   ])
   ```
7. Плитку зі станом обгорнули в `Padding`. Чому стан зник і як його зберегти?
   Яка в цього ціна?
8. Чому `GlobalKey()` не можна створювати в `build`? Що саме відбуватиметься?
9. Чому `const ExpensiveBanner()` усередині віджета, що часто перебудовується, не перебудовує
   банер? Яку перевірку в `updateChild` він проходить?
10. Віджет отримав `child` від батька і викликає `setState`. Чи перебудується `child`? Чому
    цей прийом працює без `const`?
11. Викликали `setState` тричі поспіль в одному обробнику натискання. Скільки разів виконається
    `build`? Коли?
12. `setState` викликали, але новий опис не змінив жодного поля render-об'єкта. Які
    фази кадру відпрацюють для цього віджета?
13. Чому `Widget.operator ==` не можна перевизначити? Що зламалося б, якби можна було
    і віджети порівнювалися за полями?
14. Як hot reload зберігає стан екрана, і чому це було б неможливо, якби
    стан жив у віджетах?

## Вправи

Усі вправи — у `flutter_exercises/lib/lesson_22/`, тести — у
`flutter_exercises/test/lesson_22_test.dart`. Запуск однієї вправи:

```bash
cd flutter_exercises
flutter test test/lesson_22_test.dart --name "exercise 1"
```

### Вправа 1 ★ — передбач, що зроблять ключі

Файл `predict_keys.dart`. У ньому `Tile` з уроку і п'ять гетерів-передбачень: що покажуть
плитки після rebuild батька (обмін місцями без ключів, обмін місцями з `ValueKey`, обгортання в `Padding` без
ключа і з `GlobalKey`, видалення першої плитки). Впиши списки рядків вигляду `['a:2', 'b:0']`. Тест
відтворює кожен сценарій у фреймворку і порівнює з твоєю відповіддю.

`flutter test test/lesson_22_test.dart --name "exercise 1"`

Підказки: для кожної позиції запитай себе, що поверне `canUpdate(old, new)`. Пам'ятай, що
`label` приходить із віджета, а лічильник — зі `State`.

### Вправа 2 ★★ — список справ, у якому позначки не тікають

Файл `todo_list.dart`. Напиши `TodoRow` (рядок `[ ] title`, після натискання `[x] title`, позначка
зберігається в `State` рядка) і `TodoListView` (`Column` із рядків). Тести видаляють, вставляють і
переставляють пункти та перевіряють, що позначки лишаються у своїх пунктів, зокрема коли два
пункти називаються однаково.

`flutter test test/lesson_22_test.dart --name "exercise 2"`

Підказки: натискання — `GestureDetector(onTap: ...)`. Що ідентифікує пункт? Розділ
«Ключі».

### Вправа 3 ★★ — перебудовуй лише те, що змінилося

Файл `rebuild_counter.dart`. `ExpensiveBanner` рахує свої `build`. Напиши `ClickCounter`:
банер і текст `clicks: N`, натискання на текст збільшує лічильник, а банер будується лише
один раз. Потім `ClickCounterWithChild`: те саме, але банер (не `const`) приходить від батька
параметром `child`.

`flutter test test/lesson_22_test.dart --name "exercise 3"`

Підказки: розділ «const-віджети», перевірка `identical` в `updateChild`.

### Вправа 4 ★★★ — порахуй дерева

Файл `tree_stats.dart`. Спроєктуй обхід дерева елементів:

- `countTrees(Element root)` повертає запис `(elements: int, renderObjects: int)`: скільки
  елементів у піддереві (включно з `root`) і скільки з них володіють render-об'єктом;
- `widgetPath(BuildContext context, {int limit})` повертає типи віджетів від `context` угору
  до кореня, не більше за `limit` штук.

`flutter test test/lesson_22_test.dart --name "exercise 4"`

Підказки: `Element` має `visitChildElements`, `BuildContext` —
`visitAncestorElements` (колбек повертає `bool`: чи продовжувати). Який клас елементів
володіє render-об'єктом? Подумай, чому `visitChildElements` не можна викликати під час
`build` і чому в тесті це безпечно.

## Далі

- [Flutter architectural overview](https://docs.flutter.dev/resources/architectural-overview) —
  розділи про widgets, rendering і layout.
- [Inside Flutter](https://docs.flutter.dev/resources/inside-flutter) — чому лінійний прохід
  і чому створювати віджети заново дешево.
- [`Key`](https://api.flutter.dev/flutter/foundation/Key-class.html) і
  [`GlobalKey`](https://api.flutter.dev/flutter/widgets/GlobalKey-class.html).
- [`Widget.canUpdate`](https://api.flutter.dev/flutter/widgets/Widget/canUpdate.html).

Перед наступним уроком переконайся, що:

- [ ] можеш намалювати три дерева для невеликого екрана і показати, де живе `State`;
- [ ] передбачаєш, чи збережеться стан, за трьома запитаннями: той самий об'єкт, той самий тип і
  ключ, чи нове піддерево;
- [ ] знаєш, коли потрібен `ValueKey`, коли `GlobalKey`, і чому не індекс;
- [ ] розумієш, чому `setState` не малює одразу, і що означає `tester.pump()`.
