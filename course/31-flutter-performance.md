# 31. Продуктивність Flutter і власне малювання

> **Після уроку ти зможеш:**
> - передбачити, які віджети перебудуються після `setState`, і звузити rebuild через `const`,
>   розбиття на віджети та `builder`'и з `child`;
> - пояснити, що робить `RepaintBoundary`, і перевірити, що він допоміг;
> - вибрати між `ListView` і `ListView.builder` та пояснити, що саме в них «ліниве»;
> - намалювати своє через `CustomPainter` із правильним `shouldRepaint`;
> - написати власний `RenderBox`: `performLayout`, `paint`, hit testing, правильні `markNeeds*`;
> - вимірювати, а не вгадувати: profile-режим, performance overlay, DevTools.
>
> **Треба знати:** урок 21 (пам'ять і продуктивність у Dart), урок 22 (три дерева,
> `RenderObject`), урок 23 (`setState`), урок 24 (constraints, `size`), урок 30 (widget-тести,
> `paints`).

## Навіщо це

У Vue продуктивність UI — це здебільшого «не створювати зайвих реактивних залежностей» і
віртуальний скролінг для довгих списків. Перемальовування пікселів робить браузер, і ти на нього
майже не впливаєш (хіба що `will-change` і `contain`).

У Flutter конвеєр кадру повністю твій: **build** (віджети → елементи), **layout** (constraints
→ розміри), **paint** (команди малювання в шари), **composite** (шари → GPU). Кожна фаза може
стати вузьким місцем, і для кожної є свій інструмент:

| Фаза | Що дорожчає | Інструмент |
|---|---|---|
| build | перебудова великих піддерев | `const`, розбиття, `builder` з `child`, точкові підписки |
| layout | перерахунок розмірів багатьох об'єктів | relayout boundary, фіксовані розміри (`itemExtent`) |
| paint | перемальовування того, що не змінювалося | `RepaintBoundary`, `shouldRepaint` |
| список | побудова невидимого | ліниві списки (`ListView.builder`) |

На 60 Гц кадр має 16 мс, на 120 Гц — 8 мс, і в них мають вкластися build, layout і paint
(растеризація йде в окремому потоці). Правило уроку: спершу **виміряти**, потім оптимізувати те,
що показало вимірювання.

## Rebuild: що перебудовується після `setState`

### Як елемент вирішує, чи перебудовувати дитину

`setState` позначає елемент брудним; у наступному кадрі викликається його `build`, і для кожної
дитини `Element.updateChild` порівнює старий віджет із новим (урок 22):

- той самий **об'єкт** (`identical`) — дитину не чіпають узагалі: ні `build`, ні обходу її
  піддерева;
- інший об'єкт того самого типу й ключа — `update`: дитина перебудовується з новим віджетом;
- інший тип або ключ — старий елемент викидається, створюється новий.

`setState` перебудовує все піддерево, крім тих місць, де новий віджет — той самий об'єкт, що й
раніше. Тому всі прийоми нижче — способи повернути **той самий об'єкт** або **взагалі не
викликати `build` батька**.

### `const`

`const`-конструктор створює канонічний об'єкт під час компіляції: `const Expensive()` у кожному
виклику `build` — той самий екземпляр. Перевірено (вправа 1): після трьох `setState` батька
`const _Expensive()` збудувався 1 раз, `_Expensive()` без `const` — 4 рази.

> 🔁 **У Vue:** найближчий аналог — компілятор Vue 3, який піднімає статичні вузли шаблону
> (`hoistStatic`) і не порівнює їх під час перемальовування. У Flutter це робиш ти, словом
> `const`, а лінтер `prefer_const_constructors` підказує, де ти його забув.

> ⚠️ **Нюанс.** `const` працює лише тоді, коли **всі** аргументи — константи. `Text(title)` із
> полем `title` константою бути не може. Звідси наступні прийоми.

### Розбити віджет

Якщо часто змінюється маленька частина екрана, її стан має жити в маленькому віджеті:

