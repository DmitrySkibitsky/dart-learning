# 15. Незмінність і рівність значень

> **Після уроку ти зможеш:**
> - пояснити різницю між `final` і `const`: де незмінність поверхнева (shallow), а де глибока
>   (deep);
> - писати незмінні класи з `const`-конструктором, `copyWith`, `==` і `hashCode`;
> - відрізняти «параметр не передали» від «передали `null`» у `copyWith`;
> - обирати між `List.unmodifiable` і `UnmodifiableListView`;
> - пояснити, чому Flutter і Riverpod **замінюють** стан, а не змінюють його, і чим це
>   відрізняється від реактивності Vue.
>
> **Треба знати:** класи й конструктори (урок 08), колекції (06), дженерики (13), записи (14).

## Навіщо це

У Vue ти пишеш `state.items.push(item)` — і інтерфейс оновлюється. Vue обгортає стан у `Proxy`,
перехоплює кожну зміну й знає, які компоненти від неї залежать. У Flutter і Riverpod те саме не
спрацює:

```dart
class Store<T> {
  Store(this._state);
  T _state;
  final _listeners = <void Function(T)>[];

  T get state => _state;
  set state(T next) {
    if (next == _state) return;
    _state = next;
    for (final l in _listeners) {
      l(next);
    }
  }

  void listen(void Function(T) l) => _listeners.add(l);
}

void main() {
  final store = Store<List<String>>(['a']);
  store.listen((s) => print('notified: $s'));
  store.state.add('b');
  print('after mutation: ${store.state}');
  store.state = [...store.state, 'c'];
  print('done');
}
```

```
after mutation: [a, b]
notified: [a, b, c]
done
```

Зміна списку на місці пройшла **непоміченою**: ніхто не викликав сетер, слухачі мовчать, UI
показує старе. Сповіщення прийшло лише тоді, коли стан **замінили** новим об'єктом. Так влаштовані
`setState`, `ValueNotifier`, Riverpod, Bloc: вони не стежать за змінами всередині об'єкта, а
порівнюють старе значення з новим.

Звідси весь урок: щоб така модель працювала, стан має бути **незмінним** (його не можна змінити на
місці, лише замінити), а «чи змінився він» має визначатися **рівністю значень** (`==`), а не тим,
чи це той самий об'єкт.

> 🔁 **У JS/PHP/Vue:** у React і Redux правило те саме: «не мутуй state, повертай новий». У PHP
> об'єкти передаються за посиланням, і `readonly`-властивості (PHP 8.1) — найближчий аналог
> `final`. Vue — виняток: його реактивність побудована на мутації через проксі. У Dart немає
> `Proxy`, який міг би перехопити запис у довільне поле, тож підхід Vue тут неможливий у принципі.

## `final` і `const`

```dart
void main() {
  final list = [1, 2];
  list.add(3);         // fine: the variable is final, the list is not
  print(list);
  const clist = [1, 2];
  try {
    clist.add(3);
  } catch (e) {
    print('${e.runtimeType}: $e');
  }
}
```

```
[1, 2, 3]
UnsupportedError: Unsupported operation: Cannot add to an unmodifiable list
```

| | `final` | `const` |
|---|---|---|
| Що фіксується | **змінна**: їй не можна присвоїти інше значення | **значення**: його обчислено під час компіляції, і воно не змінюється |
| Коли відоме значення | у рантаймі, один раз | під час компіляції |
| Глибина | поверхнева: об'єкт усередині можна змінювати | глибока: усе, що всередині, теж константа |
| Де | локальні змінні, поля, top-level | локальні змінні, `static` і top-level, літерали й виклики конструкторів |

Повторне присвоєння `final`-змінній — помилка компіляції `Can't assign to the final variable
'f'.` Але `final` нічого не каже про сам об'єкт:

```dart
final finalList = [[1]];
finalList[0].add(2);
print(finalList);

const list = [[1], [2]];
list[0].add(3); // throws
```

```
[[1, 2]]
UnsupportedError: Unsupported operation: Cannot add to an unmodifiable list
```

`const` **глибокий**: внутрішній `[1]` у константному літералі — теж константа. Це можливо тому,
що константу повністю обчислює компілятор, і змінних частин вона містити не може.

Поле екземпляра не може бути `const` (`Only static fields can be declared as const.`): значення
поля в кожного об'єкта своє, а `const` — одне на всю програму. Для полів незмінність — це `final`.

