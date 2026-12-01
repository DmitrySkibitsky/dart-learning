# 27. Введення: жести, фокус, Shortcuts і Actions

> **Після уроку ти зможеш:**
> - обрати між `GestureDetector` і `Listener` та пояснити, чому тап «не доходить» до віджета
>   (hit testing, `HitTestBehavior`, арена жестів);
> - керувати фокусом через `FocusNode`, `Focus` і `FocusScope` та передбачити порядок обходу за
>   Tab;
> - обробляти клавіші так, щоб вони правильно спливали ланцюжком фокуса;
> - відокремити команди від клавіш через `Shortcuts` → `Intent` → `Actions`;
> - володіти `TextEditingController` і `FocusNode` без витоків і без втрати тексту під час rebuild.
>
> **Треба знати:** урок 22 (три дерева, `RenderObject`), урок 23 (життєвий цикл `State`,
> `dispose`), урок 24 (layout: хто якого розміру), урок 25 (`BuildContext` і пошук предків).

З цього уроку у вправах з'являється Material (`TextField`, `Scaffold`, діалоги). Як пояснено
в уроці 22, його імпортують з пакета `material_ui`, а не з SDK:
`import 'package:material_ui/material_ui.dart';` — залежність уже є в
`flutter_exercises/pubspec.yaml`. Фрагменти коду нижче передбачають цей імпорт і
`package:flutter/services.dart` (там `LogicalKeyboardKey`).

## Навіщо це

У браузері введення дістається тобі задарма: DOM сам вирішує, на який елемент припав клік
(`document.elementFromPoint`), подія спливає від цілі до `document`, у кожного `<input>` є фокус,
Tab ходить за `tabindex`, а `@keydown.ctrl.s` у Vue вішає обробник одним рядком.

У Flutter немає DOM. Є дерево `RenderObject`'ів, яке саме малює пікселі, і рушій, який віддає
фреймворку сирі події: «палець опустився в точці (312, 140)», «натиснуто фізичну клавішу
0x00070016». Усе інше — хто отримав тап, що означає «подвійний тап», у кого фокус, що робить
Ctrl+S — фреймворк будує сам, на Dart, і це можна побачити й змінити. Тому багато речей, які
у вебі «просто працюють», тут вимагають розуміння механіки:

- кнопка без фону не реагує на тап по порожньому місцю;
- `onTap` спрацьовує із затримкою, якщо в того самого детектора є `onDoubleTap`;
- Ctrl+A в текстовому полі не виділяє текст, бо вище деревом хтось повісив свій Ctrl+A;
- контролер, створений у `build`, стирає введений текст на кожному rebuild.

Урок розбирає три підсистеми: вказівник (миша, тач), фокус і клавіатура, команди.

## Вказівник: від пікселя до `onTap`

### Hit testing

Коли палець торкається екрана, рушій надсилає `PointerDownEvent` з координатою.
`GestureBinding` питає кореневий `RenderView`: «хто в цій точці?». Кожен `RenderBox`
відповідає методом `hitTest(result, position:)`:

```dart
// Simplified RenderBox.hitTest from the framework.
bool hitTest(BoxHitTestResult result, {required Offset position}) {
  if (size.contains(position)) {
    if (hitTestChildren(result, position: position) || hitTestSelf(position)) {
      result.add(BoxHitTestEntry(this, position));
      return true;
    }
  }
  return false;
}
```

Обхід іде згори донизу деревом, а серед дітей — від верхнього за малюванням до нижнього (у `Stack`
останню дитину малюють поверх, і її перевіряють першою). У результат (`HitTestResult`) потрапляє
**шлях**: найглибший об'єкт, у який влучили, і всі його предки, від глибокого до кореня. Потім
кожну подію цього дотику (down, move, up) розсилають цим шляхом.

> 🔁 **У JS:** схоже на `elementFromPoint` плюс спливання: подію отримує ціль і всі її предки.
> Різниця в тому, що у Flutter шлях обчислюється один раз на `PointerDownEvent` і закріплюється:
> якщо палець виїде за межі віджета, move і up однаково прийдуть тим самим отримувачам. Це як
> `setPointerCapture` у DOM, тільки за замовчуванням і завжди.

Головне: `hitTestSelf` за замовчуванням `false`. `RenderBox` «влучає», лише якщо влучив хтось із
його дітей або якщо він сам заявив, що непрозорий для влучань. `ColoredBox`, `DecoratedBox`
з фоном, `Text`, `Image` — заявляють. `SizedBox`, `Padding`, `Center`, `Column` — ні: це
геометрія, а не «речовина».

### `Listener` і `HitTestBehavior`

`Listener` — найнижчий рівень: він отримує сирі `PointerEvent`'и (`onPointerDown`,
`onPointerMove`, `onPointerUp`, `onPointerSignal` для коліщатка), без жодної інтерпретації. Його
`RenderObject` (`RenderPointerListener`) бере участь у hit testing за правилом з параметра
`behavior`:

| `HitTestBehavior` | Чи влучає сам | Чи пропускає тих, хто під ним |
|---|---|---|
| `deferToChild` (за замовчуванням у `GestureDetector` з дитиною) | лише якщо влучили в дитину | — |
| `opaque` | так, усюди у своїх межах | ні: сусідів нижче в `Stack` не перевіряють |
| `translucent` | так, усюди у своїх межах | так: сусідів нижче теж перевіряють |

Приклад, на якому спотикаються всі:

```dart
GestureDetector(
  onTap: () => print('tap'),
  child: const SizedBox(
    width: 100,
    height: 100,
    child: Center(
      child: SizedBox(width: 10, height: 10, child: ColoredBox(color: Colors.red)),
    ),
  ),
)
```

Тап по червоному квадрату друкує `tap`. Тап у кут великого квадрата — нічого: `SizedBox` і
`Center` самі не влучають, червоний квадрат не під пальцем, отже й `GestureDetector` з
`deferToChild` не влучив. Лікується `behavior: HitTestBehavior.opaque` (увесь прямокутник 100×100
стає «твердим») або фоном.

> ⚠️ **Нюанс.** `SizedBox.expand()` без дитини всередині `GestureDetector` теж нічого не ловить,
> хоч і займає весь екран: у ньому нема чому влучати. Це часте «чому не працює onTap». Якщо
> в `GestureDetector` взагалі немає `child`, він сам за замовчуванням стає `translucent` — але
> лише за відсутності дитини.

`translucent` потрібен рідко: коли об'єкт згори має *бачити* дотик, але не заважати тим, хто під
ним, теж його отримати. Наприклад, прозорий шар, який рахує кліки для аналітики.

### `GestureDetector` і арена жестів

`GestureDetector` будує `Listener` і на кожен `PointerDownEvent` створює розпізнавачі
(`GestureRecognizer`): `TapGestureRecognizer`, якщо задано `onTap`; `DoubleTapGestureRecognizer`
для `onDoubleTap`; `VerticalDragGestureRecognizer` для `onVerticalDragStart` і так далі. Усі
розпізнавачі всіх детекторів на шляху hit test'у потрапляють в одну **арену** (`GestureArena`) для
цього дотику. Кожен стежить за потоком подій і в якийсь момент каже «це моє» (`accept`) або
«не моє» (`reject`). Правила розв'язання:

1. Хто першим оголосив перемогу, той і виграв; решту викидають.
2. Якщо всі, крім одного, здалися, той, хто лишився, перемагає.
3. Якщо на `PointerUpEvent` ніхто не оголосив перемогу, арену «підмітають» (`sweep`): перемагає
   **перший** учасник, тобто розпізнавач найглибшого віджета на шляху.

Звідси поведінка, яка здається дивною, доки не знаєш правил.

**Вкладені детектори.** Зовнішній `GestureDetector(onTap)` навколо внутрішнього
`GestureDetector(onTap)`: тап по внутрішньому викликає лише `inner`. Обидва tap-розпізнавачі
в арені, ніхто не оголосив перемогу до відпускання, sweep віддає перемогу першому — внутрішньому.

**Тап і перетягування.** Зовнішній `onVerticalDragStart`, внутрішній `onTap`. Якщо палець
зсунувся більш ніж на `kTouchSlop` (18 логічних пікселів) по вертикалі, drag-розпізнавач
оголошує перемогу, і тап скасовується. Якщо не зсунувся — тап перемагає на відпусканні. Так
кнопки всередині `ListView` натискаються, а сам список прокручується.

**Подвійний тап затримує одинарний.** `GestureDetector(onTap: ..., onDoubleTap: ...)`: після
першого тапу неможливо зрозуміти, чи буде другий. `DoubleTapGestureRecognizer` утримує арену
(`hold`) до `kDoubleTapTimeout` = 300 мс. Перевірено тестом:

```dart
final log = <String>[];
await tester.pumpWidget(
  Directionality(
    textDirection: TextDirection.ltr,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => log.add('down'),
      onTap: () => log.add('tap'),
      onDoubleTap: () => log.add('double'),
      child: const SizedBox.expand(),
    ),
  ),
);
await tester.tapAt(const Offset(10, 10));
print(log); // []
await tester.pump(const Duration(milliseconds: 100));
print(log); // []
await tester.pump(const Duration(milliseconds: 250));
print(log); // [down, tap]
```

Навіть `onTapDown` прийшов лише через 300 мс: тап-розпізнавач не знав, що переможе, доки
подвійний не здався. Якщо кнопці потрібен миттєвий відгук, не вішай на неї `onDoubleTap`.

**Сусіди в `Stack` і `translucent`.** Два повнорозмірні `GestureDetector(behavior:
translucent, onTap: ...)` один над одним. Обидва влучають у hit test (верхній пропускає вниз),
обидва розпізнавачі в арені — але тап лише один, у верхнього. `Listener`'и в тій самій ситуації
отримають `onPointerDown` обидва: у них немає арени, їм нема кого перемагати. Це перша вправа
уроку.

