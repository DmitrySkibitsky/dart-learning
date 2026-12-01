# 28. Навігація, overlays і тема

> **Після уроку ти зможеш:**
> - відкривати екрани через `Navigator` і отримувати з них результат як `Future`;
> - показувати діалоги й правильно обробляти «закрили повз кнопки» та `context` після `await`;
> - малювати спливні елементи поверх сторінки через `Overlay` і `OverlayPortal`, прив'язуючи їх
>   до віджета так, що вони не з'їжджають під час масштабування;
> - будувати тему з `ColorScheme`, читати її через `Theme.of` і додавати власні токени через
>   `ThemeExtension`;
> - підтримувати темну тему й розуміти, навіщо темі `lerp`.
>
> **Треба знати:** урок 17 (`Future`), урок 23 (життєвий цикл `State`, `mounted`), урок 24
> (`Stack`, `Positioned`), урок 25 (`InheritedWidget`, чому `Theme.of(context)` залежить від
> того, *який* це `context`), урок 27 (фокус і `FocusScope`).

## Навіщо це

У Vue за навігацію відповідає Vue Router: URL — джерело істини, `<router-view>` показує
компонент маршруту, перехід на інший маршрут **демонтує** старий компонент (якщо немає
`<keep-alive>`). Модалка — компонент із `v-if` і `Teleport` у `body`, результат повертається
подією `emit('confirm')`. Тема — CSS-змінні на `:root` і клас `.dark`.

У Flutter усі три — віджети й об'єкти на Dart:

- **Навігація** — стек маршрутів (`Route`) у `Navigator`. Новий екран кладеться згори, старий
  лишається змонтованим під ним. Відкриття екрана повертає `Future`, який завершиться
  результатом, коли екран закриють. Це ближче до `window.showModal()` у десктопних фреймворках,
  ніж до роутера.
- **Спливне** — `Overlay`: особливий `Stack`, у який можна вставити віджет поверх усього, але
  водночас залишити його логічно «всередині» того, хто його відкрив. Це `Teleport`, але з чесною
  прив'язкою до геометрії.
- **Тема** — незмінний об'єкт `ThemeData`, який роздається вниз через `InheritedWidget`
  (урок 25). Жодного каскаду: віджет сам бере з теми те, що йому потрібно.

## Navigator: стек екранів

### push і pop

```dart
class ListPage extends StatelessWidget {
  const ListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notes')),
      body: Center(
        child: FilledButton(
          onPressed: () async {
            final title = await Navigator.push<String>(
              context,
              MaterialPageRoute(builder: (context) => const EditPage()),
            );
            print('edited: $title'); // null when the user went back
          },
          child: const Text('New note'),
        ),
      ),
    );
  }
}

class EditPage extends StatelessWidget {
  const EditPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit')), // adds a back button by itself
      body: Center(
        child: FilledButton(
          onPressed: () => Navigator.pop(context, 'Shopping list'),
          child: const Text('Save'),
        ),
      ),
    );
  }
}
```

- `Navigator.push<T>(context, route)` кладе маршрут на вершину стека й повертає
  `Future<T?>`. Він завершиться, коли цей маршрут знімуть зі стека.
- `Navigator.pop(context, result)` знімає верхній маршрут; `result` стане значенням того
  `Future`.
- Кнопка «назад» в `AppBar`, системний жест назад на Android, Escape на десктопі — усі роблять
  `pop` **без результату**. Тому тип завжди `T?`: «користувач пішов, нічого не вибравши» —
  нормальний результат, і компілятор змушує його обробити.

> 🔁 **У Vue:** `router.push('/edit')` не повертає нічого корисного: щоб отримати дані
> назад, їх кладуть у store або передають query-параметром. У Flutter екран — це виклик функції,
> яка повертає значення. Найближчий аналог — `await dialog.showModal()` з `returnValue`.

`Navigator.of(context)` шукає найближчий `NavigatorState` угору від `context` (урок 25). Статичні
`Navigator.push(context, ...)` — скорочення для `Navigator.of(context).push(...)`. Інші
операції стека: `pushReplacement` (замінити поточний екран: екран логіну → головна), `popUntil`
(повернутися до виконання умови), `maybePop` (pop, якщо є куди і якщо екран не заборонив),
`canPop`.

### Стара сторінка не демонтується

