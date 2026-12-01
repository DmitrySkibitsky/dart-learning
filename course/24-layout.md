# 24. Layout: обмеження вниз, розміри вгору

> **Після уроку ти зможеш:**
> - передбачити розмір віджета за обмеженнями, які дає йому батько;
> - відрізнити жорсткі (tight) обмеження від вільних (loose) і необмежені (unbounded) від
>   обмежених, і пояснити, чому `SizedBox(width: 100)` іноді «не працює»;
> - будувати рядки й колонки з `Row`, `Column`, `Expanded`, `Flexible`, `Spacer`, `SizedBox`;
> - виправляти «RenderFlex overflowed» і «Vertical viewport was given unbounded height», розуміючи
>   причину, а не підбираючи обгортки;
> - вибирати розкладку за доступним місцем через `LayoutBuilder`.
>
> **Треба знати:** три дерева і `RenderObject` (урок 22), `StatelessWidget` (22, 23).

## Навіщо це

У CSS розмір елемента складається з десятка правил: `display`, `width`, `min-width`,
`box-sizing`, `flex-basis`, відсотки від батька, intrinsic-розміри вмісту, `overflow`.
Браузер розв'язує їх за кілька проходів, і іноді результат дивує навіть досвідчених.

У Flutter одне правило, і його варто вивчити дослівно:

> **Обмеження йдуть униз. Розміри йдуть угору. Батько задає позицію.**

Батько каже дитині: «твоя ширина від `minWidth` до `maxWidth`, висота від `minHeight` до
`maxHeight`». Дитина вибирає розмір **усередині** цих меж і повідомляє його батькові. Батько
вирішує, де дитина стоїть. Дитина не знає своєї позиції і не може вибрати розмір поза
обмеженнями.

Майже всі «дивацтва» розкладки — наслідки цього правила. Майже всі помилки розкладки —
ситуації, коли правило неможливо виконати (дитині дали нескінченність, а вона хоче «все
доступне місце»).

## Обмеження: BoxConstraints

```dart
const BoxConstraints({
  this.minWidth = 0.0,
  this.maxWidth = double.infinity,
  this.minHeight = 0.0,
  this.maxHeight = double.infinity,
});
```

Чотири числа в логічних пікселях. За ними розрізняють:

- **Жорсткі (tight)**: `min == max` по осі. Вибору немає: розмір задано. Так, наприклад, вікно
  застосунку дає кореневому віджету `BoxConstraints(w=800.0, h=600.0)`.
- **Вільні (loose)**: `min == 0`. Можна бути будь-яким від нуля до максимуму. `Center`, `Align`
  дають дитині вільні обмеження: `BoxConstraints(0.0<=w<=800.0, 0.0<=h<=600.0)`.
- **Необмежені (unbounded)**: `max == double.infinity`. Так `Column` дає дітям висоту, а
  `ListView` — довжину по осі прокручування: «скільки хочеш».

Рядки вище — це вивід `RenderBox.constraints.toString()` зі справжнього тесту: саме так їх і
видно в налагоджувачі та в DevTools.

### Розмір вибирає дитина, але в межах

Вікно тестів — 800×600. Що вийде (усі числа знято тестом вправи 1)?

```dart
const SizedBox(width: 100, height: 100) // the root: Size(800, 600)
```

Корінь отримує жорсткі обмеження 800×600. `SizedBox` *просить* 100×100, але вибрати розмір поза
обмеженнями не може: `constraints.constrain(Size(100, 100))` дає 800×600. Це не баг, а
правило: «хочу 100» — побажання, «від 800 до 800» — закон.

```dart
const Center(child: SizedBox(width: 100, height: 100)) // the SizedBox: Size(100, 100)
```

`Center` сам займає все вікно (йому дали жорсткі 800×600), а дитині дає вільні
`0..800 × 0..600`. Тепер 100×100 вміщується — так і буде. `Center` ставить її посередині.

```dart
const Center(child: SizedBox(width: 1000, height: 50)) // Size(800, 50)
```

Ширина 1000 не влазить у `max 800` і обрізається до 800.