> 🔁 **У JS:** у DOM немає арени: `click` і `dblclick` приходять обидва, і ти сам вирішуєш в
> обробнику, що важливіше; `stopPropagation` зупиняє спливання. У Flutter немає
> `stopPropagation` для жестів: замість нього конкуренція в арені, де перемагає один. Для сирих
> подій (`Listener`) спливання є завжди, і його не зупинити.

### Що обрати

- Кнопка, посилання, картка — готові віджети (`InkWell`, `TextButton`), вони дають ще й
  семантику для screen reader'ів і курсор миші.
- Власний жест (тап, довге натискання, drag, масштабування) — `GestureDetector`.
- Треба знати про кожен рух незалежно від жестів (малювання пальцем, власний скролбар,
  коліщатко миші через `onPointerSignal`) — `Listener`.
- Наведення миші — `MouseRegion` (`onEnter`, `onExit`, `onHover`, `cursor`). У `Listener` немає
  подій входу й виходу, у миші без натискання немає «дотику».

## Фокус

Клавіатурна подія не має координати: її нікуди «кинути» hit test'ом. Отримувача визначає
**фокус**. У Flutter фокус — окреме дерево об'єктів `FocusNode`, паралельне дереву віджетів.

### `FocusNode`, `Focus`, дерево фокуса

`FocusNode` — довгоживучий об'єкт (як контролер), який знає: чи може він отримати фокус
(`canRequestFocus`), чи є фокус у нього (`hasPrimaryFocus`) або в когось із нащадків
(`hasFocus`), хто його батько. Віджет `Focus` вставляє вузол у дерево фокуса за місцем у дереві
віджетів: батьківський вузол — найближчий `Focus` вище.

```dart
class FocusDemo extends StatefulWidget {
  const FocusDemo({super.key});

  @override
  State<FocusDemo> createState() => _FocusDemoState();
}

class _FocusDemoState extends State<FocusDemo> {
  // Created once, disposed with the state: the node outlives every build.
  final _node = FocusNode(debugLabel: 'demo');

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _node,
      onFocusChange: (focused) => print('focused: $focused'),
      child: ListenableBuilder(
        listenable: _node,
        builder: (context, _) => GestureDetector(
          onTap: _node.requestFocus,
          child: Container(
            padding: const EdgeInsets.all(16),
            color: _node.hasFocus ? Colors.blue : Colors.grey,
            child: const Text('click me'),
          ),
        ),
      ),
    );
  }
}
```

`requestFocus()` робить вузол **первинним фокусом** (`FocusManager.instance.primaryFocus`); усі
його предки отримують `hasFocus == true`. Вузол — `ChangeNotifier`, тому `ListenableBuilder`
перемальовується, коли змінюється фокус.

> ⚠️ **Нюанс.** `Focus` без `focusNode` створює і знищує вузол сам — зручно, якщо вузол не
> потрібен ззовні. Якщо передаєш свій, ти ним володієш: створити в `initState` (або полем
> `State`), `dispose` у `dispose`. Створити в `build` — означає на кожен rebuild отримати новий
> вузол, втратити фокус і допустити витік старого (урок 23: усе довгоживуче — у `State`, не в
> `build`).

Дізнатися, чи є фокус усередині піддерева, без власного вузла: `Focus.of(context).hasFocus` з
`Builder` під `Focus` (урок 25: `of` шукає вгору від `context`, тому потрібен контекст *під*
`Focus`).

### `FocusScope` і обхід за Tab

`FocusScopeNode` — вузол, який пам'ятає, хто з його нащадків був у фокусі останнім, і обмежує
обхід. Кожен маршрут `Navigator` (екран, діалог) — окремий `FocusScope`: коли відкривається
діалог, фокус переходить у його scope; коли діалог закривається, scope екрана повертає фокус
тому, хто мав його до діалогу.

Tab і Shift+Tab — не магія рушія, а звичайні шорткати, які `WidgetsApp` реєструє за
замовчуванням: Tab → `NextFocusIntent`, Shift+Tab → `PreviousFocusIntent`. Action шукає
наступний вузол через `FocusTraversalPolicy` найближчої `FocusTraversalGroup`. Політика за
замовчуванням — `ReadingOrderTraversalPolicy`: у порядку читання за геометрією на екрані (зліва
направо, згори донизу з урахуванням `Directionality`), а не в порядку коду.

```dart
FocusTraversalGroup(
  policy: OrderedTraversalPolicy(),
  child: Column(
    children: [
      FocusTraversalOrder(
        order: const NumericFocusOrder(2),
        child: TextField(decoration: const InputDecoration(labelText: 'second')),
      ),
      FocusTraversalOrder(
        order: const NumericFocusOrder(1),
        child: TextField(decoration: const InputDecoration(labelText: 'first')),
      ),
    ],
  ),
)
```

> 🔁 **У вебі:** `tabindex="2"` і `tabindex="1"`. Відмінність: у DOM порядок за замовчуванням —
> порядок у документі; у Flutter — геометрія на екрані. Група (`FocusTraversalGroup`) — як
> компонент, у якому Tab спершу обходить усе всередині, а потім виходить назовні.