Перевірено тестом (перша вправа): `State` сторінки, з якої зробили `push`, — той самий
об'єкт і після повернення. Поки згори лежить інший маршрут, нижній лишається в дереві: його
поля, контролери, позиція прокручування живі. Він не малюється (непрозорий маршрут згори
закриває його, і `Overlay` навігатора не витрачає на нього малювання), але `build` у нього може
викликатися — наприклад, під час зміни теми.

> ⚠️ **Нюанс.** Звідси й наслідки: таймери та підписки нижньої сторінки працюють далі, а
> `initState` під час повернення **не** викликається. «Оновити список, коли повернулися з екрана
> редагування» робиться не через життєвий цикл, а через результат `push` або через спільний
> стан (Riverpod, урок 26).

### Маршрут — це записи в Overlay

`Navigator` усередині — це `Overlay`. Кожен `Route` вставляє в нього свої `OverlayEntry`:
`ModalRoute` — бар'єр (затемнення) і сам екран. Перехід — анімація, яку маршрут програє
над своїми записами. Тому діалог — теж маршрут: `showDialog` робить `push` маршруту
`DialogRoute`, у якого напівпрозорий бар'єр і непрозорий лише сам діалог. І тому
системне «назад» закриває діалог: це просто `pop`.

Ще один наслідок: кожен маршрут — окремий `FocusScope` (урок 27). Під час `push` фокус переходить у
новий екран, під час `pop` повертається туди, де був.

### Navigator 2.0 і `go_router`

`Navigator` із `push`/`pop` називають Navigator 1.0: імперативний стек. Для вебу (URL в адресному
рядку, кнопка «назад» браузера, deep links) є декларативний `Router` API (Navigator 2.0),
де стек — функція від стану, як маршрути у Vue Router. Ним рідко користуються напряму: його
обгортає пакет `go_router`. Для десктопного чи мобільного застосунку без URL імперативний
стек простіший і чесніший; у цьому курсі — саме він.

### Заборонити вихід: `PopScope`

```dart
PopScope<Object?>(
  canPop: !hasUnsavedChanges,
  onPopInvokedWithResult: (didPop, result) async {
    if (didPop) return; // the route is already gone
    final leave = await confirmLeave(context);
    if (leave && context.mounted) Navigator.pop(context);
  },
  child: editor,
)
```

`canPop: false` блокує системне «назад» і `maybePop`; колбек отримує `didPop == false`, і
тут можна запитати користувача. Старий `WillPopScope` і колбек `onPopInvoked` застарілі — у
старих статтях ти їх зустрінеш.

## Діалоги

### `showDialog` повертає `Future`

```dart
Future<bool> confirmDiscard(BuildContext context) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Discard changes?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Keep editing'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Discard'),
        ),
      ],
    ),
  );
  return result ?? false;
}
```

Три способи закрити діалог: кнопка (з результатом), тап по бар'єру та Escape (обидва **без**
результату, `null`). `?? false` перетворює «закрили повз кнопки» на «ні» — це рішення про
безпечне значення за замовчуванням, і воно має бути явним. `barrierDismissible: false` прибирає
закриття тапом по бар'єру і, як показує тест, через Escape теж: діалог закриється лише
кнопкою. Якщо діалог мусить дочекатися відповіді й на мобільних, де є системне «назад»,
обгорни його вміст у `PopScope(canPop: false)`.

> ⚠️ **Нюанс.** У `builder` приходить **власний** `context` — контекст усередині маршруту діалогу.
> `Navigator.pop(dialogContext)` знімає діалог. Якщо помилково взяти `context` сторінки,
> зазвичай теж спрацює (навігатор той самий, зніметься верхній маршрут — діалог), але
> `Theme.of`, `MediaQuery.of` і провайдери, які є лише всередині діалогу, будуть чужими.
> Називай параметр `dialogContext`, щоб не переплутати.

### `context` після `await`

Поки діалог відкритий, сторінка могла зникнути: користувач закрив вкладку, спрацював таймер,
прийшов push. Після `await` її `context` може належати вже демонтованому елементу:

```dart
onPressed: () async {
  if (!await confirmDiscard(context)) return;
  if (!context.mounted) return; // the page could be gone by now
  Navigator.pop(context);
},
```