```dart
Center(
  child: ConstrainedBox(
    constraints: const BoxConstraints(minWidth: 200),
    child: const SizedBox(width: 100, height: 100), // Size(200, 100)
  ),
)
```

`ConstrainedBox` *звужує* обмеження від батька: `200<=w<=800`. `SizedBox` просить 100, але
мінімум — 200.

> 🔁 **У CSS:** схоже на `min-width`/`max-width`, які перемагають `width`. Але в CSS це
> властивості самого елемента, а у Flutter обмеження завжди приходять *від батька*. Віджет не
> може сказати «мені байдуже, що дозволив батько».

### Що вибирає віджет, коли йому не сказали

Кожен render-об'єкт сам вирішує, який розмір вибрати в межах обмежень. Типові
стратегії:

| Стратегія | Приклади |
|---|---|
| Якомога більший (`constraints.biggest`) | `Container` без дитини і без розмірів, `ListView` по осі прокручування, `Row` по головній осі (`mainAxisSize: max`) |
| Якомога менший / за дитиною | `Padding` (дитина + відступи), `Row` з `mainAxisSize: min`, `Text`, `ColoredBox` |
| Конкретний розмір, якщо дозволять | `SizedBox(width:, height:)`, `Image` з розмірами |

```dart
Center(child: Container(color: black))        // Size(800, 600): as big as possible
const Center(child: ColoredBox(color: black)) // Size.zero: no child, nothing to wrap
```

Два віджети, обидва «прямокутник із кольором», і протилежна поведінка без дитини. Цю
поведінку описано в документації кожного віджета («sizes itself to...»). Не вгадуй —
читай опис і перевіряй тестом (`tester.getSize`).

> ⚠️ **Нюанс.** `Container` — складений віджет: залежно від параметрів він будує `Align`,
> `Padding`, `ColoredBox`, `DecoratedBox`, `ConstrainedBox`, `LimitedBox` у різних поєднаннях.
> Тому його поведінка без дитини неочевидна. Якщо потрібне рівно щось одне — колір, відступ або розмір —
> бери спеціалізований віджет: `ColoredBox`, `Padding`, `SizedBox`.

## Flex: Row і Column

`Row` і `Column` — це один `Flex` з різною головною віссю. Розкладка `RenderFlex` іде так
(для `Row`, у `Column` осі міняються місцями):

1. **Негнучкі діти** (без `Expanded`/`Flexible`) розкладаються першими з **необмеженою
   шириною** і висотою до висоти `Row` (`0 <= h <= maxHeight`, або рівно `maxHeight` за
   `crossAxisAlignment: stretch`). Кожна бере скільки хоче.
2. **Залишок** ширини = `maxWidth` − сума ширин негнучких.
3. **Гнучкі діти** ділять залишок пропорційно до `flex`. `Expanded` отримує жорстку ширину
   своєї частки, `Flexible` — вільну (до своєї частки).
4. **Розмір `Row`**: по головній осі — `maxWidth` за `mainAxisSize: max` (типово), або
   сума дітей за `min`; по поперечній — висота найвищої дитини (у межах
   обмежень).
5. **Позиції** за `mainAxisAlignment` і `crossAxisAlignment`.

```dart
const Center(child: Row(children: [SizedBox(width: 50, height: 50)]))
// the Row: Size(800, 50): max along the main axis, the child's height across

const Center(
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [SizedBox(width: 50, height: 50)],
  ),
) // the Row: Size(50, 50)
```

### Expanded, Flexible, Spacer

```dart
Row(
  children: [
    const SizedBox(width: 48, height: 48),  // fixed
    Expanded(child: Text(title)),           // all the rest
    const SizedBox(width: 40, height: 40),  // fixed
  ],
)
```

- `Expanded(flex: n)` — «займи свою частку залишку цілком»: жорсткі обмеження по головній осі.
- `Flexible(flex: n)` — «можеш зайняти до своєї частки, але якщо тобі треба менше — бери
  менше»: вільні обмеження. `Expanded` — це окремий випадок: `Expanded` ≡
  `Flexible(fit: FlexFit.tight)`.