> 🔁 **У JS/PHP/Vue:** `final` — це `const` із JavaScript (`const arr = []; arr.push(1)`
> працює). Дартівський `const` аналога в JS не має; найближче — `Object.freeze`, застосований
> рекурсивно, але обчислений під час компіляції.

## `const`-конструктори й канонізація

Клас, у якого всі поля `final`, може оголосити `const`-конструктор. Тоді його екземпляри можна
створювати як константи:

```dart
class Point {
  const Point(this.x, this.y);
  final int x, y;
}

void main() {
  print(identical(const Point(1, 2), const Point(1, 2)));
  print(identical(Point(1, 2), Point(1, 2)));
  print(identical(const [1], const [1]));
  const p = Point(1, 2);
  const List<Point> ps = [Point(1, 2)];
  print(identical(p, ps[0]));
}
```

```
true
false
true
true
```

- **Канонізація** (canonicalization): однакові константні вирази дають **той самий** об'єкт на
  всю програму. Два `const Point(1, 2)` у різних файлах — один об'єкт у пам'яті.
- `Point(1, 2)` без `const` — звичайний виклик конструктора, щоразу новий об'єкт, навіть якщо
  конструктор константний.
- **Константний контекст**: усередині `const`-літерала чи ініціалізатора `const`-змінної слово
  `const` у вкладених виразах можна (і прийнято) не писати: `const [Point(1, 2)]`.

Обмеження `const`-конструктора і чому вони саме такі:

```dart
class Point {
  const Point(this.x, this.y);
  int x; // error on purpose
  final int y;
}
```

```
Error: Constructor is marked 'const' so all fields must be final.
```

```dart
final n = 3;
const p = Point(n, 2); // error on purpose: n is not a constant
const b = Box(Tag('x')); // error on purpose: Tag has no const constructor
```

```
Error: Not a constant expression.
Error: Cannot invoke a non-'const' constructor where a const expression is expected.
```

Константу обчислює компілятор, тож усе, з чого вона складається, має бути відоме під час
компіляції, а сама вона не може змінюватися — інакше зміна «одного» об'єкта зачепила б усі місця,
де його канонізовано.

> ⚠️ **Нюанс.** `const`-конструктор не робить клас «глибоко» незмінним, якщо викликати його без
> `const`. `Team('core', ['ann'])` з полем `final List<String> members` дозволяє
> `team.members.add('bob')`: список звичайний. `const Team('core', ['ann'])` — ні, там список
> константний. Глибину незмінності дає не конструктор, а те, які об'єкти лежать у полях.

Навіщо канонізація на практиці: у Flutter `const`-віджет — це один об'єкт, який не створюється
заново під час кожної перебудови. Фреймворк бачить, що новий віджет — **той самий** об'єкт, що й
минулого разу, і пропускає перебудову всього піддерева (докладніше в уроках 22 і 31). Тому
аналізатор у Flutter-проєктах підказує `prefer_const_constructors`.

## Незмінний клас

Рецепт:

1. Усі поля `final`.
2. `const`-конструктор, якщо поля це дозволяють.
3. Колекції в полях — незмінні копії (захисне копіювання, нижче).
4. Зміна — через `copyWith`, який повертає **новий** об'єкт.
5. `==` і `hashCode` за значенням.
6. Клас `final` (урок 11), якщо його не задумано для успадкування: це спрощує `==` (нижче).

### `copyWith`

```dart
class Profile {
  const Profile({required this.name, this.nickname});
  final String name;
  final String? nickname;

  Profile copyWith({String? name, String? nickname}) =>
      Profile(name: name ?? this.name, nickname: nickname ?? this.nickname);

  @override
  String toString() => 'Profile($name, $nickname)';
}
```

Це стандартна наївна версія, і в ній є діра: **nullable-поле не можна скинути в `null`**.
`copyWith(nickname: null)` і `copyWith()` не розрізнити — в обох випадках параметр `null`, і `??`
бере старе значення:

```dart
final p = Profile(name: 'Ann', nickname: 'annie');
print(p.copyWith(nickname: null)); // the naive copyWith above
```

```
Profile(Ann, annie)
```

Користувач видалив нік, а той лишився. Є два способи відрізнити «не передали» від «передали
`null`».

**Обгорнути у функцію.** Параметр — не значення, а функція, що його поверне. `null` замість
функції означає «не передали», а функція, яка повертає `null`, — «скинути»:

```dart
Profile copyWith({String? name, String? Function()? nickname}) => Profile(
  name: name ?? this.name,
  nickname: nickname != null ? nickname() : this.nickname,
);

print(p.copyWith(nickname: () => null));
print(p.copyWith(name: 'Anna'));
```

```
Profile(Ann, null)
Profile(Anna, annie)
```

Тип лишається суворим: `() => 42` не скомпілюється. Ціна — синтаксис `() => value` на боці
виклику. У Flutter для таких колбеків є typedef `ValueGetter<T>`.

**Значення-маркер (sentinel).** Типове значення параметра — приватний об'єкт-маркер, і
`identical` з ним означає «не передали»:

```dart
const _unset = Object();

class Profile {
  // ...
  Profile copyWith({String? name, Object? nickname = _unset}) => Profile(
    name: name ?? this.name,
    nickname: identical(nickname, _unset) ? this.nickname : nickname as String?,
  );
}
```

```dart
print(p.copyWith(nickname: null)); // Profile(Ann, null)
print(p.copyWith());               // Profile(Ann, annie)
```

Виклик виглядає природно, але тип параметра — `Object?`: `copyWith(nickname: 42)` скомпілюється
і впаде в рантаймі на `as String?`. Так роблять генератори коду (`freezed`), де сигнатуру назовні
показує згенерований інтерфейс. Вручну надійніша функція.

### Захисне копіювання колекцій

```dart
class Cart {
  Cart(List<String> items) : items = List.unmodifiable(items);
  final List<String> items;
}

void main() {
  final cart = Cart(['a']);
  try {
    cart.items.add('b');
  } catch (e) {
    print('${e.runtimeType}: $e');
  }
  final next = Cart([...cart.items, 'b']);
  print('${cart.items} ${next.items}');
}
```

```
UnsupportedError: Unsupported operation: Cannot add to an unmodifiable list
[a] [a, b]
```

Без `List.unmodifiable` у конструкторі в об'єкта дві діри: той, хто викликав, зберіг посилання на
свій список і може змінити його пізніше, а той, хто отримав об'єкт, може зробити
`cart.items.add(...)`. Обидві ламають «незмінність» без жодного попередження.

## Незмінні колекції

```dart
import 'dart:collection';

void main() {
  final source = [1, 2];
  final copy = List.unmodifiable(source);
  final view = UnmodifiableListView(source);
  source.add(3);
  print(copy);
  print(view);
  try {
    view.add(4);
  } catch (e) {
    print('${e.runtimeType}: $e');
  }
  final m = Map.unmodifiable({'a': 1});
  try {
    m['b'] = 2;
  } catch (e) {
    print('${e.runtimeType}: $e');
  }
}
```

```
[1, 2]
[1, 2, 3]
UnsupportedError: Unsupported operation: Cannot add to an unmodifiable list
UnsupportedError: Unsupported operation: Cannot modify unmodifiable map
```

| | Що це | Бачить зміни джерела | Ціна |
|---|---|---|---|
| `List.unmodifiable(xs)`, `Map.unmodifiable`, `Set.unmodifiable` | **копія**, яку не можна змінювати | ні | O(n) під час створення |
| `UnmodifiableListView(xs)`, `UnmodifiableMapView` (з `dart:collection`) | **обгортка** над тим самим списком | так | O(1) |
| `const [...]` | константа | — | безкоштовно, але лише для значень, відомих під час компіляції |
| `List<T>.of(xs)`, `[...xs]` | звичайна змінна копія | ні | O(n) |

- У незмінному класі — `unmodifiable`: об'єкт не повинен залежати від чужого списку.
- Щоб віддати назовні «лише для читання» свій внутрішній змінний стан без копіювання —
  `UnmodifiableListView`: власник сам змінює список, решта лише читають.

> ⚠️ **Нюанс.** Незмінність тут — **у рантаймі**. Тип `List<T>` і далі оголошує `add`, аналізатор
> не попередить, помилка — `UnsupportedError` під час виклику. Якщо потрібна заборона на рівні
> типів, віддавай назовні `Iterable<T>` (у нього немає `add`) або обгорни в extension type
> (урок 10) з самими гетерами.

> ⚠️ **Нюанс.** `final copy = List.unmodifiable(source);` без аргументу типу дає `List<dynamic>`:
> конструктор приймає `Iterable` і виводить тип лише з контексту (урок 13). Пиши
> `List<int>.unmodifiable(source)` або оголошуй тип поля.