Не брати участі в обході: `Focus(skipTraversal: true)` (фокус можна отримати кліком, але не
Tab'ом) або `canRequestFocus: false`. Прибрати цілу гілку з фокуса — `ExcludeFocus`: так ховають
невидимі вкладки в `IndexedStack`, щоб Tab не йшов у прихований екран.

## Клавіатура

### Події клавіш

Сучасний API — `KeyEvent`. Старі `RawKeyEvent` і `RawKeyboardListener` позначені як deprecated
з Flutter 3.18, але досі трапляються в статтях і відповідях на Stack Overflow. Три види:

- `KeyDownEvent` — клавішу натиснули;
- `KeyRepeatEvent` — клавішу тримають, ОС надіслала автоповтор;
- `KeyUpEvent` — відпустили.

Подія має `logicalKey` (що надруковано на клавіші в поточній розкладці: `LogicalKeyboardKey.keyA`),
`physicalKey` (де клавіша на клавіатурі: `PhysicalKeyboardKey.keyA` — та сама позиція в будь-якій
розкладці) і `character` (який символ ввести, якщо є). Натиснуті модифікатори —
`HardwareKeyboard.instance.isControlPressed` і сусідні гетери.

> ⚠️ **Нюанс.** Якщо обробляєш «стрілку вниз» лише на `KeyDownEvent`, утримання клавіші
> зсуне виділення на один крок. Користувач чекає, що утримання гортає: обробляй і
> `KeyRepeatEvent`, а `KeyUpEvent` пропускай.

### Спливання ланцюжком фокуса

Подія клавіші приходить **первинному фокусу**, а потім іде вгору його предками в дереві фокуса,
доки хтось не відповість `KeyEventResult.handled`:

```dart
Focus(
  onKeyEvent: (node, event) {
    if (event is KeyDownEvent) print('outer');
    return KeyEventResult.handled;
  },
  child: Focus(
    onKeyEvent: (node, event) {
      if (event is KeyDownEvent) print('inner');
      return KeyEventResult.ignored; // let the ancestors see it
    },
    autofocus: true,
    child: const SizedBox(),
  ),
)
```

Натискання A друкує `inner`, потім `outer`. Три можливі відповіді:

| `KeyEventResult` | Що далі |
|---|---|
| `handled` | подію поглинуто, предки її не бачать, рушій не віддасть її ОС |
| `ignored` | подія йде до наступного предка; якщо всі проігнорували — іде в ОС/текстове введення |
| `skipRemainingHandlers` | предки не бачать, але подія вважається необробленою (іде в ОС) |

> 🔁 **У JS:** це `keydown`, що спливає від `document.activeElement`, де `handled` —
> `stopPropagation()` + `preventDefault()`. Відмінність: у DOM спливання йде деревом елементів, а
> тут деревом *фокуса*. Зазвичай вони збігаються, але віджет в `Overlay` (випадне меню, редактор
> поверх таблиці) має батьком у дереві фокуса свій маршрут або overlay, а не віджет, який його
> відкрив. Клавіші з такого редактора до таблиці не дійдуть — іноді це саме те, що треба.

Тут же й найнеочевидніша пастка введення. Текстові поля обробляють Backspace, стрілки, Ctrl+A не
у своєму `onKeyEvent`, а через шорткати (`DefaultTextEditingShortcuts`), які `WidgetsApp` ставить
*на самій верхівці* дерева. Отже, будь-який `Shortcuts` чи `Focus(onKeyEvent)` між полем і коренем
застосунку бачить клавіші поля **раніше** за саме поле. Перевірено:

```dart
MaterialApp(
  home: Scaffold(
    body: CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyA, control: true): () => print('mine'),
      },
      child: const TextField(autofocus: true),
    ),
  ),
)
```

Ctrl+A в полі друкує `mine`, а текст не виділяється. Якщо в списку навколо поля є обробник
стрілок, курсор у полі перестане ходити. Рішення: обробник перевіряє, що фокус не в текстовому
полі; або поле виносять з-під `Focus` списку (наприклад, в `Overlay`); або шорткати вішають на
вузол, який сам отримує фокус, а не на спільного предка.

## Команди: Shortcuts → Intent → Actions

Можна обробляти все в `onKeyEvent` через `if (key == ... && isControlPressed)`. Так пишуть першу
версію і впираються в стіну:

- одна й та сама команда «зберегти» викликається клавішею, кнопкою на панелі й пунктом меню — три
  місця виклику однієї логіки;
- користувач хоче перепризначити клавішу;
- кнопка має бути сірою, коли нема чого зберігати, а клавіша — нічого не робити;
- підказка кнопки має показувати поточну клавішу, а не захардкоджений рядок.

Flutter розділяє це на три шари:

1. **`Intent`** — *що* хочуть зробити, незмінне значення без логіки: `SaveIntent()`,
   `MoveSelectionIntent(direction)`.
2. **`Shortcuts`** — які клавіші (`ShortcutActivator`) означають який `Intent`. Це віджет
   з `Focus` усередині: він дивиться на клавіші, що спливають з його піддерева.
3. **`Actions`** — *як* виконати `Intent` тут: мапа `Type` інтенту → `Action`. Шукають вгору від
   місця, де виник інтент, найближчу відповідну.

```dart
class SaveIntent extends Intent {
  const SaveIntent();
}

class Editor extends StatelessWidget {
  const Editor({super.key, required this.onSave});

  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Shortcuts(
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.keyS, control: true): SaveIntent(),
      },
      child: Actions(
        actions: {
          SaveIntent: CallbackAction<SaveIntent>(onInvoke: (_) => onSave()),
        },
        child: Builder(
          builder: (context) => Column(
            children: [
              // The same intent from a button: no key involved.
              TextButton(
                onPressed: () => Actions.invoke(context, const SaveIntent()),
                child: const Text('Save'),
              ),
              const Expanded(child: TextField(maxLines: null, autofocus: true)),
            ],
          ),
        ),
      ),
    );
  }
}
```

Що відбувається на Ctrl+S у полі:

1. Подія спливає від фокуса поля вгору; перший на шляху — `Focus` усередині `Shortcuts`.
2. `ShortcutManager` шукає активатор, який приймає цю подію: `SingleActivator` перевіряє
   клавішу і те, що натиснуто рівно вказані модифікатори.
3. Знайшов `SaveIntent` → шукає `Action` для `SaveIntent` вгору від **поточного фокуса**
   (`Actions.maybeFind`). Якщо знайшов і `action.isEnabled(intent)` — викликає `invoke` і
   відповідає `handled`. Якщо action немає або його вимкнено — `ignored`, подія йде далі, ніби
   шорткату не було.

Останнє важливо: вимкнена команда не «з'їдає» клавішу. Ctrl+S може обробити хтось вище.

> 🔁 **У Vue:** найближче — `provide`/`inject` для обробників команд плюс глобальний keymap.
> `Intent` — як ім'я події в `emit('save')`, `Actions` — як `provide('handlers', ...)` на
> потрібному рівні. Різниця в тому, що пошук `Action` іде від фокуса: той самий Ctrl+S робить
> різне в редакторі й у таблиці, бо в них різні найближчі `Actions`. Як DOM-подія, яку обробляє
> найближчий предок, а не глобальний слухач.

### Власний `Action`

`CallbackAction` зручний для простого випадку. Власний клас потрібен, коли команда буває
вимкнена або повідомляє про зміну доступності:

```dart
abstract interface class Document {
  bool get isDirty;
  void save();
}

class SaveAction extends Action<SaveIntent> {
  SaveAction(this.document);

  final Document document;

  @override
  bool isEnabled(SaveIntent intent) => document.isDirty;

  @override
  void invoke(SaveIntent intent) => document.save();
}
```

Кнопка дізнається про доступність через `Actions.maybeFind<SaveIntent>(context)?.isEnabled(...)`;
оновлювати її при змінах допомагає `ActionListener` або `notifyActionListeners()` з action.

### Активатори

- `SingleActivator(trigger, control:, shift:, alt:, meta:)` — одна клавіша плюс **рівно** ці
  модифікатори: Ctrl+Shift+S не спрацює на `SingleActivator(keyS, control: true)`.
  `includeRepeats: true` за замовчуванням: утримання повторює команду.
- `CharacterActivator('?')` — за введеним символом, а не за клавішею. Потрібен для `?`, `+`, які
  в різних розкладках на різних клавішах.
- `LogicalKeySet` — старий спосіб; модифікатори в ньому необов'язкові, тому він ловить зайве.
  Використовуй `SingleActivator`.

> ⚠️ **Нюанс.** `SingleActivator` порівнює **логічну** клавішу — те, що клавіша означає
> в поточній розкладці. Для літер це зазвичай те, що треба, а для знаків (`/`, `[`, `?`) логічна
> клавіша залежить від розкладки: в одній `?` — це Shift+7, в іншій — Shift+/. Такі шорткати
> надійніше описувати через `CharacterActivator` або порівнювати `physicalKey` у власному
> активаторі.

### Чому команди відокремлені від клавіш

Це той самий поділ, що й у будь-якому зрілому редакторі (VS Code: команда
`workbench.action.files.save` і `keybindings.json` окремо):

- **Одне джерело правди про команди.** Список команд — закрита множина, отже `enum`
  (урок 12). Те, що належить кожній команді (клавіші за замовчуванням, підпис), — поля enhanced
  enum, оголошені один раз разом зі значенням. Не `Map<String, ...>` в іншому файлі.
- **Перепризначення.** Користувацький keymap — `Map<Command, ShortcutActivator>`, яким
  перекривають значення за замовчуванням. Код команд про нього не знає.
- **Контекст.** Одна клавіша — різні команди в різних частинах UI: вирішують найближчі `Actions`.
- **Тестованість.** Команду можна викликати `Actions.invoke` без клавіатури, а клавішу перевірити
  окремо.

Це вправа 3.

## Текстові поля

### `TextEditingController` і його життєвий цикл

`TextField` зберігає текст і виділення в `TextEditingController` — `ValueNotifier<TextEditingValue>`.
Якщо контролер не передано, поле створює власний і володіє ним; читати текст тоді можна лише
через `onChanged`. Щойно треба читати, очищати чи підставляти текст ззовні, контролер заводять
самі — і тоді відповідають за його життя:

```dart
class SearchBox extends StatefulWidget {
  const SearchBox({super.key, required this.onSearch});

  final ValueChanged<String> onSearch;

  @override
  State<SearchBox> createState() => _SearchBoxState();
}

class _SearchBoxState extends State<SearchBox> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose(); // the controller holds listeners; free them with the state
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      onSubmitted: (text) {
        widget.onSearch(text);
        _controller.clear();
      },
    );
  }
}
```

Помилка, яку роблять усі, хто прийшов з Vue (де `v-model` на `ref('')` переживає
перемальовування):

```dart
// Wrong: a new, empty controller on every build.
@override
Widget build(BuildContext context) => TextField(controller: TextEditingController());
```

Перевірено: ввести `hello`, викликати `setState` у батька — поле порожнє. `build` викликається
часто і з причин, яких ти не контролюєш (урок 23), а все, що в ньому створено, живе рівно до
наступного виклику. Плюс кожен старий контролер витік без `dispose`.

> 🔁 **У Vue:** `TextEditingController` — це не `ref` з рядком, а радше екземпляр редактора
> (як `new Quill()` або `monaco.editor.create`): у ньому курсор, виділення, IME-композиція. Його
> створюють в `onMounted`, знищують в `onUnmounted`. Двостороннього зв'язування немає: значення
> тексту у твоєму стані (якщо треба) оновлюється з `onChanged`, а в полі — через
> `controller.text = ...`.

> ⚠️ **Нюанс.** Сетер `controller.text = 'x'` замінює текст і скидає виділення в
> `TextSelection.collapsed(offset: -1)`, тобто в «немає виділення»: де опиниться курсор, вирішує
> поле. Якщо курсор має стати в кінець, присвоюй значення цілком:
> `controller.value = TextEditingValue(text: t, selection: TextSelection.collapsed(offset:
> t.length))`.

### Початкове значення з віджета

Якщо поле отримує початковий текст через параметр віджета, заповнюй контролер в `initState`.
Якщо параметр змінюється і поле має це відобразити — у `didUpdateWidget`, і лише якщо значення
справді інше, інакше rebuild батька затре те, що користувач уже надрукував.

### Надсилання і фокус

`TextField(onSubmitted: ...)` викликається на Enter (точніше, на дію `textInputAction` — на
мобільних це кнопка клавіатури). За замовчуванням після `done` поле **знімає фокус** із себе.
Перевірено: після `receiveAction(TextInputAction.done)` у поля `hasFocus == false`. Для форми
«ввів тег — Enter — вводиш наступний» це неправильно. Поведінка за замовчуванням живе в
`onEditingComplete`: якщо його передати (хоч порожньою функцією), поле не знімає фокус само.

`FocusNode`, переданий у `TextField`, дає змогу керувати фокусом ззовні: `requestFocus()` після
кліку по кнопці, `unfocus()` перед закриттям форми.

## Як це влаштовано всередині

### Шлях вказівника

```
рушій: PointerDataPacket
  → GestureBinding.handlePointerEvent
     ├─ на down: hitTestInView(position) → HitTestResult (шлях від найглибшого до кореня)
     └─ dispatchEvent: кожному HitTestTarget на шляху — handleEvent(event)
          ├─ RenderPointerListener → onPointerDown/Move/Up (Listener)
          └─ GestureDetector'и додають розпізнавачі до GestureArena(pointer)
  → після розсилки down арена закривається (нові учасники не приймаються)
  → move/up: розпізнавачі accept/reject; на up — sweep: перемагає перший
```

Hit testing іде деревом `RenderObject`'ів, а не віджетів: тому важлива геометрія (`size`
з layout'у, урок 24) і те, хто малює. Віджети без `RenderObject` (`StatelessWidget`,
`GestureDetector` сам собою) у hit testing'у не беруть участі — беруть участь `RenderObject`'и,
які вони створили.