- `Spacer(flex: n)` — порожній `Expanded`: розсуває сусідів.

```dart
Row(
  children: [
    Text(label),
    const SizedBox(width: 8),
    Flexible(
      child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis),
    ),
  ],
)
```

Коротке значення займе свою ширину (`Flexible`), довге — усе місце, що лишилося, і
обріжеться трикрапкою. З `Expanded` коротке значення розтягнулося б на все місце, що лишилося:
для тексту це зазвичай непомітно, а для фону чи рамки — помітно.

> ⚠️ **Нюанс.** `Expanded` і `Flexible` — це `ParentDataWidget`: вони не створюють
> render-об'єкт, а записують `flex` у дані дитини для батька-`Flex`. Тому вони
> працюють **лише як безпосередні діти** `Row`, `Column` або `Flex`. `Expanded` усередині
> `Padding` усередині `Row` дає помилку `Incorrect use of ParentDataWidget`. Треба навпаки:
> `Expanded(child: Padding(...))`.

### SizedBox як розпірка

`SizedBox(width: 8)` у `Row` — фіксований проміжок, `SizedBox(height: 8)` у `Column` —
вертикальний. З Flutter 3.27 у `Row`/`Column` є параметр `spacing` — однаковий проміжок
між усіма дітьми; у старих туторіалах його немає.

> 🔁 **У CSS (flexbox):** `Row` ≈ `display: flex`, `Column` ≈ `flex-direction: column`,
> `mainAxisAlignment` ≈ `justify-content`, `crossAxisAlignment` ≈ `align-items`, `Expanded` ≈
> `flex: 1 1 0`, `Flexible` найближчий до `flex: 0 1 auto` (не більше за свою частку, але й не
> розтягується понад вміст), `spacing` ≈ `gap`.
>
> Де аналогія ламається:
> - у flexbox елементи типово **стискаються** (`flex-shrink: 1`) і можуть стати вужчими за
>   вміст; у Flutter негнучка дитина не стискається ніколи — не влізла, отже overflow;
> - у flexbox `align-items` типово `stretch`, у Flutter `crossAxisAlignment` типово
>   `center`;
> - `flex-basis` немає: частка `Expanded` рахується від залишку після негнучких дітей, а не від
>   розміру вмісту;
> - перенесення рядків (`flex-wrap`) у `Row` немає: для цього є окремий віджет `Wrap`.

## Дві класичні помилки

### «A RenderFlex overflowed by N pixels on the right»

```dart
Row(children: [Text('a very long text ...')]) // more than the screen width
```

Крок 1 розкладки `Row`: негнучка дитина отримує **необмежену** ширину. `Text` з
нескінченною шириною не переносить рядки і стає завширшки з увесь текст. Сума дітей більша за
ширину `Row`:

```
A RenderFlex overflowed by 100 pixels on the right.
```

У debug-збірці на місці переповнення малюється жовто-чорна смуга. Це не виняток,
який валить застосунок: помилка надсилається в `FlutterError.onError`, а в release смуги
немає, вміст просто обрізається.

Виправлення — сказати, яка дитина має поступитися: обгорнути її в `Expanded` або
`Flexible`. Тоді вона отримає обмежену ширину (залишок), і `Text` перенесе рядки або
обріже їх за `maxLines`/`overflow`.

Не виправлення (маскують причину): `SingleChildScrollView` навколо рядка «щоб не
сварилося», `FittedBox` навколо тексту, жорстка ширина «на око».

### «Vertical viewport was given unbounded height»

```dart
Column(
  children: [
    const Text('Header'),
    ListView(children: [/* ... */]), // error
  ],
)
```

Крок 1 розкладки `Column`: негнучка дитина отримує **необмежену висоту**. `ListView` по
осі прокручування хоче «якомога більше» — а максимум нескінченний. Виконати правило неможливо:

```
Vertical viewport was given unbounded height.
Viewports expand in the scrolling direction to fill their container. In this case, a vertical
viewport was given an unlimited amount of vertical space in which to expand. This situation
typically happens when a scrollable widget is nested inside another scrollable widget.
```

Виправлення за змістом:

- **Список має зайняти місце, що лишилося** (майже завжди саме це й потрібно) —
  `Expanded(child: ListView(...))`. Тепер `ListView` — гнучка дитина з жорсткою висотою
  залишку.
- **Список фіксованої висоти** — `SizedBox(height: 200, child: ListView(...))`.
- **Список усередині іншого скролу і короткий** — `ListView(shrinkWrap: true, physics: const
  NeverScrollableScrollPhysics())` або просто `Column`. `shrinkWrap` змушує список
  розкладати **всі** елементи, щоб дізнатися свою висоту, — на довгих списках це вбиває
  ліниве відмальовування. Для складних поєднань — `CustomScrollView` зі слайверами.

Споріднена помилка — `Expanded` у `Column`, яка сама отримала необмежену висоту
(наприклад, `Column` усередині `ListView`):

```
RenderFlex children have non-zero flex but incoming height constraints are unbounded.
```

«Займи місце, що лишилося» за нескінченного місця не має сенсу. Прибери `Expanded` або дай
`Column` скінченну висоту.

> 🔁 **У CSS:** аналог другої помилки — `height: 100%` у дитини, коли в батька `height:
> auto`: відсоток від невідомої висоти. Браузер мовчки обчислює `auto`, Flutter гучно падає.
> Це свідоме рішення: мовчазна поведінка браузера — джерело «чому в мене
> `overflow: auto` не скролить».

## LayoutBuilder: розкладка за доступним місцем

Іноді віджет має виглядати по-різному залежно від місця: дві колонки на широкому
екрані, одна — на вузькому. `LayoutBuilder` викликає `builder` **під час layout**, коли
обмеження від батька вже відомі:

```dart
LayoutBuilder(
  builder: (context, constraints) {
    final children = [Expanded(child: first), Expanded(child: second)];
    return constraints.maxWidth >= 600
        ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: children)
        : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
  },
)
```

Чому не `MediaQuery.sizeOf(context).width`? `MediaQuery` знає розмір **вікна**, а не місця,
яке дали віджету. Той самий компонент у бічній панелі завширшки 300 у вікні 1200 має бути
вузьким. `LayoutBuilder` відповідає на правильне запитання: «скільки місця в *мене*».

> ⚠️ **Нюанс.** `LayoutBuilder` перебудовує свою дитину, коли змінюються обмеження, —
> посеред фази layout. Це дорожче за звичайний віджет; не обгортай ним усе підряд. І не змінюй
> стан (`setState`) з його `builder`: він виконується під час layout.

> 🔁 **У CSS:** це container queries (`@container (min-width: 600px)`), а `MediaQuery` —
> media queries (`@media`). Container queries з'явилися в CSS нещодавно саме тому, що
> media queries відповідають не на те запитання.

## Як це влаштовано всередині

Розкладка — один прохід згори донизу і назад:

```dart
// inside a parent's performLayout
child.layout(childConstraints, parentUsesSize: true); // constraints go down
final childSize = child.size;                          // sizes go up
(child.parentData! as BoxParentData).offset = Offset(dx, dy); // the parent positions
```

1. Батько викликає `child.layout(constraints)`. Дитина у своєму `performLayout` робить те
   саме зі своїми дітьми, потім виставляє `size`, обов'язково всередині `constraints`
   (у debug це перевіряє assert).
2. Батько читає `child.size` і записує позицію дитини в `child.parentData.offset`.
   Позиція зберігається в даних, якими володіє батько, тому дитина її не знає.
3. Під час відмальовування батько малює дитину зі зміщенням: `context.paintChild(child, offset +
   childOffset)`.

Чому спроєктовано так:

- **Лінійний час.** Кожен render-об'єкт розкладається один раз за прохід (за
  винятком явних запитів intrinsic-розмірів, див. нижче). У CSS бувають багаторазові проходи
  (відсотки, `auto`, таблиці) — у Flutter розмір виводиться за O(N) від кількості render-об'єктів.