## `==` і `hashCode`

Типово `==` в об'єкта — **ідентичність**: `Point(1, 2) == Point(1, 2)` — `false`, це два різні
об'єкти. Для даних-значень (гроші, координати, налаштування) це хибно: два однакові значення мають
бути рівні.

```dart
class ValuePoint {
  const ValuePoint(this.x, this.y);
  final int x, y;

  @override
  bool operator ==(Object other) =>
      other is ValuePoint && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);
}

void main() {
  print(ValuePoint(1, 2) == ValuePoint(1, 2));
  print(identical(ValuePoint(1, 2), ValuePoint(1, 2)));
  print({ValuePoint(1, 2), ValuePoint(1, 2)}.length);
}
```

```
true
false
1
```

Контракт, який мусить дотримуватися кожен `==`:

- **рефлексивність**: `a == a`;
- **симетричність**: `a == b` ⇔ `b == a`;
- **транзитивність**: `a == b` і `b == c` ⇒ `a == c`;
- **узгодженість із `hashCode`**: якщо `a == b`, то `a.hashCode == b.hashCode`. Зворотне не
  обов'язкове: різні об'єкти можуть мати однаковий геш (колізія).

Параметр `==` — `Object`, а не `ValuePoint`: порівнювати можна з будь-чим, і `other is
ValuePoint` заодно звужує тип (type promotion). `null` до `==` не доходить: `a == null` мова
перевіряє сама.

### Чому `hashCode` обов'язковий

`HashSet`, `HashMap` і літерали `{}` (типово `LinkedHashMap`/`LinkedHashSet`) спершу шукають
кошик за `hashCode`, а `==` викликають лише всередині нього. Якщо `==` перевизначено, а `hashCode`
ні, рівні об'єкти потрапляють у різні кошики:

```dart
class Eq {
  Eq(this.v);
  final int v;
  @override
  bool operator ==(Object other) => other is Eq && other.v == v;
}

void main() {
  print({Eq(1), Eq(1)}.length);
  print(Eq(1) == Eq(1));
}
```

```
2
true
```

Множина з двома «рівними» елементами. Лінт `hash_and_equals` (входить у стандартний набір
`package:lints`) це ловить: `Missing a corresponding override of 'hashCode'.`

`Object.hash(a, b, c)` комбінує геші полів (до 20 аргументів) і **враховує порядок**:
`Object.hash(1, 2) != Object.hash(2, 1)`. Для колекції полів — `Object.hashAll(list)` (порядок
важливий) або `Object.hashAllUnordered(set)`.

### Поля-колекції

`List` порівнюється за ідентичністю: `[1, 2] == [1, 2]` — `false`. Якщо в класі є поле-список,
`other.tags == tags` порівняє посилання, і два однакові об'єкти виявляться нерівними. Треба
порівнювати поелементно й гешувати через `Object.hashAll(tags)`. У Flutter для цього є
`listEquals`, у `package:collection` — `ListEquality`; без залежностей — цикл на п'ять рядків
(вправа 3).

### Змінні об'єкти в `Set` і як ключі `Map`

```dart
class MutablePoint {
  MutablePoint(this.x, this.y);
  int x, y;
  // == and hashCode by x and y, as above
}

void main() {
  final pt = MutablePoint(1, 2);
  final set = {pt};
  pt.x = 10;
  print(set.contains(pt));
  print(set.contains(MutablePoint(1, 2)));
  print(set.length);
}
```

```
false
false
1
```

Об'єкт лежить у кошику для гешу `(1, 2)`, а шукають його за гешем `(10, 2)`. Тепер його не знайти
ні за новим значенням, ні за старим (старе не збігається за `==`). Ось головна причина, чому
рівність за значенням роблять лише в **незмінних** класах.

### `==` і успадкування

```dart
class Point {
  const Point(this.x, this.y);
  final int x, y;

  @override
  bool operator ==(Object other) =>
      other is Point && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);
}

class ColorPoint extends Point {
  const ColorPoint(super.x, super.y, this.color);
  final String color;

  @override
  bool operator ==(Object other) =>
      other is ColorPoint && super == other && other.color == color;

  @override
  int get hashCode => Object.hash(x, y, color);
}

void main() {
  final a = Point(1, 2);
  final b = ColorPoint(1, 2, 'red');
  print(a == b);
  print(b == a);
}
```