```dart
// Wrong: every tick rebuilds the whole page, the heavy panel included.
class _PageState extends State<Page> {
  var _seconds = 0;
  // ... a Timer calls setState(() => _seconds++) every second

  @override
  Widget build(BuildContext context) => Column(
    children: [Text('Elapsed: $_seconds'), HeavyPanel(title: widget.title)],
  );
}
```

Виправлення — винести таймер і текст у власний `StatefulWidget`. Тепер `setState` викликається
в ньому, його `build` маленький, а сторінка не перебудовується, і `HeavyPanel` ніхто не чіпає.
Це вправа 2.

Окремий віджет кращий за допоміжний метод `Widget _buildHeader()`: метод викликається всередині
`build` батька й перебудовується разом із ним, а віджет — це окремий елемент, який можна
пропустити (той самий об'єкт), зробити `const`, дати йому власний стан.

### `builder` з `child`

`ValueListenableBuilder`, `ListenableBuilder`, `AnimatedBuilder`, `Consumer` приймають `child` —
піддерево, яке не залежить від значення. Його віджет створюється один раз ззовні builder'а й
передається всередину тим самим об'єктом:

```dart
ValueListenableBuilder<int>(
  valueListenable: counter,
  child: const ExpensiveChart(), // built once, passed in as the same object
  builder: (context, value, child) => Row(children: [Text('$value'), child!]),
)
```

Перевірено: за трьох змін `counter` builder виконався 4 рази, а дочірній віджет збудувався один
раз.

### Вужчі підписки

`MediaQuery.of(context)` підписує віджет на **всі** поля `MediaQuery` — він перебудується й
тоді, коли відкриється клавіатура (змінюється `viewInsets`). `MediaQuery.sizeOf(context)`
підписує лише на розмір. Те саме з Riverpod (урок 26):
`ref.watch(provider.select((s) => s.title))` перебудовує віджет, лише коли змінюється `title`.

## Paint: `RepaintBoundary`

Перемальовування у Flutter іде не по віджетах, а по **шарах**. Об'єкт, якому треба
перемалюватися (`markNeedsPaint`), піднімається до найближчого предка-**межі перемальовування**
(`isRepaintBoundary`) і перемальовує все під нею. Якщо межі немає аж до кореня маршруту,
перемалюється все, що під ним намальовано.

`RepaintBoundary` створює межу: під нею окремий шар, який перемальовується сам по собі, а коли
перемальовуються сусіди, використовується повторно як готова картинка. Перевірено: у `Column`
анімація (власний `CustomPainter` з `repaint: controller`) і статичний малюнок поруч. За 10 кадрів
анімації статичний малюнок перемалювався 11 разів без `RepaintBoundary` навколо анімації і 1 раз —
із ним.

Коли ставити:

- навколо того, що часто перемальовується само (анімація, індикатор, відео, графік у реальному
  часі), щоб не тягнути за собою сусідів;
- навколо дорогого статичного малюнка поруч із чимось анімованим.

Коли не ставити: всюди «про всяк випадок». Кожен шар — це пам'ять на текстуру і робота
композитора; межа навколо того, що завжди перемальовується разом із сусідами, лише додає
вартості. Багато віджетів уже ставлять її самі: кожен маршрут, кожен елемент `ListView` (параметр
`addRepaintBoundaries`).

> ⚠️ **Нюанс.** Перевірити, чи допомогла межа, можна візуально: `debugRepaintRainbowEnabled =
> true` (з `package:flutter/rendering.dart`) обводить кожен перемальований шар рамкою нового
> кольору на кожному кадрі. Блимає те, що перемальовується.

## Списки: що означає «лінивий»

```dart
ListView(children: [for (var i = 0; i < 1000; i++) ContactRow(i)])

ListView.builder(itemCount: 1000, itemBuilder: (context, i) => ContactRow(i))
```

Перше, що хочеться сказати: перший варіант будує всі 1000 рядків, другий — лише видимі.
Перевірено точніше: у першому варіанті **створено** 1000 об'єктів-віджетів (конструктори), але
**збудовано** (`build`, елементи, layout) — 17, стільки ж, скільки в другому. Viewport лінивий в
обох випадках: елементи створюються лише для видимих рядків і запасу по краях (`cacheExtent`,
типово 250 пікселів). Різниця в тому, що перший варіант тримає в пам'яті й на кожен rebuild
створює список усіх віджетів, а `builder` викликає функцію лише для потрібних індексів. Для 20
рядків різниці немає; для 100 000 (або нескінченної стрічки) — тільки `builder`.

Чому 17: вікно тесту 600 пікселів, рядки по 50 — видно 12; ще 250 пікселів запасу — 5 рядків.

**`itemExtent`.** Якщо всі рядки однакової висоти, скажи про це списку: `itemExtent: 48` (або
`prototypeItem`). Без нього viewport знає висоту лише збудованих рядків, а загальну висоту
прокручування **оцінює**; стрибок у кінець (`jumpTo(maxScrollExtent)`) і перетягування скролбара
неточні й можуть будувати рядки дорогою. З `itemExtent` індекс рядка за зміщенням обчислюється
діленням, і щоб зрозуміти, які рядки видно, layout рядків не потрібен. Вправа 5.

> 🔁 **У Vue:** `ListView.builder` + `itemExtent` — це `vue-virtual-scroller` із фіксованою
> висотою рядка (`item-size`), тільки вбудований. Різниця: у Flutter лінивість — властивість
> самого viewport'а, а не окремої бібліотеки, тому і `GridView`, і `CustomScrollView` зі
> slivers так само ліниві.

> ⚠️ **Нюанс.** `Column` усередині `SingleChildScrollView` — не лінивий: `Column` будує і
> розкладає всіх дітей. Для довгого вмісту — `ListView` або `CustomScrollView`.
> `shrinkWrap: true` у `ListView` теж убиває лінивість: щоб дізнатися свій розмір, список
> розкладає всіх дітей.

## `CustomPainter`: малюємо самі

Коли готових віджетів бракує (графік, діаграма, власна шкала), малюють на `Canvas`:

```dart
class GaugePainter extends CustomPainter {
  GaugePainter({required this.value, required this.color});

  final double value; // 0..1
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final track = Paint()
      ..color = color.withValues(alpha: 0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8;
    final bar = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    final rect = Offset.zero & size;
    canvas.drawArc(rect.deflate(4), math.pi, math.pi, false, track);
    canvas.drawArc(rect.deflate(4), math.pi, math.pi * value, false, bar);
  }

  @override
  bool shouldRepaint(GaugePainter oldDelegate) =>
      oldDelegate.value != value || oldDelegate.color != color;
}

// In a build method:
CustomPaint(size: const Size(120, 60), painter: GaugePainter(value: 0.7, color: Colors.teal))
```

(Тут `math` — `import 'dart:math' as math;`.)

- `paint(canvas, size)` отримує полотно в локальних координатах: (0, 0) — лівий верхній кут,
  `size` — розмір, який `CustomPaint` отримав у layout'і.
- `Paint` — пензель: колір, заливка чи контур, товщина, згладжування. Створювати його в `paint`
  дешево, це просто опис.
- `shouldRepaint(old)` викликається, коли `CustomPaint` отримав **новий** об'єкт painter'а
  (батько перебудувався). Повернув `false` — стара картинка використовується далі. Перевірено:
  новий painter з іншим кольором, але `shouldRepaint` завжди `false` — `paint` не викликається, на
  екрані старий колір. Це баг, який виглядає як «перестало оновлюватися».
- Зворотна помилка — `shouldRepaint => true` завжди: перемальовування на кожен rebuild батька.
  Порівнюй поля; для списків — `listEquals` з `package:flutter/foundation.dart`, бо `==` у `List`
  порівнює посилання (урок 15).

**Анімація без rebuild.** Якщо малюнок змінюється від `Animation` чи іншого `Listenable`, передай
його в `super(repaint: animation)`: `CustomPaint` підпишеться й викликатиме `paint` на кожну
зміну, не чіпаючи build і layout.

```dart
class PulsePainter extends CustomPainter {
  PulsePainter(this.animation) : super(repaint: animation);

  final Animation<double> animation;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(
      size.center(Offset.zero),
      size.shortestSide / 2 * animation.value,
      Paint()..color = const Color(0xFF3F51B5),
    );
  }

  @override
  bool shouldRepaint(PulsePainter oldDelegate) => oldDelegate.animation != animation;
}
```

Малюнок тестують матчером `paints` із `flutter_test` (урок 30): він записує команди малювання й
порівнює їх із шаблоном.

```dart
expect(
  find.byType(BarChart),
  paints
    ..rect(rect: const Rect.fromLTRB(0, 75, 50, 100), color: blue)
    ..rect(rect: const Rect.fromLTRB(50, 0, 100, 100), color: blue),
);
```

> ⚠️ **Нюанс.** `Paint` зберігає колір як числа з рухомою комою, тому `Color`'и, що пройшли через
> `Paint`, порівнюй за `toARGB32()`, а не через `==` між різними об'єктами кольору. Матчер
> `paints..rect(color: ...)` робить це сам.

## Власний `RenderBox`

`CustomPainter` лише малює, розмір йому задає `CustomPaint`. Коли треба керувати і **розміром**,
і **малюванням**, і **влучанням** (або дітьми), пишуть власний `RenderObject`. Так зроблено всі
базові віджети, і так пишуть, наприклад, таблицю, де одне малювання на всю видиму область
дешевше за тисячу віджетів-клітинок.

Дві частини:

1. **Віджет** — `LeafRenderObjectWidget` (без дітей), `SingleChildRenderObjectWidget` або
   `MultiChildRenderObjectWidget`. Він лише створює рендер-об'єкт (`createRenderObject`) і
   переносить у нього нові значення полів (`updateRenderObject`).
2. **`RenderBox`** — довгоживучий об'єкт із полями й логікою.

```dart
class Dot extends LeafRenderObjectWidget {
  const Dot({super.key, required this.diameter, required this.color});

  final double diameter;
  final Color color;

  @override
  RenderDot createRenderObject(BuildContext context) =>
      RenderDot(diameter: diameter, color: color);

  @override
  void updateRenderObject(BuildContext context, RenderDot renderObject) {
    renderObject
      ..diameter = diameter
      ..color = color;
  }
}

class RenderDot extends RenderBox {
  // Private named parameters: callers still write `diameter:` and `color:`.
  RenderDot({required this._diameter, required this._color});

  double get diameter => _diameter;
  double _diameter;
  set diameter(double value) {
    if (value == _diameter) return;
    _diameter = value;
    markNeedsLayout(); // the size depends on it
  }

  Color get color => _color;
  Color _color;
  set color(Color value) {
    if (value == _color) return;
    _color = value;
    markNeedsPaint(); // only the pixels depend on it
  }

  @override
  void performLayout() {
    size = constraints.constrain(Size.square(diameter));
  }

  @override
  bool hitTestSelf(Offset position) =>
      (position - size.center(Offset.zero)).distance <= size.shortestSide / 2;

  @override
  void paint(PaintingContext context, Offset offset) {
    context.canvas.drawCircle(
      offset + size.center(Offset.zero),
      size.shortestSide / 2,
      Paint()..color = _color,
    );
  }
}
```

Що тут важливо.

**`performLayout`.** Constraints прийшли згори (урок 24); об'єкт зобов'язаний виставити `size`,
який їх задовольняє. `constraints.constrain(desired)` вписує бажаний розмір у рамки: у
`SizedBox(width: 50, height: 30)` коло діаметром 100 отримає 50×30, і це правильно — батько
головніший. Нескінченні constraints (ширина в `Row`, висота в `ListView`) треба обробити: перевір
`constraints.hasBoundedWidth` і вибери скінченний розмір. Якщо взяти `constraints.maxWidth` як
ширину, у `Row` це нескінченність, і debug-збірка впаде з «RenderStripes object was given an
infinite size during layout».

**`paint`.** `offset` — де об'єкт розташований у шарі; малювати треба зі зміщенням. Малювати за
межами `size` можна, але це залізе на сусідів — обрізай `clipRect`, якщо вміст може вийти за
межі.

**Сетери з `markNeeds*`.** Об'єкт живе довго, а віджет перестворюється на кожен rebuild, і
`updateRenderObject` переписує всі поля. Тому сетер:
- порівнює зі старим значенням і нічого не робить, якщо воно те саме — інакше кожен rebuild
  батька запускав би layout або перемальовування;
- викликає **мінімально потрібне**: `markNeedsLayout`, якщо змінюється розмір (layout потім сам
  викличе перемальовування), `markNeedsPaint`, якщо змінюються лише пікселі. Колір, що викликав
  `markNeedsLayout`, змусить перерахувати розміри батька й, можливо, сусідів — заради пікселів.

**Приватні іменовані параметри.** `RenderDot({required this._diameter})` присвоює приватне поле,
а той, хто викликає, пише `RenderDot(diameter: 10)`: ім'я параметра — без підкреслення. Це нова
можливість Dart (у 3.14 працює, аналізатор сам пропонує її лінтом `prefer_initializing_formals`);
у старому коді й статтях пишуть довше:
`RenderDot({required double diameter}) : _diameter = diameter`.

**`hitTestSelf`.** Типово `false` (урок 27): об'єкт без нього не отримає тапів. Тут — лише
всередині кола.

**Інтринсики й сухий layout.** Якщо об'єкт ставлять в `IntrinsicHeight`, `Table` або рахують
його розмір «на пробу», фреймворк викликає `computeMinIntrinsicWidth`, `computeDryLayout` і
сусідні методи. Без них — assert у debug. Для вправи не потрібно, для бібліотечного віджета —
обов'язково.

> 🔁 **У Vue/вебі:** найближча аналогія — `<canvas>` із ручним малюванням і `ResizeObserver`.
> Різниця принципова: `RenderBox` бере участь у layout'і нарівні з рештою (отримує constraints,
> повідомляє розмір, може мати дітей), а canvas у DOM — чорна скринька фіксованого розміру.