- **Межі перерозкладки (relayout boundary).** Якщо дитина отримала жорсткі обмеження або
  батько не читає її розмір (`parentUsesSize: false`), зміна розміру всередині дитини не
  може вплинути на батька. Тоді `markNeedsLayout` зупиняється на дитині, і
  перерозкладається лише її піддерево. У налагоджувальному виводі render-об'єктів це видно як
  позначку `relayoutBoundary=upN`.
- **Кеш.** Якщо обмеження ті самі, що минулого разу, і дитину не позначено брудною, `layout`
  повертається одразу.

Intrinsic-розміри (`IntrinsicWidth`, `IntrinsicHeight`) порушують лінійність: батько
питає дитину «якої ширини ти була б за такої висоти», і вона рекурсивно питає
своїх дітей ще до розкладки. На глибокому дереві це дорого, використовуй їх точково.

## Типові помилки

### SizedBox «не працює»

```dart
runApp(const SizedBox(width: 100, height: 100, child: ColoredBox(color: black)));
```

Увесь екран чорний. Кореню дали жорсткі обмеження розміром із вікно, і `SizedBox` не може їх
порушити. Виправлення: дати вільні обмеження батьком, який їх послаблює: `Center`,
`Align`, `UnconstrainedBox`.

### Expanded не у Flex

```dart
Row(children: [Padding(padding: const EdgeInsets.all(8), child: Expanded(child: title))])
```

```
Incorrect use of ParentDataWidget.
The ParentDataWidget Expanded(flex: 1) wants to apply ParentData of type FlexParentData to a
RenderObject, which has been set up to accept ParentData of incompatible type BoxParentData.
```

`Expanded` — лише безпосередньою дитиною `Row`,
`Column`, `Flex`. Поміняй місцями: `Expanded(child: Padding(...))`.

### Текст у Row без Flexible

`Row(children: [Icon(...), Text(longText)])` переповнюється на вузькому екрані. Обгорни `Text` в
`Expanded` або `Flexible` і задай `maxLines`/`overflow`, якщо потрібен один рядок.

### ListView у Column

Помилка про unbounded height. Майже завжди потрібно `Expanded(child: ListView(...))`.
`shrinkWrap: true` — лише для коротких списків.

### Розмір за MediaQuery замість місця

```dart
final wide = MediaQuery.sizeOf(context).width > 600;
```

Віджет у вузькій бічній панелі широкого вікна вважає себе широким. Для «моє місце» —
`LayoutBuilder`; `MediaQuery` — для рішень рівня всього екрана (наприклад, чи показувати
бічну панель узагалі).

### Подвійна нескінченність

`Row` усередині горизонтального `ListView` з `Expanded` усередині — помилка про non-zero flex.
Гнучкі діти мають сенс лише за скінченного місця по головній осі.

## Контрольні запитання

1. Сформулюй правило розкладки Flutter у трьох частинах. Що з цього знає дитина, а що —
   лише батько?
2. Чим жорсткі обмеження відрізняються від вільних? Наведи віджет, який дає дитині
   вільні обмеження, і віджет, який дає жорсткі.
3. Чому `SizedBox(width: 100, height: 100)` як корінь застосунку займає весь екран?
4. Передбач розмір `Padding(padding: EdgeInsets.all(10), child: SizedBox(width: 100, height:
   100))` усередині `Center` у вікні 800×600.
5. Чому `Container()` без дитини в `Center` займає все вікно, а `ColoredBox` — нуль?
6. Поясни порядок розкладки `Row`: хто першим отримує обмеження і які?
7. Чим `Expanded` відрізняється від `Flexible`? Коли різницю видно?
8. Чому довгий `Text` у `Row` переповнюється, хоча в `Column` він переніс би рядки?
9. Знайди помилку і запропонуй два різні виправлення залежно від задуму:
   ```dart
   Column(children: [const Text('Header'), ListView(children: items)])
   ```
10. Чому `shrinkWrap: true` у `ListView` — погане універсальне виправлення?
11. Чому `Expanded` не можна покласти в `Padding` усередині `Row`? Що таке `ParentDataWidget`?
12. Віджет має бути двоколонковим, якщо йому дісталося хоча б 600 пікселів ширини.
    Чому `MediaQuery` тут — неправильний інструмент?