```
true
false
```

`Point.==` перевіряє `other is Point`, і `ColorPoint` проходить; зворотна перевірка вимагає
`ColorPoint`. Симетричність порушено, і `Set` із такими об'єктами поводитиметься по-різному
залежно від порядку вставлення. Просте рішення — оголосити клас-значення як `final class`: тоді
нащадків немає, і `is` безпечний. Якщо успадкування потрібне, порівнюй `other.runtimeType ==
runtimeType`.

> 🔁 **У JS/PHP/Vue:** у JS `===` для об'єктів — завжди ідентичність, перевизначити не можна;
> порівняння за значенням пишуть функціями (`isEqual` з lodash). У PHP `==` порівнює об'єкти за
> властивостями, `===` — ідентичність; перевизначити теж не можна. У Dart `==` — звичайний
> оператор, який можна перевизначити, і колекції, `Set`, `Map`, `expect` у тестах, Flutter і
> Riverpod використовують саме його.

Записи (урок 14) — вбудовані незмінні значення з `==` за полями. Якщо класу не потрібні методи й
ім'я, запис позбавляє від ручних `==`/`hashCode`.

## Чому Flutter і Riverpod замінюють стан

Повернімося до прикладу з початку. Фреймворк має відповісти на запитання «чи змінився стан і чи
треба перемалювати?». Можливі два підходи:

1. **Відстежувати кожен запис** (Vue): обгорнути об'єкт у проксі, перехоплювати присвоєння полів
   і `push`, вести граф залежностей. Потребує механізму перехоплення в мові.
2. **Порівнювати старе й нове** (Flutter, Riverpod, React): стан — незмінне значення, будь-яка
   зміна — новий об'єкт. Перевірка «чи змінився» — це `identical(old, new)` (дешево) або
   `old == new` (за значенням).

Dart обирає другий підхід, і на те є причини:

- **У мові немає проксі.** Немає способу перехопити `obj.field = x` у довільного класу без
  генерації коду. AOT-компіляція в машинний код і передбачувана продуктивність важливіші.
- **Порівняння дешеве завдяки структурному спільному використанню (structural sharing).**
  `toggleTodo` створює новий список, але перевикористовує всі незмінені `Todo`. Поелементне
  порівняння старого й нового списку швидко знаходить однакові елементи: `identical` перевіряється
  першим.
- **Передбачуваність.** Поки ти тримаєш посилання на старий стан, він не зміниться в тебе за
  спиною. Звідси «скасувати», історія змін, порівняння в тестах, безпечна передача між ізолятами
  (урок 19).

Як це виглядає в Riverpod (урок 26), схематично:

```dart
// Wrong: mutates the state in place. Riverpod sees the same object and
// does not notify; the UI keeps showing the old list.
state.todos.add(todo);

// Right: a new state object.
state = state.copyWith(todos: [...state.todos, todo]);
```

Riverpod порівнює попереднє й нове значення і сповіщає слухачів лише тоді, коли вони різні.
Починаючи з Riverpod 3.0 усі провайдери порівнюють через `==` (метод `updateShouldNotify`); у 2.x
одні провайдери використовували `==`, інші `identical`, і старі туторіали можуть описувати саме
це. Докладно — в уроці 26. Тому `==` класу стану прямо впливає на те, скільки разів перебудується
UI: без `==` за значенням кожне «порожнє» оновлення (`copyWith()` без змін) спричинить
перемальовування, а з хибним `==` (забув поле) справжня зміна не дійде до екрана.

У Flutter той самий принцип на рівні віджетів: `setState` не дивиться, що саме ти змінив, а просто
позначає елемент для перебудови; нові віджети порівнюються зі старими, і `const`-віджет,
`identical` попередньому, пропускає роботу повністю.

## Як це влаштовано всередині

**Константи.** `const`-вирази обчислює компілятор; результат потрапляє в образ програми
(snapshot) і під час завантаження вже існує. Канонізація — це таблиця «значення → об'єкт»: перед
створенням константи компілятор шукає таку саму (той самий клас, ті самі значення полів,
рекурсивно) і перевикористовує її. Звідси `identical(const Point(1, 2), const Point(1, 2))`.
Оскільки один об'єкт спільний для всієї програми, він мусить бути глибоко незмінним: константний
список реалізовано як незмінний клас, що кидає `UnsupportedError` під час запису.