## Вимірювати: режими збірки та інструменти

### Debug, profile, release

| | Debug | Profile | Release |
|---|---|---|---|
| Компіляція | JIT (урок 1) | AOT | AOT |
| Assert'и, перевірки | усі | немає | немає |
| Hot reload | так | ні | ні |
| DevTools | усе | продуктивність, пам'ять | немає |
| Для чого | писати код | **вимірювати** | користувачам |

Debug-збірка повільна за самою побудовою: JIT, assert'и на кожному кроці (перевірки constraints,
дерева, `setState`), налагоджувальна інформація. Анімація, яка смикається в debug, може бути
плавною в release. **Продуктивність вимірюють лише в profile**: `flutter run --profile` (на
десктопі й пристрої; емулятор і веб спотворюють результати).

### Performance overlay

`MaterialApp(showPerformanceOverlay: true)` або кнопка в DevTools малює поверх застосунку два
графіки: верхній — растеризація (raster thread, GPU-частина), нижній — UI thread (build, layout,
paint на Dart). Кожна смуга — кадр; червона — кадр не вклався в бюджет. Нижній червоний — дорого
у твоєму Dart-коді; верхній — сцена важка для GPU (багато `saveLayer`, прозорість, тіні, кліпи
зі згладжуванням).

### DevTools