### Шлях клавіші

```
рушій: KeyData
  → HardwareKeyboard (стан натиснутих клавіш, KeyEvent)
  → KeyEventManager → FocusManager.handleKeyMessage
     → primaryFocus.onKeyEvent, потім батько, ... до кореня
         (Shortcuts — це Focus з onKeyEvent усередині)
     → якщо ніхто не відповів handled: подія йде в текстове введення / ОС
```

`FocusManager` — синглтон, `primaryFocus` — один на застосунок. `FocusNode` — `ChangeNotifier`;
зміна фокуса застосовується не одразу, а в microtask, тому відразу після `requestFocus()`
`hasFocus` ще `false`. Перевірено:

```dart
node.requestFocus();
print(node.hasFocus); // false
await Future<void>.value(); // let the microtask run
print(node.hasFocus); // true
```

У тестах після `requestFocus` пиши `await tester.pump()`: він і microtask'и прокрутить, і кадр
перемалює.

### Чому так

- **Арена замість stopPropagation.** На сенсорному екрані намір користувача з'ясовується з часом:
  у першу мить невідомо, це тап, довге натискання чи початок прокручування. Розпізнавачі
  конкурують, доки даних недостатньо, і рішення ухвалюється один раз. DOM розв'язує ту саму
  задачу через `touch-action` і таймери, і робить це гірше.