**`final`-поле** — це поле без сетера. Компілятор забороняє присвоєння після ініціалізації, але
об'єкт у полі — звичайний об'єкт зі своїми правилами.

**`==` у колекціях.** `LinkedHashSet`/`LinkedHashMap` (те, що створюють літерали `{}`) — геш-таблиці:
`hashCode` обирає кошик, `==` порівнює всередині кошика. Тому:

- поганий (сталий) `hashCode` не ламає коректність, але робить пошук лінійним;
- `hashCode`, не узгоджений із `==`, ламає коректність: дублікати й елементи, яких не знайти;
- зміна полів, що беруть участь у геші, після вставлення — елемент «губиться».

**Передбачення в новому випадку.** Запитай себе: (1) це один об'єкт чи два (`const`,
канонізація, перевикористання при structural sharing); (2) чи перевизначено `==` у **цьому** класі
й у класах його полів (`List` — ні); (3) чи могло щось змінити об'єкт після того, як його
порівняли або поклали в `Set`.

## Типові помилки

**1. Мутація стану замість заміни.** `state.items.add(x)` — слухачі не дізнаються. Створюй новий
об'єкт: `state = state.copyWith(items: [...state.items, x])`.

**2. `final` замість незмінності.** `final List<String> tags` у «незмінному» класі, і
`settings.tags.add('x')` проходить. Виправлення: `List.unmodifiable` у конструкторі.

**3. Наївний `copyWith` для nullable-полів.** `copyWith(proxy: null)` не скидає проксі.
Виправлення: `String? Function()? proxy` або маркер `_unset`.

**4. `==` без `hashCode`.** Дублікати в `Set`, ключі, яких не знайти. Лінт `hash_and_equals`.

**5. Порівняння полів-списків через `==`.** `other.tags == tags` — порівняння посилань; два рівні
об'єкти нерівні, і Riverpod сповіщатиме на кожне «порожнє» оновлення. Порівнюй поелементно,
гешуй `Object.hashAll`.

**6. Змінний об'єкт з `==` за значенням у `Set`/`Map`.** Елемент губиться після зміни. Рівність за
значенням — лише для незмінних класів.

**7. `const` там, де значення мають бути різними.** `const` канонізує: два `const Counter()` —
один об'єкт. Якщо об'єкт зберігає щось змінне всередині (наприклад, `final _items = <int>[]` у
не-const класу), `const` неможливий — і це правильно.

**8. Забутий `const` у Flutter-віджетів без параметрів.** Не помилка, але зайві перебудови.
Аналізатор підкаже `prefer_const_constructors`.

## Контрольні запитання

1. Чим `final` відрізняється від `const`? Чому `final list = [1]; list.add(2);` працює, а з
   `const` — ні?
2. Що надрукує код?

   ```dart
   class P {
     const P(this.x);
     final int x;
   }
   print(identical(const P(1), const P(1)));
   print(identical(P(1), const P(1)));
   print(const [P(1)][0] == const P(1));
   ```

3. Чому поля класу з `const`-конструктором мусять бути `final`? Що зламалося б під час
   канонізації, якби це було не так?
4. У чому проблема наївного `copyWith({String? nickname})`? Опиши два рішення та їхні мінуси.
5. Знайди помилку:

   ```dart
   class Tag {
     Tag(this.name);
     final String name;
     @override
     bool operator ==(Object other) => other is Tag && other.name == name;
   }
   final tags = {Tag('a'), Tag('a')};
   ```

6. Чим `List.unmodifiable(xs)` відрізняється від `UnmodifiableListView(xs)`? Що обрати для поля
   незмінного класу, а що — для гетера, який віддає назовні внутрішній змінний список?
7. Чому в класі з полем `final List<String> tags` не можна писати `other.tags == tags` у `==`? Як
   правильно і як тоді рахувати `hashCode`?
8. Об'єкт поклали в `Set`, а потім змінили його поле, що бере участь у `hashCode`. Що поверне
   `set.contains(obj)` і чому?
9. Чому Flutter і Riverpod вимагають замінювати стан, а Vue дозволяє мутувати? Назви технічну
   причину на боці мови та дві переваги підходу із заміною.
10. Як `==` класу стану впливає на кількість перебудов UI в Riverpod? Що буде, якщо `==` не
    перевизначено, і що — якщо в ньому забуто поле?