- **Performance**: часова шкала кадрів, для повільного кадру — розбивка на build, layout, paint
  з іменами віджетів. Увімкни «Track widget builds», щоб бачити, що будувалося.
- **Rebuild stats** (у Flutter Inspector/Performance): лічильники rebuild'ів за віджетами за час
  запису. Віджет, який без причини перебудовується щокадру, видно одразу.
- **CPU profiler**: де витрачається час у Dart-коді (той самий, що в уроці 21).
- Прапорці з коду: `debugProfileBuildsEnabled`, `debugProfileLayoutsEnabled`,
  `debugProfilePaintsEnabled` додають події build/layout/paint кожного віджета на часову шкалу;
  `debugRepaintRainbowEnabled` показує перемальовування.

### Порядок роботи

1. Відтворити гальмування в **profile**-збірці.
2. Overlay: який потік червоний?
3. DevTools: який кадр повільний і що в ньому дорого — build, layout чи paint, які віджети.
4. Застосувати прийом із цього уроку для цієї фази.
5. Виміряти знову. Немає покращення — відкотити: оптимізація без ефекту — просто складність.

## Як це влаштовано всередині

**Брудні списки.** `setState` кладе елемент у список брудних елементів `BuildOwner`;
`markNeedsLayout` — об'єкт (або найближчу **межу layout'у**) у список `PipelineOwner`;
`markNeedsPaint` — найближчу межу перемальовування. У кадрі фреймворк обходить лише ці списки:
build брудних елементів, layout брудних об'єктів, paint брудних шарів. Тому вартість кадру
пропорційна тому, що змінилося, а не розміру дерева — якщо ти не позначаєш зайвого.