13. Назви два місця, де flexbox і `Flex` типово поводяться по-різному.
14. Що таке межа перерозкладки і чому жорсткі обмеження її створюють?

## Вправи

Файли — у `flutter_exercises/lib/lesson_24/`, тести — у
`flutter_exercises/test/lesson_24_test.dart`. Тестове вікно — 800×600 логічних пікселів.
Тести перевіряють розміри через `tester.getSize` і `tester.getRect`.

### Вправа 1 ★ — передбач розміри

Файл `predict_sizes.dart`. Для дев'яти розкладок впиши розмір віджета з ключем `m`. Спершу
випиши обмеження, які отримує кожен віджет на шляху вниз, потім розмір на шляху вгору.

`flutter test test/lesson_24_test.dart --name "exercise 1"`

Підказки: таблиця стратегій розміру; що `Center` дає дитині; що `stretch` робить із
поперечною віссю.

### Вправа 2 ★★ — панель інструментів і пара «мітка — значення»

Файл `toolbar.dart`. `Toolbar`: висота 48, ліворуч квадрат 48×48, заголовок в один рядок на
все місце, що лишилося, з трикрапкою, праворуч `actions` квадратів 40×40 із проміжками 8.
`LabelValue`: мітка своєї ширини, проміжок 8, значення — не ширше за залишок, із трикрапкою, а
коротке — своєї ширини. Ніщо не переповнюється.

`flutter test test/lesson_24_test.dart --name "exercise 2"`

Підказки: яка дитина поступається місцем? `Expanded` чи `Flexible` — подивися на тест
«a short value takes only its width». Тестовий шрифт малює кожен символ квадратом розміру
шрифту (14).

### Вправа 3 ★★ — список під заголовком

Файл `headed_list.dart`. `HeadedList`: заголовок `Items (N)` заввишки 40, під ним прокручуваний
`ListView` з елементами заввишки 30 на все місце, що лишилося, — і у вікні, і в батькові меншого
розміру. Спершу напиши наївно (`Column` з `ListView`), прочитай помилку, потім виправ.

`flutter test test/lesson_24_test.dart --name "exercise 3"`

Підказки: розділ «Vertical viewport was given unbounded height».

### Вправа 4 ★★★ — адаптивна пара

Файл `adaptive_pair.dart`. Спроєктуй `AdaptivePair(first:, second:, breakpoint:)`: якщо
доступна ширина не менша за `breakpoint` — поруч, кожен на половину ширини і всю висоту; інакше
один під одним, кожен на половину висоти. Рішення залежить від місця, яке дав батько, а
не від розміру вікна; коли вікно змінюється, розкладка перемикається.

`flutter test test/lesson_24_test.dart --name "exercise 4"`

Підказки: `LayoutBuilder`, `Expanded`, `crossAxisAlignment`. Тест змінює розмір вікна через
`tester.view.physicalSize`.

## Далі

- [Understanding constraints](https://docs.flutter.dev/ui/layout/constraints) — 29 прикладів
  на те саме правило; пройди їх, передбачаючи результат до того, як прочитаєш відповідь.
- [Layouts in Flutter](https://docs.flutter.dev/ui/layout) — огляд віджетів розкладки.
- [`BoxConstraints`](https://api.flutter.dev/flutter/rendering/BoxConstraints-class.html) і
  [`Flex`](https://api.flutter.dev/flutter/widgets/Flex-class.html) — алгоритм розкладки `Flex`
  крок за кроком у документації.
- [Common Flutter errors](https://docs.flutter.dev/testing/common-errors) — overflow,
  unbounded height, `ParentDataWidget`.

Перед наступним уроком переконайся, що:

- [ ] для будь-якої невеликої розкладки можеш виписати обмеження згори донизу і розміри знизу
  вгору;
- [ ] розрізняєш tight, loose і unbounded і знаєш, хто які дає;
- [ ] знаєш, яка дитина `Row` отримує необмежену ширину і чому через це буває
  overflow;
- [ ] виправляєш «unbounded height» за змістом: `Expanded`, фіксована висота або слайвери.