11. Чи порушує такий код контракт `==`? Чому це небезпечно і як виправити?

    ```dart
    class Point { /* == checks other is Point and x, y */ }
    class ColorPoint extends Point { /* == checks other is ColorPoint, x, y, color */ }
    ```

12. Навіщо `toggleTodo` перевикористовує незмінені `Todo`, а не копіює весь список об'єктів?
13. Чому `const`-віджет у Flutter заощаджує роботу? Що фреймворк перевіряє першим?

## Вправи

Усі файли — в `exercises/lib/lesson_15/`, тести — `exercises/test/lesson_15_test.dart`.

### 1. ★ Передбач вивід — `predict.dart`

`demo()` перевіряє `identical` і `==` у констант, списків і записів, копію та обгортку
`unmodifiable`. Впиши вивід рядок за рядком.

```bash
dart test test/lesson_15_test.dart --name "exercise 1"
```

Підказки: що канонізується; чи перевизначено `==` у `Point` і в `List`; копія чи обгортка бачить
зміни джерела; `final` у змінної — це не `const` у значення.

### 2. ★★ Клас-значення — `money.dart`

Допиши `Money`: `==`, `hashCode`, `toString`, `+` (лише одна валюта), `*` з округленням.

```bash
dart test test/lesson_15_test.dart --name "exercise 2"
```

Підказки: `Object.hash`; від'ємні суми — знак окремо, потім модуль; `padLeft` для центів; `~/` і
`%`.

### 3. ★★ Незмінний клас із `copyWith` — `settings.dart`

Конструктор копіює теги в незмінний список, `copyWith` відрізняє «не передали» від «`null`» для
`proxy`, `==`/`hashCode` порівнюють теги поелементно.

```bash
dart test test/lesson_15_test.dart --name "exercise 3"
```

Підказки: список ініціалізаторів конструктора (`: tags = ...`); чому `copyWith` може передавати
`this.tags` у конструктор без зайвих проблем; `Object.hashAll`; функція порівняння списків.

### 4. ★★★ Спроєктуй API — `store.dart`

`Store<S>`: зберігає стан, `update` замінює його результатом функції й сповіщає слухачів лише
тоді, коли нове значення не `==` старому, `listen` повертає функцію відписки. Тест перевіряє
відписку під час сповіщення й одну функцію, підписану двічі.

```bash
dart test test/lesson_15_test.dart --name "exercise 4"
```

Підказки: ітерувати по копії списку слухачів; `List.remove` видаляє перше `==`-входження, а у двох
замикань-обгорток різна ідентичність; локальна функція всередині `listen`.

### 5. ★★★ Стан зі structural sharing — `todos.dart`

`Todo` і `TodoState` — незмінні значення. `addTodo`, `toggleTodo`, `clearDone` повертають новий
стан, перевикористовуючи незмінені `Todo`, а коли змін немає — **той самий** об'єкт стану.
Останній тест запускає їх через твій `Store` і рахує сповіщення.

```bash
dart test test/lesson_15_test.dart --name "exercise 5"
```

Підказки: `fold` для максимального id; `[for (final t in todos) t.id == id ? ... : t]`;
`TodoState` з `Iterable` копіює в `List.unmodifiable`; перевір «чи є що змінювати» до створення
нового стану.

## Далі

- [Variables: final and const](https://dart.dev/language/variables#final-and-const)
- [Constant constructors](https://dart.dev/language/constructors#constant-constructors)
- [`Object.==`](https://api.dart.dev/dart-core/Object/operator_equals.html) і
  [`Object.hashCode`](https://api.dart.dev/dart-core/Object/hashCode.html) — контракт
- [`UnmodifiableListView`](https://api.dart.dev/dart-collection/UnmodifiableListView-class.html)
- [What's new in Riverpod 3.0](https://riverpod.dev/docs/whats_new) — розділ «All
  updateShouldNotify now use ==»; докладно в уроці 26

Перед наступним уроком переконайся, що:

- [ ] відрізняєш поверхневу незмінність `final` від глибокої `const`;
- [ ] пишеш незмінний клас: `final`-поля, `const`-конструктор, захисні копії, `copyWith`;
- [ ] знаєш, чому `copyWith` обгортає nullable-параметр у функцію;
- [ ] пишеш `==` і `hashCode` за контрактом і знаєш, що ламається без `hashCode`;
- [ ] пояснюєш, чому Flutter і Riverpod порівнюють старий стан із новим, а не стежать за мутаціями,
      як Vue.