`context.mounted` (з'явився у Flutter 3.7) — той самий прапорець, що й `State.mounted`, але
доступний з будь-якого `BuildContext`. Аналізатор із `flutter_lints` перевіряє це правилом
`use_build_context_synchronously`: використання `context` після `await` без перевірки — info,
а `flutter analyze` у цьому курсі не має видавати нічого.

> 🔁 **У Vue:** аналогічна помилка — `await api.save(); this.$router.push(...)` у компоненті,
> який уже демонтовано. Vue промовчить, Flutter у debug-режимі кине виняток
> «Looking up a deactivated widget's ancestor is unsafe».

### Інші модальні вікна

`showModalBottomSheet`, `showDatePicker`, `showMenu` — влаштовані так само: `push` маршруту,
`Future` з результатом. Власний діалог — будь-який віджет у `builder`, зазвичай `Dialog` із
вмістом.

## Overlay: поверх усього

### `OverlayEntry` вручну

`Overlay` — `Stack`, який тримає записи (`OverlayEntry`) і малює їх по черзі. Найближчий
знаходять через `Overlay.of(context)` — зазвичай це overlay навігатора. Вставити запис можна в будь-який
момент:

```dart
final entry = OverlayEntry(
  builder: (context) => const Positioned(
    right: 16,
    bottom: 16,
    child: Material(elevation: 4, child: Padding(padding: EdgeInsets.all(8), child: Text('Saved'))),
  ),
);
Overlay.of(context).insert(entry);
// later:
entry.remove();
entry.dispose();
```

Це низькорівневий API, і в нього неприємні властивості: запис живе сам по собі, і ти відповідаєш
за його видалення (віджет, який його вставив, може зникнути раніше); `builder` запису будується
в контексті overlay, а не того, хто його вставив, — `Theme.of` і провайдери беруться звідти;
позицію треба рахувати самому.

### Позиція: не екранними координатами

Найпоширеніший спосіб «прив'язати» спливне до кнопки — взяти її позицію на екрані:

```dart
final box = context.findRenderObject()! as RenderBox;
final position = box.localToGlobal(box.size.bottomLeft(Offset.zero)); // screen coordinates
```

і поставити запис у `Positioned(left: position.dx, top: position.dy)`. Це працює, поки між
екраном і overlay немає перетворень. Перевірено: застосунок під `Transform.scale(scale: 2)`
(так роблять масштаб інтерфейсу), кнопка внизу на 292, а спливне — на 584. `localToGlobal`
повернув координати *екрана*, а `Positioned` чекає координат *overlay*, який сам масштабований.

Правильно — переводити в систему координат overlay
(`box.localToGlobal(offset, ancestor: overlayBox)`) або взагалі не рахувати вручну, а довірити це
фреймворку: `OverlayPortal`.

### `OverlayPortal`

`OverlayPortal` (з Flutter 3.10) малює свій `overlayChildBuilder` у найближчому `Overlay`, але
**в дереві віджетів** залишає його своєю дитиною. Звідси головне:

- спливне успадковує все від місця, де оголошене: `Theme`, `Localizations`, провайдери
  Riverpod, `Directionality`;
- його життя прив'язане до віджета: зник `OverlayPortal` — зникло й спливне, витоків немає;
- показ і приховування — через `OverlayPortalController` (`show`, `hide`, `toggle`, `isShowing`),
  без перебудови батька.

Позицію дає варіант `OverlayPortal.overlayChildLayoutBuilder`: він викликає builder під час
layout'у з `OverlayChildLayoutInfo` — розмір дитини, її матриця перетворення в координати
overlay і розмір overlay.

```dart
class HelpButton extends StatefulWidget {
  const HelpButton({super.key});

  @override
  State<HelpButton> createState() => _HelpButtonState();
}

class _HelpButtonState extends State<HelpButton> {
  final _portal = OverlayPortalController();

  @override
  Widget build(BuildContext context) {
    return OverlayPortal.overlayChildLayoutBuilder(
      controller: _portal,
      overlayChildBuilder: (context, info) {
        // The button's rectangle in the overlay's coordinates, transforms included.
        final anchor = MatrixUtils.transformRect(
          info.childPaintTransform,
          Offset.zero & info.childSize,
        );
        return Positioned(
          left: anchor.left,
          top: anchor.bottom,
          child: const Card(child: Padding(padding: EdgeInsets.all(8), child: Text('Help'))),
        );
      },
      child: IconButton(onPressed: _portal.toggle, icon: const Icon(Icons.help_outline)),
    );
  }
}
```

З тим самим `Transform.scale(scale: 2)` спливне `OverlayPortal` стає рівно під кнопкою
(перевірено: кнопка закінчується на 196, спливне починається на 196).

> ⚠️ **Нюанс.** Дерево елементів і дерево `RenderObject`'ів тут розходяться. Елемент
> спливного — дитина `OverlayPortal` (тому працюють `Theme.of` і провайдери), а його
> `RenderObject` — дитина overlay (тому воно малюється поверх і не обрізається батьком). Це
> видно в тесті вправи 5: `find.descendant` знаходить спливне під `Column`, а ланцюжок
> `renderObject.parent` до `Column` не доходить.

### Закрити кліком повз: `TapRegion`

`TapRegion(onTapOutside: ...)` повідомляє про дотики поза своєю областю. Кнопка і спливне —
два різні місця в дереві `RenderObject`'ів, тому їх об'єднують спільним `groupId`: дотик
у будь-якому з них — «всередині». Так влаштовані випадні меню і `TextField` (він знімає фокус за
`onTapOutside`).

> 🔁 **У Vue:** `Teleport to="body"` переносить DOM-вузли, залишаючи компонент у дереві Vue (provide
> і події працюють) — та сама ідея, що й в `OverlayPortal`. Позиціонування у Vue роблять
> бібліотекою (Floating UI) через `getBoundingClientRect`; у Flutter аналог —
> `childPaintTransform`, і він сам враховує трансформації. «Клік ззовні» у Vue —
> директива `v-click-outside`, у Flutter — `TapRegion`.

## Тема

### `ThemeData` і `ColorScheme`

`ThemeData` — незмінний об'єкт з усім, що Material-віджети беруть за замовчуванням: кольори,
типографіка, форми, щільність, теми окремих компонентів. Його кладуть у `MaterialApp(theme:)`,
і `MaterialApp` роздає його вниз через віджет `Theme` (а той — через `InheritedWidget`).

З Material 3 (за замовчуванням із Flutter 3.16) основа теми — `ColorScheme`: набір **ролей** кольору,
а не палітра. `primary` і `onPrimary` (текст поверх `primary`), `surface` і `onSurface`,
`error` і `onError`, `outline`, `surfaceContainer...` і так далі. Компоненти беруть не «синій»,
а «роль»: `FilledButton` — `primary`/`onPrimary`, картка — `surfaceContainerLow`. Тому
змінити вигляд усього застосунку — означає змінити схему.

```dart
final light = ThemeData(
  colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3F51B5)),
);
final dark = ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF3F51B5),
    brightness: Brightness.dark,
  ),
);
```

`ColorScheme.fromSeed` будує всю схему з одного кольору за алгоритмом Material (тональні
палітри), з контрастними парами `x`/`onX` для світлої та темної яскравості.

> 🔁 **У CSS:** ролі `ColorScheme` — це CSS-змінні дизайн-системи (`--color-primary`,
> `--color-on-primary`). Відмінність у тому, що каскаду немає: тема не застосовується до «нащадків загалом»,
> кожен віджет сам читає потрібне поле. Віджет, який не питає тему (`Container(color:
> Colors.blue)`), у темній темі залишиться синім.

### Читання теми: `Theme.of(context)`

```dart
@override
Widget build(BuildContext context) {
  final theme = Theme.of(context);
  return Container(
    color: theme.colorScheme.primaryContainer,
    padding: const EdgeInsets.all(12),
    child: Text(
      'Draft',
      style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onPrimaryContainer),
    ),
  );
}
```

`Theme.of` — це `dependOnInheritedWidgetOfExactType` (урок 25): віджет підписаний на тему й
перебудується, коли вона зміниться. Звідси правило: читай тему в `build`, а не в `initState`, і
не кешуй її в полі `State`.

Перевизначити тему для частини екрана — обгорнути її в `Theme(data: ..., child: ...)`. Зазвичай
беруть поточну й змінюють шматок: `Theme.of(context).copyWith(...)`.

> ⚠️ **Нюанс.** `Theme.of(context)` шукає тему **вище** за `context`. Якщо в тому самому `build` повернути
> `Theme(data: purple, child: Text(..., style: TextStyle(color:
> Theme.of(context).colorScheme.primary)))`, текст отримає колір *зовнішньої* теми: `context` —
> це елемент віджета, який будує `Theme`, а не його нащадок. Потрібен `Builder` під `Theme`
> (урок 25). Це одне з передбачень вправи 1.

### Теми компонентів

Вигляд окремих компонентів змінюють не обгортками, а полями теми: `filledButtonTheme`,
`inputDecorationTheme`, `cardTheme`, `appBarTheme`...

```dart
ThemeData(
  colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3F51B5)),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),
  ),
)
```

Віджет бере значення ланцюжком: параметр віджета → тема компонента → значення за замовчуванням
Material, обчислені з `ColorScheme` і `TextTheme`.

### `ThemeExtension`: власні токени

У `ColorScheme` немає «успіху», «попередження», кольору диффу, відступу між блоками. Зберігати їх
у константах — означає втратити темну тему й анімацію зміни. Для цього є `ThemeExtension<T>`:
власний клас, який живе всередині `ThemeData` і підкоряється тим самим правилам.

```dart
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({required this.success, required this.warning});

  final Color success;
  final Color warning;

  @override
  StatusColors copyWith({Color? success, Color? warning}) =>
      StatusColors(success: success ?? this.success, warning: warning ?? this.warning);

  @override
  StatusColors lerp(covariant ThemeExtension<StatusColors>? other, double t) {
    if (other is! StatusColors) return this;
    return StatusColors(
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
    );
  }
}

final theme = ThemeData(
  extensions: const [StatusColors(success: Color(0xFF2E7D32), warning: Color(0xFFEF6C00))],
);

// In a build method:
final status = Theme.of(context).extension<StatusColors>()!;
```

Навіщо два обов'язкові методи:

- `copyWith` — щоб `ThemeData.copyWith` і локальні перевизначення працювали з розширенням;
- `lerp` — бо `MaterialApp` **анімує** зміну теми. Перевірено: одразу після перемикання
  на темну тему `Theme.of` ще віддає світлу, через 100 мс — проміжний колір поверхні
  (сірий між білим і майже чорним), до кінця 200 мс (`kThemeAnimationDuration`) — темну.
  `AnimatedTheme` на кожному кадрі викликає `ThemeData.lerp`, а той — `lerp` кожного розширення.
  Розширення, яке в `lerp` повертає `this`, перемкнеться стрибком наприкінці анімації.

`extensions` — список, а шукаються розширення за типом (`extension<T>()`): усередині це
`Map<Object, ThemeExtension>` із ключем `T`. Зручно дати класу `static of(context)`, щоб
виклик у віджетах був коротким. Це вправа 4.

### Темна тема

```dart
MaterialApp(
  theme: light,
  darkTheme: dark,
  themeMode: ThemeMode.system, // or .light / .dark from the user's settings
  home: const ListPage(),
)
```

`ThemeMode.system` вибирає за `MediaQuery.platformBrightnessOf(context)` — що повідомила ОС. Якщо
в застосунку є перемикач для користувача, `themeMode` тримають у стані (провайдер,
урок 26) і зберігають між запусками.

Уся робота темної теми тримається на тому, що віджети беруть кольори з теми. Типові причини
«у темній темі не видно тексту»: `Colors.black` у коді замість `colorScheme.onSurface`;
власний колір фону без парного кольору тексту; іконки в PNG.

> ⚠️ **Нюанс.** `Colors.grey.withOpacity(0.5)` застарів: кольори у Flutter тепер зберігають
> компоненти як `double` і знають свій колірний простір, і аналізатор каже «'withOpacity'
> is deprecated and shouldn't be used. Use .withValues() to avoid precision loss». Пиши
> `Colors.grey.withValues(alpha: 0.5)`. У старому коді й статтях `withOpacity` трапляється
> всюди.

## Як це влаштовано всередині

### Navigator, Overlay, Route

```
MaterialApp
 └─ Navigator (StatefulWidget, NavigatorState тримає List<Route>)
     └─ Overlay (Stack з OverlayEntry)
         ├─ entries маршруту 1: [екран]
         ├─ entries маршруту 2 (діалог): [бар'єр, діалог]
         └─ entries OverlayPortal'ів і твоїх OverlayEntry — між/над ними
```

`push` створює записи маршруту, вставляє їх в `Overlay` і запускає анімацію переходу;
`Future` з `push` — це `route.popped`, який `Route` завершує в `didPop(result)`. Бар'єр —
окремий запис, який ловить дотики (`ModalBarrier`) і робить `maybePop`. Записи нижче
непрозорого екрана (`opaque: true` після завершення переходу) `Overlay` залишає в дереві
(`maintainState`), але не малює і не перевіряє в hit testing'у.

`OverlayPortal` — не запис, а «причіп»: його дитина вставляється в `Overlay` одразу над записом
маршруту, у якому оголошено `OverlayPortal`. Тому спливне зі сторінки опиниться під
відкритим поверх неї діалогом — як і має бути.

### Тема

`MaterialApp` → `AnimatedTheme` → `Theme` → `_InheritedTheme` (`InheritedTheme`). Під час зміни
`theme`/`darkTheme`/`themeMode` `AnimatedTheme` 200 мс викликає `ThemeData.lerp(old, new, t)` і
кладе результат у `Theme`; усі, хто викликав `Theme.of`, перебудовуються кожен кадр. Тому тема
незмінна й інтерпольовна: кожне проміжне значення — новий об'єкт.

`InheritedTheme` уміє `capture`: віджети, які будують вміст в іншому місці дерева
(діалоги, меню), переносять туди теми з того місця, звідки їх відкрили. `showDialog` робить це сам.

## Типові помилки

**1. Результат `push` без урахування `null`.**

```dart
final title = await Navigator.push<String>(context, route);
setState(() => _titles.add(title!)); // crashes when the user pressed back
```

Виправлення: `if (title == null) return;`.

**2. `context` після `await`.** `Navigator.pop(context)` після `await showDialog(...)` без
`if (!context.mounted) return;`. Аналізатор: `Don't use 'BuildContext's across async gaps`
(`use_build_context_synchronously`).

**3. Оновлення списку в `initState` під час повернення.** «Повернувся з екрана редагування — список
старий». `initState` нижньої сторінки не викликається знову: вона не демонтувалася. Рішення —
результат `push` або спільний стан.

**4. Спливне за екранними координатами.** `localToGlobal` без `ancestor` у `Positioned` усередині
overlay з'їжджає за будь-якого `Transform` над overlay (масштаб інтерфейсу, анімація). Використовуй
`OverlayPortal.overlayChildLayoutBuilder` або переводь координати в систему overlay.

**5. Забутий `OverlayEntry`.** Запис вставили в `initState` або за натисканням і не видалили в
`dispose`: віджета вже немає, а спливне висить на екрані. `OverlayPortal` такого не допускає.

**6. Кольори константами.**

```dart
Text('Saved', style: TextStyle(color: Colors.black87)) // invisible on a dark surface
```

Виправлення: `Theme.of(context).colorScheme.onSurface`, а для власних ролей — `ThemeExtension`.

**7. `Theme.of` поруч із власним `Theme`.** Див. нюанс вище: потрібен `Builder` або окремий віджет.

## Контрольні запитання

1. Чому `Navigator.push<String>` повертає `Future<String?>`, а не `Future<String>`?
2. Сторінка A відкрила сторінку B через `push`. Чи викличуться `dispose` та `initState` у `State`
   сторінки A? Що з цього випливає для оновлення даних під час повернення?
3. Чим діалог, відкритий `showDialog`, відрізняється від екрана, відкритого `push`, з погляду
   `Navigator`? Чому системне «назад» закриває діалог?
4. Що поверне `showDialog<bool>`, якщо користувач натиснув Escape? Як зробити, щоб функція
   підтвердження повертала `Future<bool>`?
5. Знайди помилку:

   ```dart
   onPressed: () async {
     final ok = await confirmDelete(context, item.name);
     if (ok) {
       ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Deleted')));
     }
   },
   ```

6. Навіщо `builder` у `showDialog` отримує власний `context`? Що піде не так, якщо в діалозі,
   відкритому з-під `Theme(data: special)`, використати `context` рівня застосунку?
7. Чим `OverlayPortal` кращий за ручний `OverlayEntry`? Назви три властивості.
8. Спливне позиціонується так: `Positioned(top: box.localToGlobal(Offset.zero).dy +
   box.size.height)`. Коли це зламається і чому?
9. Чому `find.descendant(of: find.byType(Column), matching: popup)` знаходить спливне
   `OverlayPortal`, хоча на екрані воно намальоване не в `Column`?
10. Що виведе `Text` у коді нижче, якщо тема застосунку зелена?

    ```dart
    @override
    Widget build(BuildContext context) => Theme(
      data: ThemeData(colorScheme: const ColorScheme.light(primary: Colors.purple)),
      child: Text('x', style: TextStyle(color: Theme.of(context).colorScheme.primary)),
    );
    ```

11. Чим роль `onPrimary` відрізняється від просто «білого»? Чому Material 3 описує кольори
    ролями?
12. Навіщо `ThemeExtension` метод `lerp`? Що буде, якщо він завжди повертає `this`?
13. Де зберігати колір «успішно збережено», якщо він потрібен у світлій і темній темі, — у константі,
    у `ColorScheme` чи в `ThemeExtension`? Чому?
14. Користувач вибрав у налаштуваннях «темна тема». Як влаштувати це в `MaterialApp` і де
    зберігати вибір?

## Вправи

```bash
cd flutter_exercises
flutter test test/lesson_28_test.dart --name "exercise 1"
```

### 1. ★ Передбач: результати, життя сторінок, тема

Файл: `lib/lesson_28/predictions.dart`. Чотири прогнози: що поверне `showDialog` після тапу по
бар'єру; чи переживає `State` сторінки `push` і `pop`; яку тему побачить `Theme.of(context)`
поруч із власним `Theme`; що вибере `ThemeMode.system` за темної системної теми.

`--name "exercise 1"`. Спершу дай відповідь, потім запусти.

### 2. ★★ Підтвердження видалення

Файл: `lib/lesson_28/confirm_delete.dart`, функція `confirmDelete`. Повертає `Future<bool>`,
де всі способи закрити діалог, окрім кнопки «Delete», дають `false`.

`--name "exercise 2"`. Підказки: який контекст передати в `Navigator.pop` усередині діалогу;
що приходить із `showDialog` під час тапу по бар'єру та Escape.

### 3. ★★ Вибір зі списку на окремому екрані

Файл: `lib/lesson_28/pick_from_list.dart`. Узагальнена функція `pickFromList<T>` (урок 13:
дженерики) відкриває екран зі списком і повертає вибраний елемент; віджет `CityField`
використовує її та показує вибір.

`--name "exercise 3"`. Підказки: тип результату `push` і що означає `null`; що перевірити
після `await`, перш ніж викликати `setState`; чому `CityField` — `StatefulWidget`.

### 4. ★★ Спроєктуй: токени дизайну

Файл: `lib/lesson_28/app_tokens.dart`. Спроєктуй `AppTokens` — `ThemeExtension` з кольорами
`success`, `danger` і відступом `gap`, значеннями для світлої та темної теми, `copyWith`, `lerp`,
`of(context)`; і функцію `appTheme(brightness)`.

`--name "exercise 4"`. Підказки: розділ «`ThemeExtension`: власні токени»; `lerpDouble` з
`dart:ui` для чисел; чому `light` і `dark` зручно зробити `static const`; що має
повернути `lerp`, якщо `other` — не `AppTokens`.

### 5. ★★★ Спливна підказка

Файл: `lib/lesson_28/info_popup.dart`, віджет `InfoPopup`. Кнопка відкриває й закриває
підказку, яка малюється в `Overlay` рівно під кнопкою, перекриває те, що під нею, і
закривається тапом ззовні.

`--name "exercise 5"`. Підказки: розділ «`OverlayPortal`»; як перевести прямокутник дитини
в координати overlay; чому кнопці й підказці потрібен спільний `groupId` у `TapRegion`; хто володіє
`OverlayPortalController` і чи треба його звільняти (подивися, чи є в нього `dispose`).

## Далі

- [Navigation and routing](https://docs.flutter.dev/ui/navigation).
- [OverlayPortal](https://api.flutter.dev/flutter/widgets/OverlayPortal-class.html).
- [Use themes to share colors and font styles](https://docs.flutter.dev/cookbook/design/themes).
- [ThemeExtension](https://api.flutter.dev/flutter/material/ThemeExtension-class.html).

Перед наступним уроком переконайся, що:

- [ ] отримуєш результат екрана й діалогу через `await` і обробляєш `null`;
- [ ] перевіряєш `context.mounted` після кожного `await` перед використанням `context`;
- [ ] знаєш, що нижня сторінка не демонтується, і не чекаєш від неї `initState`;
- [ ] прив'язуєш спливне до віджета через `OverlayPortal`, а не екранними координатами;
- [ ] береш кольори з `ColorScheme` і власних `ThemeExtension`, а не з констант.