- **Дерево фокуса окремо від дерева віджетів.** Фокус має переживати перебудову віджетів, уміти
  жити в overlay і в діалозі, запам'ятовувати останнього в scope. Це стан, а стан у Flutter —
  у довгоживучих об'єктах, не у віджетах.
- **Шорткати текстових полів нагорі.** Платформи різняться (Ctrl на Linux, Cmd на macOS);
  `DefaultTextEditingShortcuts` у `WidgetsApp` один раз обирає набір під платформу, а поля
  лише реалізують `Action`'и. Ціна — те, що проміжні `Shortcuts` бачать клавіші раніше.

## Типові помилки

**1. Тап по порожній частині картки не працює.**

```dart
GestureDetector(
  onTap: open,
  child: Padding(padding: const EdgeInsets.all(16), child: Text(title)),
)
```

Спрацьовує лише по літерах. Виправлення: `behavior: HitTestBehavior.opaque`, або фон
(`ColoredBox`, `Material`), або `InkWell`.

**2. `onTap` «гальмує».** На детекторі є `onDoubleTap` — тап чекає 300 мс. Прибери подвійний тап
або обробляй `onTapDown`, розуміючи, що він теж чекає (перевірено вище).

**3. `FocusNode`/контролер у `build`.**

```dart
Widget build(BuildContext context) =>
    TextField(controller: TextEditingController(), focusNode: FocusNode());
```

