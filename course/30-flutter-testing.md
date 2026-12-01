# 30. Тестування у Flutter

> **Після уроку ти зможеш:**
> - обрати між unit-, widget- та integration-тестом для конкретної перевірки;
> - керувати кадрами й часом у widget-тесті: `pump`, `pump(duration)`, `pumpAndSettle`;
> - знаходити віджети finder'ами та імітувати тапи, введення тексту й клавіші;
> - підміняти залежності через `ProviderScope(overrides: ...)` і писати фейки;
> - зважити golden-тести та знайти причину нестабільного (flaky) тесту.
>
> **Треба знати:** урок 20 (`package:test`: `test`, `group`, `expect`, матчери), урок 16
> (event loop), урок 26 (провайдери), урок 29 (фейковий час, повтори в Riverpod).

## Навіщо це

У Vue ти, найімовірніше, тестуєш компоненти через Vitest + Vue Test Utils (`mount`,
`wrapper.find`, `trigger('click')`, `await nextTick()`), а наскрізні сценарії — Playwright або
Cypress у справжньому браузері. У Flutter та сама піраміда, але з важливою різницею посередині:
widget-тест — це не jsdom, який «приблизно схожий» на браузер. Це **справжній фреймворк**
(ті самі `Element`'и, layout, hit testing, фокус), запущений без екрана й без справжнього часу.
Кадри настають, лише коли тест їх просить, а годинник рухається, лише коли тест його рухає.

Звідси сила (тести швидкі й детерміновані, анімацію на 300 мс можна перевірити покадрово) і
головне джерело нерозуміння («чому текст не з'явився?» — бо ти не попросив кадр).

## Три види тестів

| | Unit | Widget | Integration |
|---|---|---|---|
| Що | функція, клас, провайдер | віджет або екран | застосунок цілком |
| Де | Dart VM | Dart VM + фреймворк без екрана | пристрій, емулятор, десктоп |
| Швидкість | мілісекунди | десятки мілісекунд | секунди й хвилини |
| API | `test()` з `flutter_test` | `testWidgets()` і `WidgetTester` | `integration_test` + той самий `WidgetTester` |
| Час | справжній | фейковий | справжній |
| Шрифти, GPU | — | тестовий шрифт, без GPU | справжні |

- **Unit** — форматування, парсинг, логіка стану. `Notifier` без UI перевіряють через
  `ProviderContainer.test()`.
- **Widget** — що показано, що відбувається під час введення, як віджет реагує на стан. Основна
  маса тестів UI.
- **Integration** — наскрізний сценарій зі справжніми плагінами (файли, база, вікна): пакет
  `integration_test` із SDK, тести в теці `integration_test/`, запуск
  `flutter test integration_test/app_test.dart -d linux`. Повільні й потребують пристрою — тож
  їх небагато.

> 🔁 **У Vue:** unit — Vitest, widget — Vue Test Utils (але зі справжнім layout'ом, а не jsdom),
> integration — Playwright. Відмінність: Flutter-застосунок і його integration-тест працюють в
> одному процесі, тест викликає той самий `WidgetTester` (`tester.tap`), а не керує браузером ззовні.

## Як влаштований widget-тест

```dart
testWidgets('the counter increments', (tester) async {
  await tester.pumpWidget(const MaterialApp(home: CounterPage()));

  expect(find.text('0'), findsOneWidget);
  await tester.tap(find.byIcon(Icons.add));
  await tester.pump();
  expect(find.text('1'), findsOneWidget);
});
```

`testWidgets` піднімає `TestWidgetsFlutterBinding` — тестову версію зв'язки фреймворку з
рушієм — і виконує тіло в зоні `FakeAsync`. Що це означає на практиці:

- **Вікно 800×600 логічних пікселів** (фізично 2400×1800 при `devicePixelRatio` 3.0 —
  перевірено). Змінити: `tester.view.physicalSize = const Size(1600, 1200);` і
  `addTearDown(tester.view.reset);`.
- **Платформа — Android** (`defaultTargetPlatform == TargetPlatform.android` у тестах, перевірено),
  навіть якщо тести йдуть на Linux. Поведінку, яка залежить від платформи (шорткати, прокручування,
  виділення тексту), перевіряють з `variant: TargetPlatformVariant.only(TargetPlatform.linux)`.
- **Шрифт — тестовий**: кожен символ малюється прямокутником однакової ширини. Розміри тексту
  передбачувані й не залежать від системних шрифтів.
- **Кадрів немає, доки їх не попросять.** `setState` позначає елемент брудним, але `build`
  виконається на наступному `pump`.
- **Час фейковий.** `Timer`, `Future.delayed`, анімації йдуть за годинником, який рухає лише
  тест.

> ⚠️ **Нюанс.** Кожен виклик `WidgetTester`, що повертає `Future`, мусить бути з `await`.
> Без нього наступний виклик падає (перевірено): «Guarded function conflict. You must use "await"
> with all Future-returning test APIs.» Це не прискіпливість: незавершений `tap` і наступний `pump`
> перемішали б події.

## Кадри й час

### `pumpWidget`, `pump`, `pump(duration)`

- `pumpWidget(widget)` — зробити `widget` коренем і побудувати кадр. Повторний `pumpWidget` з
  іншим деревом — як rebuild кореня: елементи зіставляються (урок 22), `State` зберігаються. Так
  перевіряють `didUpdateWidget`.
- `pump()` — побудувати один кадр: виконати microtask'и, `build` брудних елементів, layout, paint.
  Час не рухається.
- `pump(duration)` — посунути фейковий годинник на `duration` (спрацюють таймери, чий час настав)
  і побудувати кадр.

Перевірено на кнопці, яка чекає `Future.delayed(1 s)` і показує «done»:

```dart
await tester.tap(find.text('start'));
await tester.pump();                                   // done? false
await tester.pump(const Duration(milliseconds: 500));  // done? false
await tester.pump(const Duration(milliseconds: 500));  // done? true
```

> ⚠️ **Нюанс.** `pump(duration)` будує **один** кадр наприкінці інтервалу, а не кадр на кожні
> 16 мс. Анімація на 300 мс після `pump(Duration(milliseconds: 300))` опиняється в кінцевому
> стані, але проміжні кадри не побудовано. Якщо проміжні важливі — кілька `pump` з малим
> кроком.

### `pumpAndSettle`

`pumpAndSettle()` будує кадри з кроком 100 мс, доки є заплановані кадри (триває анімація,
перехід маршруту, `Ink`-хвиля). Зручний після дій, що запускають анімацію: відкрити діалог,
перейти на екран.

Його пастка — нескінченні анімації. Перевірено: на екрані з `CircularProgressIndicator`
`pumpAndSettle` кидає `FlutterError('pumpAndSettle timed out')` — за замовчуванням через 10 хвилин
**фейкового** часу, тобто миттєво насправді. Спінер завантаження — нескінченна анімація.
Доки він на екрані, використовуй `pump`/`pump(duration)`.

`pumpAndSettle` рухає час, тому таймери за цей час спрацьовують. Він не чекає **справжніх**
асинхронних операцій: читання файлу, сокет, ізолят живуть поза фейковою зоною. Перевірено:
`await File('pubspec.yaml').readAsString()` просто в тілі `testWidgets` не завершується ніколи,
тест падає за таймаутом. Для справжнього введення-виведення —
`await tester.runAsync(() => File('pubspec.yaml').readAsString())`: усередині `runAsync` час і
event loop справжні.

### Фейковий час і таймери

Таймери, `Future.delayed`, `Stopwatch` усередині `testWidgets` підкоряються фейковому годиннику.
Це дає змогу перевірити debounce на 300 мс з точністю до мілісекунди (урок 29). Зворотний бік:
наприкінці тесту не має лишатися таймерів. Якщо лишився — тест падає з «A Timer is still pending
even after the widget tree was disposed». Типові джерела: забутий `cancel`, автоматичні повтори
Riverpod 3 після винятку в провайдері, `Future.delayed` у коді, якого тест не дочекався.

## Finder'и й матчери

**Finder** описує, *як* знайти віджети; шукати він починає лише під час перевірки. Основні:

| Finder | Що шукає |
|---|---|
| `find.text('Save')` | `Text`/`RichText` з цим текстом |
| `find.byType(TextField)` | віджети точного типу |
| `find.byKey(const ValueKey('popup'))` | за ключем — найстійкіший спосіб |
| `find.byIcon(Icons.add)` | `Icon` з цією іконкою |
| `find.widgetWithText(TextButton, 'Add')` | віджет типу, усередині якого є текст |
| `find.descendant(of: a, matching: b)` | `b` усередині `a` |
| `find.ancestor(of: a, matching: b)` | `b` над `a` |
| `find.byWidgetPredicate((w) => ...)` | за власною умовою |
| `find.bySemanticsLabel('Close')` | за семантикою (те, що читає screen reader) |

Звуження: `.first`, `.last`, `.at(i)`. Отримати об'єкти: `tester.widget<T>(finder)`,
`tester.state<S>(finder)`, `tester.renderObject(finder)`, геометрію — `tester.getRect`,
`getSize`, `getCenter`, `getTopLeft`.

**Матчери** кількості: `findsOneWidget` (рівно один), `findsNothing`, `findsNWidgets(n)`,
`findsAtLeastNWidgets(n)`, `findsWidgets`/`findsAny` (хоча б один).

> ⚠️ **Нюанс.** Finder'и за замовчуванням пропускають **offstage**-віджети (`skipOffstage: true`).
> Перевірено: в `IndexedStack(index: 0, children: [Text('first'), Text('second')])`
> `find.text('second')` не знаходить нічого, а `find.text('second', skipOffstage: false)` — один.
> Те саме для екрана під непрозорим маршрутом.

> ⚠️ **Нюанс.** Finder'и ходять деревом **елементів**. Віджет з `OverlayPortal` знаходиться як
> нащадок свого `OverlayPortal`, хоча намальований в overlay (урок 28). Про те, де віджет
> намальований, питай геометрію (`getRect`) або дерево `RenderObject`'ів.

Що шукати — питання стійкості тесту. Текст змінюється під час локалізації та правок формулювань;
тип — під час рефакторингу; ключ змінюється, лише коли його змінюють навмисно. Добре правило:
шукай так, як шукає користувач (текст, підпис, семантика), а там, де це неоднозначно, — за
ключем.

## Введення

```dart
await tester.tap(find.text('Add'));                       // pointer down + up in the centre
await tester.longPress(find.text('item'));
await tester.drag(find.byType(ListView), const Offset(0, -300));
await tester.enterText(find.byType(TextField), 'milk');   // focuses the field and sets its text
await tester.testTextInput.receiveAction(TextInputAction.done); // Enter on the keyboard
await tester.sendKeyEvent(LogicalKeyboardKey.escape);     // down + up to the primary focus
await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft); // hold a modifier
```

- `tap` обчислює центр знайденого віджета й перевіряє, що hit test у цій точці влучить у
  нього. Якщо віджет перекритий або за межами екрана, буде попередження «A call to tap() with
  finder ... derived an Offset ... that would not hit test on the specified widget», і тап
  влучить туди, куди влучить (урок 27).
- `enterText` замінює текст цілком через тестовий `TextInput`, наче його ввела клавіатура
  ОС: `onChanged` викликається.
- Клавіші йдуть первинному фокусу (урок 27): перед `sendKeyEvent` переконайся, що фокус там, де
  треба (`autofocus`, тап по полю, `pump` після `requestFocus`).
- Миша (наведення, права кнопка): `tester.createGesture(kind: PointerDeviceKind.mouse)` і його
  `moveTo`, `down`, `up`.

## Залежності: overrides і фейки

### Дизайн, придатний для тестування

Віджет, який сам створює `HttpClient` або викликає `DateTime.now()`, важко протестувати:
результат залежить від мережі й годинника. Рішення — отримувати такі речі **ззовні**. У
застосунку на Riverpod «ззовні» — це провайдер:

```dart
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

class Deadline extends ConsumerWidget {
  const Deadline({super.key, required this.due});

  final DateTime due;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overdue = ref.watch(clockProvider)().isAfter(due);
    return Text(overdue ? 'Overdue' : 'On time');
  }
}
```

У тесті годинник підміняють:

```dart
await tester.pumpWidget(
  ProviderScope(
    overrides: [clockProvider.overrideWithValue(() => DateTime(2026, 3, 1, 9))],
    child: MaterialApp(home: Deadline(due: DateTime(2026, 2, 1))),
  ),
);
expect(find.text('Overdue'), findsOneWidget);
```

- `overrideWithValue(value)` — для `Provider`, коли є готове значення.
- `overrideWith((ref) => ...)` — замінити функцію створення (у `FutureProvider`,
  `NotifierProvider` та інших; для `Notifier` передаєш фабрику свого класу).
- `ProviderContainer.test(overrides: [...])` — те саме без віджетів, для unit-тестів; контейнер
  знищиться сам наприкінці тесту.
- `tester.container()` (з `flutter_riverpod`) дістає контейнер `ProviderScope` у widget-тесті,
  щоб прочитати або змінити стан напряму.

> 🔁 **У PHP/Vue:** це dependency injection. У Laravel ти зробив би `$this->app->instance(Clock::class,
> new FrozenClock(...))`, у Vue — `provide` у `mount(..., { global: { provide } })`. У Riverpod
> контейнер провайдерів і є DI-контейнером, а `overrides` — реєстрація підмін.

Два правила з уроку 29, що стосуються тестів:

- у Riverpod 3 виняток у провайдері запускає **повтори** — таймери, які тест має дочекатися
  або скасувати. Вимкни їх: `ProviderScope(retry: (retryCount, error) => null, ...)`
  або `ProviderContainer.test(retry: ...)`;
- зміна стану `Notifier` може дійти до віджета на кадр пізніше: після асинхронної
  зміни — `pumpAndSettle()` (якщо немає нескінченної анімації) або два `pump()`.

### Фейк, мок, стаб

- **Стаб** повертає заготовлені відповіді: `overrideWithValue(() => fixedTime)`.
- **Фейк** — робоча спрощена реалізація: репозиторій на списку в пам'яті замість бази. Поводиться
  як справжній (додав — завантажив — отримав), і тести перевіряють результат, а не порядок
  викликів.
- **Мок** (пакети `mockito`, `mocktail`) записує виклики, тест перевіряє, що викликали:
  `verify(repo.add('x')).called(1)`.

Віддавай перевагу фейкам: тест на моках перевіряє, *як* код працює, і ламається від будь-якого
рефакторингу, тест на фейку — *що* вийшло. Добрий фейк ще й керований: затримка, помилка на
вимогу, лічильники викликів. Вправа 3 — саме такий фейк. Для точного контролю над моментом
відповіді фейк повертає `Completer.future`, а тест сам викликає `complete` — так зроблено тести
уроків 29 і 30.

## Golden-тести

Golden-тест порівнює картинку відмальованого віджета зі збереженим PNG:

```dart
testWidgets('the save button looks right', (tester) async {
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(child: FilledButton(onPressed: () {}, child: const Text('Save'))),
      ),
    ),
  );
  await expectLater(find.byType(FilledButton), matchesGoldenFile('save_button.png'));
});
```

Перший запуск без еталона падає; еталон створюють командою `flutter test --update-goldens` і
кладуть у репозиторій поруч із тестом. Що показала перевірка:

- картинка — **не лише кнопка**, а весь екран 800×600: знімається найближчий предок з
  `RepaintBoundary` (тут — корінь маршруту). Щоб зняти лише віджет, обгорни його в
  `RepaintBoundary` у тесті;
- текст на картинці — прямокутники тестового шрифту, а не літери. Щоб побачити справжні
  шрифти, їх завантажують у тесті (`FontLoader`), і тоді картинка залежить від цих файлів.

Плюси й мінуси:

| За | Проти |
|---|---|
| ловлять те, що не виразиш `expect`'ом: відступи, кольори, тіні, обрізання | падають від будь-якої візуальної правки, навіть бажаної: щоразу перестворювати еталони й дивитися дифф картинок |
| дешеві в написанні | рендеринг відрізняється між ОС, версіями Flutter і рушіями відмальовування: еталон з macOS може не збігтися на Linux у CI на кілька пікселів згладжування |
| документують зовнішній вигляд | PNG у репозиторії; рев'ю «картинки змінилися» потребує очей |

Практика: golden'и — для дизайн-системи та складного відмальовування (графік, `CustomPainter`,
урок 31), генеруються й перевіряються на одній платформі (зазвичай у CI на Linux), а поведінку
перевіряють звичайними `expect`.

## Як це влаштовано всередині

**Чому віджет-тести детерміновані.** У застосунку кадри приходять від рушія за vsync, а час
— від системного годинника. У тесті `TestWidgetsFlutterBinding` підміняє обидва: кадр — це виклик
`handleBeginFrame`/`handleDrawFrame` з `pump`, а годинник — `FakeAsync`, який зберігає чергу
таймерів і microtask'ів і виконує їх, коли тест рухає час. Жоден колбек не виконається
«сам собою» між двома рядками тесту.

**Чому немає справжнього введення-виведення.** Платформні канали (файли, буфер обміну, вікна) у
widget-тесті не під'єднані до ОС: виклик плагіна без підміни падає з `MissingPluginException`.
Підміняють через `tester.binding.defaultBinaryMessenger.setMockMethodCallHandler` або, краще,
закривають плагін власним інтерфейсом і підміняють його провайдером. Справжні плагіни — лише в
integration-тестах.

**Чому тест для бага має падати без виправлення.** Тест, який проходить і з багом, і без
нього, нічого не перевіряє. Вправа 4 доводить це до методу: твоя перевірка запускається проти
правильного віджета (має пройти) і проти п'яти зіпсованих (має впасти на кожному). Це
ручна версія **мутаційного тестування**.

## Нестабільні тести

Flaky-тест то проходить, то падає без змін у коді. Він гірший, ніж відсутність тесту: йому
перестають вірити й пропускають справжній збій. Причини за частотою:

1. **Справжній час.** `DateTime.now()` у коді («сьогодні понеділок?»), `Stopwatch` у
   `test()` без фейкового годинника, тест «о 23:59». Рішення — годинник через провайдер.
2. **Спільний стан між тестами.** Глобальна змінна, синглтон, кеш у `static`, спільний
   `ProviderContainer` на файл. Тест проходить сам, падає в наборі — або навпаки, залежно
   від порядку. Кожен тест створює все сам; `setUp` перестворює фейки.
3. **Зовнішній світ.** Мережа, файлова система, системна база, системні шрифти. У widget-тестах —
   фейки; в integration — ізольовані ресурси, створені для тесту.
4. **Гонки з асинхронністю.** Не дочекався (`pump` замість `pumpAndSettle` після анімації),
   `runAsync` зі справжнім таймінгом, забутий `await`.
5. **Анімації та `pumpAndSettle`.** Нескінченна анімація — таймаут; анімація, яка
   перезапускається від стану, — іноді таймаут.
6. **Залежність від платформи.** Golden'и, порівняння розмірів тексту зі справжніми шрифтами,
   поведінка, що відрізняється на Android і Linux.
7. **Випадковість.** `Random()` без seed, порядок `HashSet`/`HashMap` з об'єктами без
   стабільного `hashCode`.

## Типові помилки

**1. Немає `pump` після дії.**

```dart
await tester.tap(find.text('Add'));
expect(find.text('milk'), findsOneWidget); // fails: setState ran, build did not
```

Після `tap` — `await tester.pump()`.

**2. `pumpAndSettle` зі спінером на екрані.** «pumpAndSettle timed out». Використовуй
`pump(duration)`.

**3. Тест читає віджет, а не екран.** `expect(controller.text, 'x')` перевіряє контролер, але
не те, що бачить користувач. Для відображення — finder'и.

**4. Глобальний фейк на весь файл.**

```dart
final repo = FakeTodoRepository(); // shared by every test below
```

Перший тест щось додав — другий це бачить. Створюй у `setUp` або в самому тесті.

**5. Повтори Riverpod у тестах.** «A Timer is still pending» після тесту з помилкою в провайдері.
`retry: (retryCount, error) => null` у `ProviderScope` тесту.

**6. Тест проходить без виправлення.** Написав тест на баг — відкоти виправлення й переконайся,
що тест падає.

**7. Перевірка за нестійкою ознакою.** `find.byType(Text).at(3)` зламається від будь-якого нового
тексту на екрані. Шукай за змістом: текст, ключ, `descendant` від зрозумілого контейнера.

## Контрольні запитання

1. Чим widget-тест у Flutter відрізняється від тесту компонента в jsdom? Що в ньому справжнє, а
   що підмінене?
2. Кнопка після натискання чекає `Future.delayed(1 s)` і показує «done». Що побачить тест після
   `tap` і `pump()`? А після ще одного `pump(Duration(seconds: 1))`?
3. Чим `pump(const Duration(milliseconds: 300))` відрізняється від `pumpAndSettle()` для анімації
   на 300 мс?
4. Чому `pumpAndSettle` падає, якщо на екрані `CircularProgressIndicator`? Скільки це триває в
   справжньому часі?
5. Тест читає файл через `File.readAsString` усередині `testWidgets` і зависає. Чому і що
   робити?
6. Чому `find.text('second')` не знаходить текст у другій дитині `IndexedStack`? Як знайти його,
   якщо дуже треба?
7. Знайди помилку:

   ```dart
   testWidgets('adds', (tester) async {
     await tester.pumpWidget(app);
     tester.enterText(find.byType(TextField), 'milk');
     await tester.tap(find.text('Add'));
     await tester.pump();
     expect(find.text('milk'), findsOneWidget);
   });
   ```

8. Як зробити віджет, який показує «Доброго ранку» залежно від часу доби, придатним для
   тестування? Напиши провайдер і override у тесті.
9. Чим фейк відрізняється від мока? Чому фейки зазвичай кращі?
10. Тест на `FutureProvider`, який кидає `Exception`, падає з «A Timer is still pending».
    Звідки таймер?
11. Ти зробив golden-тест кнопки, а на картинці весь екран і прямокутники замість літер. Чому?
12. Назви три аргументи проти golden-тестів і випадок, де вони все ж виправдані.
13. Тест проходить, коли запущений сам, і падає в повному наборі. Назви дві ймовірні причини.
14. Як переконатися, що тест на виправлений баг справді його ловить?

## Вправи

```bash
cd flutter_exercises
flutter test test/lesson_30_test.dart --name "exercise 1"
```

### 1. ★ Передбач: кадри, час, finder'и

Файл: `lib/lesson_30/predictions.dart`. Чотири прогнози: що бачить тест після кожного `pump`;
чи кине `pumpAndSettle` при спінері; скільки знайде `find.text` у прихованій дитині
`IndexedStack`; якого розміру тестове вікно.

`--name "exercise 1"`.

### 2. ★★ Годинник як залежність

Файл: `lib/lesson_30/greeting.dart`: `clockProvider` і `Greeting`. Тест підміняє годинник і
перевіряє всі межі часу доби.

`--name "exercise 2"`. Підказки: розділ «Дизайн, придатний для тестування»; чому провайдер
віддає функцію, а не `DateTime`; `switch` з реляційними патернами (`>= 5 && < 12`, урок 14) для
діапазонів годин.

### 3. ★★ Спроєктуй: керований фейк репозиторію

Файл: `lib/lesson_30/todo_repository.dart`, клас `FakeTodoRepository`. Вимоги в
doc-коментарі: копії замість спільних списків, затримка, помилка на один виклик, лічильники.
Решту коду файлу дано — тест ганяє через фейк сторінку `TodoListPage`.

`--name "exercise 3"`. Підказки: чому `load` має повернути копію (урок 15); як затримка
пов'язана з фейковим часом; що означає «помилка на один виклик» для поля `failNextLoad`.

### 4. ★★★ Напиши перевірку, яка ловить баги

Файл: **`test/lesson_30/checks.dart`** (не `lib/`: перевірка використовує `flutter_test`, а він —
залежність лише для тестів). Функція `checkTodoInput(tester, app)` перевіряє, що `app`
виконує всі обіцянки `TodoInput` з `lib/lesson_30/todo_input.dart`. Тест уроку запускає її
проти справжнього `TodoInput` (має пройти) і проти п'яти віджетів з різними багами (має
впасти на кожному). Які це баги — не підглядай у тест; виведи їх з doc-коментаря
`TodoInput`: кожна обіцянка — кандидат.

`--name "exercise 4"`. Підказки: розділи «Введення» та «Finder'и й матчери»; Enter — це
`receiveAction`, а не `sendKeyEvent`; як перевірити порядок елементів, а не лише їхню наявність;
`reason:` в `expect` зробить падіння зрозумілим.

## Далі

- [Testing Flutter apps](https://docs.flutter.dev/testing/overview).
- [An introduction to widget testing](https://docs.flutter.dev/cookbook/testing/widget/introduction).
- [WidgetTester](https://api.flutter.dev/flutter/flutter_test/WidgetTester-class.html).
- [Integration testing](https://docs.flutter.dev/testing/integration-tests).

Перед наступним уроком переконайся, що:

- [ ] знаєш, що робить кожен із `pump`, `pump(duration)`, `pumpAndSettle`, і коли останній
      не можна;
- [ ] пишеш `await` перед кожним викликом `tester`;
- [ ] підміняєш залежності через `overrides` і пишеш керовані фейки;
- [ ] розумієш ціну golden-тестів;
- [ ] перевіряєш, що тест на баг падає без виправлення.