**Межа layout'у** виникає сама: об'єкт, чий розмір не може вплинути на батька (батько дав tight
constraints, або об'єкт `sizedByParent`, або батько не використовує розмір дитини), зупиняє
поширення `markNeedsLayout` угору. Тому фіксовані розміри (`SizedBox`, `itemExtent`) дешевші, ніж
«за вмістом».

**`const`.** `const`-віджети канонізуються компілятором: один об'єкт на всю програму.
`identical` виконується за одне порівняння вказівників, тому пропуск піддерева безкоштовний.

## Типові помилки

**1. Уся сторінка в одному `StatefulWidget`.** Стан, що часто змінюється (таймер, позиція
прокручування, наведення миші), у корені екрана перебудовує екран на кожну зміну. Винось у
маленький віджет або `builder`.

**2. `ListView(children: [...])` для тисяч рядків із даних.** Плюс `shrinkWrap: true` або `Column`
у `SingleChildScrollView` — лінивість утрачено. `ListView.builder` з `itemExtent`.

**3. `shouldRepaint => false` за змінних даних.** Малюнок «замерзає». Порівнюй усі поля, від яких
залежить `paint`.

**4. `shouldRepaint => true` завжди.** Перемальовування на кожен rebuild батька, навіть якщо
дані ті самі.

**5. `==` для списків у `shouldRepaint`.** `oldDelegate.values != values` — `true` для нового
списку з тими самими числами. `listEquals`.

**6. `markNeedsLayout` у сетері кольору** — або сетер без перевірки на рівність. Зайві layout'и
на кожен rebuild.

**7. Вимірювання в debug.** «Список гальмує» в debug — не привід оптимізувати. Profile-збірка.

**8. `RepaintBoundary` навколо всього.** Пам'ять на шари й робота композитора без виграшу.

## Контрольні запитання

1. Батько викликав `setState`. Які діти перебудуються, а які ні? За яким правилом елемент
   це вирішує?
2. Чому `const Expensive()` не перебудовується під час rebuild батька, а `Expensive()` —
   перебудовується, хоча аргументів немає в обох випадках?
3. Чим окремий віджет кращий за метод `Widget _buildHeader()` з погляду rebuild'ів?
4. Навіщо `ValueListenableBuilder` параметр `child`? Що буде, якщо створити той самий віджет
   прямо в `builder`?
5. Чому `MediaQuery.sizeOf(context)` кращий за `MediaQuery.of(context).size`?
6. Що робить `RepaintBoundary`? Коли він шкодить?
7. Скільки рядків збудує `ListView(children: [... 1000 rows ...])` у вікні на 12 рядків? А
   скільки віджетів створить? Чим відрізняється `ListView.builder`?
8. Навіщо `itemExtent`, якщо `ListView.builder` і так лінивий?
9. Знайди помилку:

   ```dart
   @override
   bool shouldRepaint(ChartPainter old) => old.points != points;
   ```

   де `points` — `List<Offset>`, який батько щоразу збирає заново.

10. Як перемальовувати `CustomPainter` 60 разів на секунду від анімації, не перебудовуючи віджети?
11. У власному `RenderBox` сетер `color` викликає `markNeedsLayout()`. Що не так і що буде з
    продуктивністю?
12. Власний `RenderBox` поставили в `Row`, і застосунок упав з помилкою про нескінченний розмір.
    Чому і як виправити `performLayout`?
13. Чому продуктивність вимірюють у profile-режимі, а не в debug? Що ввімкнено в debug, чого
    немає в profile?
14. Performance overlay: верхній графік зелений, нижній — червоний. Де шукати проблему?

## Вправи

```bash
cd flutter_exercises
flutter test test/lesson_31_test.dart --name "exercise 1"
```

### 1. ★ Передбач: rebuild'и, списки, перемальовування

Файл: `lib/lesson_31/predictions.dart`. Чотири прогнози: скільки разів збудуються `const` і
не-`const` діти; скільки разів виконається builder і його `child`; скільки рядків збудує лінивий
список; чи буде `paint` за `shouldRepaint == false`.

`--name "exercise 1"`.

### 2. ★★ Лічильник, що цокає, і важка панель

Файл: `lib/lesson_31/ticker_page.dart`, `TickerPage`. Лічильник секунд оновлюється щосекунди, а
`HeavyPanel` (дано, не змінюй) будується один раз і наново — лише коли змінюється заголовок.
Таймер не повинен пережити віджет.

`--name "exercise 2"`. Підказки: розділ «Розбити віджет»; хто має володіти таймером; чому
`TickerPage` може залишитися `StatelessWidget`.

### 3. ★★ Стовпчикова діаграма на `CustomPainter`

Файл: `lib/lesson_31/bar_chart.dart`: `BarChartPainter` і `BarChart`. Геометрія стовпців — у
doc-коментарі; тест перевіряє її матчером `paints`.

`--name "exercise 3"`. Підказки: розділ «`CustomPainter`»; `listEquals`; що малювати для
порожнього списку; чи потрібен `RepaintBoundary` навколо діаграми і чому (тест цього не вимагає —
виріши сам).

### 4. ★★★ Спроєктуй: власний `RenderBox`

Файл: `lib/lesson_31/stripes.dart`: віджет `Stripes` і `RenderStripes`. Смуги кольорів, що
чергуються; розмір за constraints з обробкою нескінченної ширини; сетери з правильними
`markNeeds*` і перевіркою на рівність; влучання по всій площі.

`--name "exercise 4"`. Підказки: розділ «Власний `RenderBox`» і приклад `RenderDot`; що означає
`constraints.constrain`; `debugNeedsLayout`/`debugNeedsPaint` у тесті показують, що ти позначив;
`clipRect`, якщо смуги не вміщаються.

### 5. ★★ Список на сто тисяч контактів

Файл: `lib/lesson_31/contact_list.dart`, `ContactList`. Будує лише видиме й миттєво стрибає в
кінець.

`--name "exercise 5"`. Підказки: розділ «Списки: що означає „лінивий“»; який параметр дає змогу
обчислити рядок за зміщенням діленням.

## Далі

- [Performance best practices](https://docs.flutter.dev/perf/best-practices).
- [Flutter performance profiling](https://docs.flutter.dev/perf/ui-performance).
- [CustomPainter](https://api.flutter.dev/flutter/rendering/CustomPainter-class.html).
- [RenderBox](https://api.flutter.dev/flutter/rendering/RenderBox-class.html) — розділ про
  протокол layout'у.

Перед проєктами переконайся, що:

- [ ] передбачаєш, що перебудується після `setState`, і знаєш три способи це звузити;
- [ ] розумієш, що ліниві і `ListView`, і `ListView.builder`, але по-різному, і навіщо `itemExtent`;
- [ ] пишеш `shouldRepaint`, який порівнює всі вхідні дані;
- [ ] можеш написати `RenderBox` з `performLayout`, `paint`, `hitTestSelf` і сетерами;
- [ ] вимірюєш у profile-режимі й знаєш, що показує кожен графік overlay.