Текст і фокус зникають на кожному rebuild, старі об'єкти витікають. Виправлення: поля `State`,
`dispose` у `dispose`.

**4. Обробник клавіш з'їдає все.**

```dart
Focus(
  onKeyEvent: (node, event) {
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) moveDown();
    return KeyEventResult.handled; // wrong: Tab, letters, Escape die here too
  },
  child: ...,
)
```

Tab перестає перемикати фокус, Escape не закриває діалог. Повертай `handled` лише для того, що
справді обробив, решту — `ignored`.

**5. `requestFocus` і одразу перевірка.** `node.requestFocus(); print(node.hasFocus);` друкує
`false`: зміна фокуса застосовується в microtask (урок 16). У тесті — `await tester.pump()` між
ними.

**6. Шорткат у рядку.** `Tooltip(message: 'Save (Ctrl+S)')` поруч із
`SingleActivator(keyS, control: true)` в іншому файлі. Після перепризначення клавіші підказка
бреше. Клавіші беруться з одного місця — keymap — і підказку будують з активатора.

**7. Чекати `SingleActivator(keyS, control: true)` на Ctrl+Shift+S.** Не спрацює: модифікатори
мають збігтися точно. Це не баг, а захист від того, щоб Ctrl+Shift+S («зберегти як»)
випадково не викликав «зберегти».

## Контрольні запитання

1. Чому тап у кут `GestureDetector(child: SizedBox(width: 100, height: 100, child:
   Center(child: Icon(...))))` не викликає `onTap`? Назви два способи це виправити.
2. Чим `HitTestBehavior.opaque` відрізняється від `translucent`? Наведи задачу, де потрібен саме
   `translucent`.
3. Зовнішній `GestureDetector(onTap: a)` і всередині нього `GestureDetector(onTap: b)`. Користувач
   тапнув по внутрішньому. Що викличеться і за яким правилом арени?
4. Чому в кнопки з `onTap` і `onDoubleTap` навіть `onTapDown` приходить із затримкою? Скільки
   вона триває?
5. Коли потрібен `Listener`, а не `GestureDetector`? Наведи два приклади.
6. Що виведе код, якщо фокус у `inner` і користувач натиснув Escape?

   ```dart
   Focus(
     onKeyEvent: (_, e) {
       if (e is KeyDownEvent) print('outer');
       return KeyEventResult.ignored;
     },
     child: Focus(
       onKeyEvent: (_, e) {
         if (e is KeyDownEvent) print('middle');
         return KeyEventResult.skipRemainingHandlers;
       },
       child: Focus(autofocus: true, onKeyEvent: (_, e) => KeyEventResult.ignored, child: x),
     ),
   )
   ```

7. Ти обгорнув `ListView` з `TextField` в елементах у `Focus(onKeyEvent: ...)`, який рухає
   виділення стрілками. Курсор у полях перестав ходити вліво-вправо. Чому, якщо поле у фокусі
   й має отримати клавішу першим?
8. У якому порядку Tab обходить поля за замовчуванням? Як задати власний порядок?
9. Навіщо потрібен `Intent`, якщо можна просто в `Shortcuts` вказати функцію? Назви три переваги.
10. Натиснуто Ctrl+S, `Shortcuts` знайшов `SaveIntent`, а `SaveAction.isEnabled` повернув `false`.
    Що станеться з подією клавіші?
11. Знайди помилку:

    ```dart
    class NameField extends StatelessWidget {
      const NameField({super.key, required this.initial});
      final String initial;

      @override
      Widget build(BuildContext context) =>
          TextField(controller: TextEditingController(text: initial));
    }
    ```

12. Чому після Enter у `TextField` фокус зникає, і як це вимкнути, не втрачаючи
    `onSubmitted`?
13. Чому перевірка `node.hasFocus` одразу після `node.requestFocus()` дає `false`?
14. Команди застосунку можна описати `Map<String, SingleActivator>` або enhanced enum з полем
    `defaultActivator`. Що обереш і чому?

## Вправи

Усі вправи перевіряються одним файлом тестів:

```bash
cd flutter_exercises
flutter test test/lesson_27_test.dart --name "exercise 1"
```

### 1. ★ Передбач: hit testing, арена і спливання

Файл: `lib/lesson_27/predictions.dart`. Чотири функції, кожна повертає твій прогноз для
описаної в doc-коментарі ситуації: чи спрацює `onTap` на тап у кут для кожного
`HitTestBehavior`; що запишуть два `GestureDetector` у `Stack`; що запишуть два `Listener` у
`Stack`; які обробники побачать натискання клавіші.

Тест будує кожну ситуацію по-справжньому і порівнює результат із твоєю відповіддю. Спершу
відповідай, потім запускай: тест покаже реальний результат у повідомленні про помилку, але сенс
— у прогнозі.

`--name "exercise 1"`. Підказки: таблиця `HitTestBehavior`, правила арени, таблиця
`KeyEventResult`.

### 2. ★★ Поле тегів

Файл: `lib/lesson_27/tag_input.dart`, віджет `TagInput`. Вимоги — у doc-коментарі: Enter
додає тег і лишає фокус у полі, Backspace у порожньому полі видаляє останній тег, тап по
тегу видаляє його.

`--name "exercise 2"`. Підказки:
- кому належать контролер і `FocusNode` і де їх звільнити — розділ «`TextEditingController`
  і його життєвий цикл»;
- чому фокус зникає після Enter — «Надсилання і фокус»;
- Backspace треба побачити *до* того, як його обробить поле, але лише коли поле порожнє:
  де в ланцюжку фокуса поставити свій обробник і що він повертає в інших випадках?

### 3. ★★ Спроєктуй: команди і keymap

Файл: `lib/lesson_27/editor_commands.dart`. Спроєктуй `EditorCommand` як enhanced enum, де
кожна команда сама знає свої клавіші за замовчуванням, і віджет `CommandScope`, який:
застосовує користувацький keymap поверх значень за замовчуванням; викликає `onCommand`; лишає
клавішу вимкненої команди тим, хто вище; дає змогу викликати команду з коду через
`Actions.invoke`.

`--name "exercise 3"`. Підказки: розділ «Команди: Shortcuts → Intent → Actions»; мапа
шорткатів будується з `EditorCommand.values`; який метод `Action` вирішує, чи поглинати клавішу?
Подумай, чому `CommandIntent` несе команду, а не окремий клас інтенту на кожну команду.

### 4. ★★★ Список, яким керують з клавіатури

Файл: `lib/lesson_27/choice_list.dart`, віджет `ChoiceList`. Стрілки, Home/End, Enter,
утримання клавіші, тап мишею; усе інше — батькам, Tab, як і раніше, переводить фокус.

`--name "exercise 4"`. Підказки:
- одна зупинка в обході за Tab — один `Focus` на весь список;
- `KeyRepeatEvent` vs `KeyDownEvent` — розділ «Події клавіш»;
- тап по тексту рядка і тап по порожньому місцю рядка мають поводитися однаково — який
  `HitTestBehavior`?
- `switch` за `event.logicalKey` з `default: return KeyEventResult.ignored` читається краще за
  ланцюжок `if`.

## Далі

- [Understanding gestures](https://docs.flutter.dev/ui/interactivity/gestures) — арена і
  розпізнавачі.
- [Understanding Flutter's keyboard focus system](https://docs.flutter.dev/ui/interactivity/focus).
- [Using Actions and Shortcuts](https://docs.flutter.dev/ui/interactivity/actions-and-shortcuts).
- [TextEditingController](https://api.flutter.dev/flutter/widgets/TextEditingController-class.html).

Перед наступним уроком переконайся, що:

- [ ] можеш пояснити, чому віджет не отримав тап, через `hitTestSelf` і `HitTestBehavior`;
- [ ] знаєш три правила арени й умієш передбачити переможця для вкладених детекторів;
- [ ] розумієш, що клавіші спливають деревом фокуса, і знаєш, що означає кожен
      `KeyEventResult`;
- [ ] можеш розвести команду (`Intent`), клавішу (`Shortcuts`) і реалізацію (`Actions`);
- [ ] створюєш контролери й `FocusNode` у `State` і звільняєш їх у `dispose`.
