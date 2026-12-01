# 06. Колекції

> **Після уроку ти зможеш:** обрати між `List`, `Set`, `Map` і `Iterable`; пояснити,
> чому `map` і `where` ліниві і коли потрібен `.toList()`; будувати колекції з `if`, `for`,
> spread і null-aware елементами всередині літерала; зробити колекцію незмінною трьома
> способами й пояснити різницю; користуватися `fold`, `expand`, `firstWhere`, `firstOrNull`,
> перебирати `Map` і сортувати з компаратором.
> **Треба знати:** урок 04 (nullable-типи), урок 05 (функції як значення, `sync*`).

## Навіщо це

У PHP є один «масив на всі випадки»: і список, і словник, і множина. У JS — `Array`,
`Object` як словник, і з ES6 — `Map` і `Set`. Методи масиву в JS (`map`, `filter`) одразу
створюють новий масив.

У Dart чотири основні типи, і різниця між ними важлива для типів і продуктивності:

- `List<E>` — упорядкований список із доступом за індексом;
- `Set<E>` — множина унікальних елементів;
- `Map<K, V>` — словник «ключ → значення»;
- `Iterable<E>` — «щось, що можна перебрати». `List` і `Set` — це `Iterable`, а
  результати `map`, `where`, `skip`, генераторів `sync*` — теж `Iterable`, але **ліниві**.

Останнє — головне джерело сюрпризів для тих, хто прийшов із JS: `list.map(...)` у Dart не
створює список і не викликає функцію, доки результат не почнуть перебирати.

## Літерали й основні операції

```dart
void main() {
  var list = [1, 2, 3];
  var set = {1, 2, 2, 3};
  var map = {'a': 1, 'b': 2};
  var empty = {};
  var emptySet = <String>{};
  print(list.runtimeType);
  print(set);
  print(set.runtimeType);
  print(map.runtimeType);
  print(empty.runtimeType);
  print(emptySet.runtimeType);
  print(list[0]);
  print(map['a']);
  print(map['zzz']);
  try {
    print(list[5]);
  } catch (e) {
    print(e);
  }
}
```

```text
List<int>
{1, 2, 3}
_Set<int>
_Map<String, int>
_Map<dynamic, dynamic>
_Set<String>
1
1
null
RangeError (length): Invalid value: Not in inclusive range 0..2: 5
```

- `{1, 2}` — множина, `{'a': 1}` — словник. Порожні `{}` — **словник**: порожню множину
  пишуть `<String>{}` або оголошують тип змінної.
- `_Set`, `_Map` — внутрішні реалізації. За замовчуванням `Set` і `Map` **зберігають порядок
  вставлення** (це `LinkedHashSet` і `LinkedHashMap`), як `Map` і `Set` у JS та масиви в PHP.
- `list[i]` за межами — `RangeError`, а не `undefined`, як у JS.
- `map[key]` для відсутнього ключа — `null`, тому тип `map[key]` — `V?` (урок 04).

> 🔁 **У JS/PHP/Vue:** `List` — `Array`, `Map` — `Map` (не `Object`), `Set` — `Set`. У PHP
> `[1, 2]` і `['a' => 1]` — один тип `array`; у Dart це різні типи, і функція, що приймає
> `Map<String, int>`, не прийме список.

Створення без літерала:

```dart
void main() {
  final grid = List.filled(2, <int>[]);
  grid[0].add(1);
  print(grid);
  final fresh = List.generate(2, (_) => <int>[]);
  fresh[0].add(1);
  print(fresh);
}
```

```text
[[1], [1]]
[[1], []]
```

`List.filled(n, value)` кладе в кожну комірку **той самий об'єкт**. Для змінних
елементів потрібен `List.generate`, який викликає функцію для кожної комірки. До речі,
`List.filled` створює список фіксованої довжини: `add` на ньому кине
`Unsupported operation: Cannot add to a fixed-length list` (якщо потрібен змінної довжини —
`List.filled(n, 0, growable: true)`).

> ⚠️ **Нюанс.** Виведення типу літерала бере спільний супертип елементів. Порожній вкладений список
> без контексту — `List<dynamic>`, і він «заражає» весь літерал:

```dart
var nested = [
  [1, 2],
  [],
];
print(nested.runtimeType);
```

```text
List<List<dynamic>>
```

Такий список не передаси у функцію, що чекає `List<List<int>>`. Пиши тип:
`<List<int>>[[1, 2], []]`.

## `Iterable` і лінивість

```dart
void main() {
  var calls = 0;
  final numbers = [1, 2, 3];
  final doubled = numbers.map((n) {
    calls++;
    return n * 2;
  });
  print('calls after map: $calls');
  print(doubled.first);
  print('calls after first: $calls');
  print(doubled.toList());
  print(doubled.toList());
  print('calls after two toList: $calls');
  numbers.add(4);
  print(doubled.toList());
  print(doubled.runtimeType);
}
```

```text
calls after map: 0
2
calls after first: 1
[2, 4, 6]
[2, 4, 6]
calls after two toList: 7
[2, 4, 6, 8]
MappedListIterable<int, int>
```

Що видно:

1. `map` нічого не обчислив: він повернув об'єкт-рецепт «візьми `numbers` і застосуй функцію».
2. `first` обчислив рівно один елемент.
3. Кожен перебір обчислює **заново**: два `toList()` — шість викликів. Кешу немає.
4. Рецепт посилається на вихідний список: після `numbers.add(4)` результат став довшим.

Чому так спроєктовано: ланцюжок `items.where(...).map(...).take(10)` не створює
проміжних списків і зупиняється, щойно набере 10 елементів. На великих даних це
швидше й економніше щодо пам'яті, а з нескінченними генераторами (урок 05) інакше взагалі не можна.

Коли потрібен `.toList()` (або `.toSet()`):

- результат перебирається **кілька разів** (або береться `length`, `[i]`), а функція дорога;
- функція з **побічними ефектами** — інакше вони виконаються під час кожного перебору (або жодного разу,
  якщо результат не перебрали);
- треба **зафіксувати** результат, доки вихідна колекція не змінилася;
- потрібен саме `List` — для індексу, `sort`, передачі у Flutter (`ListView(children: ...)`
  чекає `List<Widget>`).

```dart
final cached = numbers.map((n) => n * 2).toList();
numbers.add(5);
print(cached); // [2, 4, 6, 8] — знімок, а не рецепт
```

> ⚠️ **Нюанс.** `Iterable.length` для лінивого ланцюжка може означати повний перебір:
> `items.where(...).length` проходить усі елементи. `map` над `List` знає довжину джерела і
> функцію не викликає. Не покладайся ні на те, ні на інше в гарячому коді: збережи список.

> 🔁 **У JS/PHP/Vue:** `Array.prototype.map` у JS і `array_map` у PHP одразу будують новий
> масив. Найближче до Dart — ітераторні хелпери (`Iterator.prototype.map`) у новому JS і
> генератори в PHP. У Vue `computed` кешує результат, а лінивий `Iterable` — ні.

## Поширені методи

```dart
void main() {
  final prices = [120, 45, 300, 80];
  print(prices.where((p) => p > 100).toList());
  print(prices.map((p) => p / 100).toList());
  final total = prices.fold(0, (sum, p) => sum + p);
  print(total);
  print(prices.reduce((a, b) => a > b ? a : b));
  try {
    <int>[].reduce((a, b) => a + b);
  } catch (e) {
    print(e);
  }
  print(<int>[].fold<int>(0, (a, b) => a + b));
  print([[1, 2], [3], []].expand((xs) => xs).toList());
  print(['a b', 'c'].expand((s) => s.split(' ')).toList());
  print(prices.firstWhere((p) => p > 100));
  try {
    prices.firstWhere((p) => p > 1000);
  } catch (e) {
    print(e);
  }
  print(prices.firstWhere((p) => p > 1000, orElse: () => -1));
  print(prices.where((p) => p > 1000).firstOrNull);
  print(<int>[].firstOrNull);
  print(prices.any((p) => p > 200));
  print(prices.every((p) => p > 10));
  print([1, null, 2].nonNulls.toList());
  print(<Object>[1, 'a', 2.5, 'b'].whereType<String>().toList());
  print(prices.take(2).toList());
  print(prices.skip(3).toList());
  print(prices.join(', '));
  print(['x', 'y'].indexed.toList());
}
```

```text
[120, 300]
[1.2, 0.45, 3.0, 0.8]
545
300
Bad state: No element
0
[1, 2, 3]
[a, b, c]
120
Bad state: No element
-1
null
null
true
true
[1, 2]
[a, b]
[120, 45]
[80]
120, 45, 300, 80
[(0, x), (1, y)]
```

| Метод | Що робить | Порожньо |
|-------|------------|-------|
| `where(test)` | лінивий фільтр (`filter` у JS) | порожній `Iterable` |
| `map(f)` | ліниве перетворення | порожній `Iterable` |
| `expand(f)` | кожен елемент — у 0..n елементів (`flatMap` у JS) | порожній `Iterable` |
| `fold(init, f)` | згортка з початковим значенням (`reduce` з аргументом у JS) | `init` |
| `reduce(f)` | згортка без початкового значення | `StateError` |
| `first`, `last`, `single` | елемент | `StateError` |
| `firstWhere(test)` | перший відповідний | `StateError` або `orElse` |
| `firstOrNull`, `lastOrNull` | елемент або `null` | `null` |
| `any`, `every`, `contains` | перевірки | `false`, `true`, `false` |
| `nonNulls` | без `null`, тип `Iterable<T>` з `Iterable<T?>` | — |
| `whereType<T>()` | лише елементи типу `T` | — |
| `take`, `skip`, `takeWhile`, `skipWhile` | частини, ліниво | — |
| `indexed` | пари (індекс, елемент) | — |

- `firstOrNull`, `nonNulls`, `indexed` є в `dart:core` з Dart 3.0. У старому коді замість них
  пишуть `firstWhere(..., orElse: () => null)` (що не компілюється для non-nullable `T`) або
  підключають `package:collection`.
- `indexed` повертає **записи** `(int, T)` — урок 14.
- `reduce` і `first` на порожній колекції кидають виняток; там, де колекція може бути
  порожньою, використовуй `fold` і `firstOrNull`.

> ⚠️ **Нюанс.** Виведення типу у `fold` залежить від контексту. Усередині `print(...)` (контекст —
> `Object?`) `prices.fold(0, (sum, p) => sum + p)` не компілюється:
> `The operator '+' can't be unconditionally invoked because the receiver can be 'null'`.
> Тип результату виводиться з контексту як `Object?`, і `sum` стає `Object?`. Допомагає
> змінна (`final total = prices.fold(0, ...)`) або явний тип: `fold<int>(0, ...)`.

## `if`, `for` і spread усередині літерала

```dart
void main() {
  final isAdmin = true;
  String? nickname;
  final tags = ['dart', 'flutter'];
  final menu = [
    'Home',
    if (isAdmin) 'Admin' else 'Profile',
    for (final tag in tags) '#$tag',
    ...['Help', 'About'],
    ?nickname,
  ];
  print(menu);
}
```

```text
[Home, Admin, #dart, #flutter, Help, About]
```

- **collection if** — елемент (або `else`-елемент) за умовою;
- **collection for** — елементи з циклу;
- **spread** `...` і `...?` — усі елементи іншої колекції (урок 03);
- **null-aware елемент** `?x` — `x`, якщо він не `null` (з Dart 3.8; старий код пише
  `if (x != null) x`).

Усе це працює в `List`, `Set` і `Map` і вкладається одне в одне. Для `Map` null-aware
бувають і ключі, і значення:

```dart
void main() {
  final tags = ['dart', 'flutter'];
  int? page = 2;
  String? search;
  final query = {
    'page': ?page?.toString(),
    'q': ?search,
    ?search: 'raw',
    for (final (i, tag) in tags.indexed) 'tag$i': tag,
  };
  print(query);
}
```

```text
{page: 2, tag0: dart, tag1: flutter}
```

`'q': ?search` пропускає пару, якщо значення `null`; `?search: 'raw'` — якщо `null` ключ.

Навіщо це, якщо є `add` у циклі: літерал — **вираз**. Його можна передати одразу в
аргумент, присвоїти `final`-змінній, зробити `const` (якщо елементи константи). У Flutter
так будують списки дочірніх віджетів (фрагмент Flutter-коду, віджети тут умовні):

```dart
Column(children: [
  const Header(),
  if (user != null) UserCard(user),
  for (final item in items) ItemTile(item),
]);
```

> 🔁 **У JS/PHP/Vue:** у шаблоні Vue це `v-if` і `v-for`; у JS — `[a, ...(cond ? [b] : []),
> ...items.map(f)]`. У Dart те саме пишеться просто в літералі, без проміжних масивів.

## Незмінні колекції

Три різні механізми:

```dart
import 'dart:collection';

void main() {
  const a = [1, 2];
  final b = List<int>.unmodifiable([1, 2]);
  final source = [1, 2];
  final view = UnmodifiableListView(source);
  for (final list in [a, b, view]) {
    try {
      list.add(3);
    } catch (e) {
      print('${list.runtimeType}: $e');
    }
  }
  source.add(3);
  print(view);
  print(b);
}
```

```text
List<int>: Unsupported operation: Cannot add to an unmodifiable list
List<int>: Unsupported operation: Cannot add to an unmodifiable list
UnmodifiableListView<int>: Unsupported operation: Cannot add to an unmodifiable list
[1, 2, 3]
[1, 2]
```

| Спосіб | Коли створюється | Копія? | Бачить зміни джерела? |
|--------|-----------------|--------|-----------------------------|
| `const [...]` | під час компіляції | — | — (джерела немає) |
| `List.unmodifiable(xs)` | під час роботи | так, копія | ні |
| `UnmodifiableListView(xs)` | під час роботи | ні, обгортка | так |

- `const` — для даних, відомих заздалегідь; канонізується (урок 02).
- `List.unmodifiable` — знімок: код, що викликає, отримує копію, яку ніхто не змінить.
- `UnmodifiableListView` (і `UnmodifiableMapView`, `UnmodifiableSetView` з
  `dart:collection`) — вікно «лише для читання» на чужу колекцію. Класу воно дає змогу
  віддати назовні свій стан без копіювання, залишивши зміну лише своїм методам
  (вправа 5).

У всіх трьох випадках тип — звичайний `List<int>`, у якого є `add`. Помилка — **під час
роботи**. Система типів Dart не розрізняє змінні й незмінні списки, на відміну від
`ReadonlyArray` у TypeScript. Якщо хочеш, щоб компілятор не дав викликати `add`, віддавай
`Iterable<T>`: у нього немає методів зміни.

> ⚠️ **Нюанс.** `List.unmodifiable([1, 2])` без зазначення типу — це `List<dynamic>`:
> параметр фабрики — `Iterable` без типу елементів, і вивести `E` нема з чого. Пиши
> `List<int>.unmodifiable(...)` або присвоюй у змінну з типом.

`final` до незмінності вмісту стосунку не має: `final items = [1]; items.add(2);`
працює.

## Рівність колекцій — це тотожність

```dart
void main() {
  print([1, 2] == [1, 2]);
  print({1, 2} == {1, 2});
  print({'a': 1} == {'a': 1});
  print(const [1, 2] == const [1, 2]);
  final seen = {
    [1, 2],
    [1, 2],
  };
  print(seen.length);
  final map = {[1]: 'list key'};
  print(map[[1]]);
}
```

```text
false
false
false
true
2
null
```

`==` у `List`, `Set` і `Map` — це `identical`: рівний лише той самий об'єкт. Константи
рівні, бо канонізовані в один об'єкт. Звідси:

- множина списків не прибирає дублікати за вмістом;
- список як ключ `Map` знайдеться лише тим самим об'єктом;
- порівнювати вміст треба явно: циклом, `listEquals`/`mapEquals` з
  `package:flutter/foundation.dart` у Flutter або `ListEquality` з `package:collection`.

Чому так: глибоке порівняння коштує O(n) і рекурсивне, а `==` викликається часто й неявно (у
`Set`, ключах `Map`, `contains`). Крім того, змінний об'єкт із рівністю за вмістом як
ключ `Map` зламав би словник під час зміни. Як зробити рівність за значенням для своїх класів
— урок 15.

> 🔁 **У JS/PHP/Vue:** у JS `[1] === [1]` теж `false`. У PHP `[1, 2] == [1, 2]` — `true`
> (масиви порівнюються за вмістом). Якщо ти з PHP, це головна відмінність цього уроку.

## `Map`: перебір і зміна

```dart
void main() {
  final stock = {'apple': 3, 'pear': 0};
  stock['plum'] = 7;
  stock.update('apple', (n) => n + 1);
  stock.update('kiwi', (n) => n + 1, ifAbsent: () => 1);
  stock.putIfAbsent('pear', () => 100);
  print(stock);
  for (final entry in stock.entries) {
    print('${entry.key}: ${entry.value}');
  }
  for (final MapEntry(:key, :value) in stock.entries) {
    if (value == 0) print('out of stock: $key');
  }
  print(stock.containsKey('pear'));
  final filtered = Map.fromEntries(stock.entries.where((e) => e.value > 0));
  print(filtered);
  stock.removeWhere((k, v) => v == 0);
  print(stock);
}
```

```text
{apple: 4, pear: 0, plum: 7, kiwi: 1}
apple: 4
pear: 0
plum: 7
kiwi: 1
out of stock: pear
true
{apple: 4, plum: 7, kiwi: 1}
{apple: 4, plum: 7, kiwi: 1}
```

- `Map` сам по собі не `Iterable`: `for (final x in map)` не компілюється
  (`The type 'Map<String, int>' used in the 'for' loop must implement 'Iterable'`). Перебирають
  `map.entries` (пари `MapEntry`), `map.keys` або `map.values`.
- `for (final MapEntry(:key, :value) in ...)` — деструктуризація патерном (урок 14).
- `update(key, f, ifAbsent:)` — змінити значення або вставити; `putIfAbsent` — вставити,
  лише якщо ключа немає.
- `containsKey` відрізняє «ключа немає» від «значення `null`» у `Map<K, V?>`.
- `Map.fromEntries(...)` збирає словник із пар; `map.map((k, v) => MapEntry(...))` —
  перетворює.
- Видаляти під час перебору не можна (`Concurrent modification during iteration`). Для видалення
  за умовою — `removeWhere`.

Лічильник — частий прийом:

```dart
final counts = <String, int>{};
for (final w in ['a', 'b', 'a']) {
  counts[w] = (counts[w] ?? 0) + 1;
}
print(counts); // {a: 2, b: 1}
```

## `Set`

Швидка перевірка «чи є елемент» (`contains` — O(1) у середньому, у `List` — O(n)) і операції
над множинами:

```dart
final sets = {1, 2, 3};
print(sets.union({3, 4}));         // {1, 2, 3, 4}
print(sets.intersection({2, 3, 9})); // {2, 3}
print(sets.difference({1}));       // {2, 3}
```

Якщо в коді є `list.contains(x)` усередині циклу за іншим списком — це O(n·m); `toSet()`
перед циклом перетворює його на O(n + m).

## Сортування

`sort` сортує **на місці** й повертає `void`. Без аргументу — за `compareTo` (для рядків —
за code units, великі літери раніше за малі):

```dart
void main() {
  final names = ['bob', 'Ann', 'carl', 'ann'];
  names.sort();
  print(names);
  names.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  print(names);
  final numbers = [3, 1, 2];
  numbers.sort((a, b) => b - a);
  print(numbers);
  final people = [('Ann', 30), ('Bob', 25), ('Carl', 30), ('Dan', 25)];
  people.sort((a, b) {
    final byAge = b.$2.compareTo(a.$2);
    if (byAge != 0) return byAge;
    return a.$1.compareTo(b.$1);
  });
  print(people);
  final original = [3, 1, 2];
  final sorted = [...original]..sort();
  print('$original $sorted');
}
```

```text
[Ann, ann, bob, carl]
[Ann, ann, bob, carl]
[3, 2, 1]
[(Ann, 30), (Carl, 30), (Bob, 25), (Dan, 25)]
[3, 1, 2] [1, 2, 3]
```

- **Компаратор** `(a, b) => int`: від'ємне — `a` раніше, додатне — `b` раніше, 0 —
  рівні. Як у JS, лише результат мусить бути `int`.
- Кілька ключів: порівняти за першим, у разі рівності — за другим.
- `b - a` для спадання працює для невеликих `int`, але для `double` поверне `double` (не
  компілюється), а для величезних `int` може переповнитися. Надійніше `b.compareTo(a)`.
- Щоб не змінювати вихідний список — відсортувати копію: `[...xs]..sort()` або
  `xs.toList()..sort()`. У `dart:core` немає `sorted()`; він є в `package:collection`.
- Документація `List.sort` не гарантує **стабільності** (порядок рівних елементів може
  змінитися). Якщо порядок рівних важливий — додай останній ключ порівняння (індекс, ім'я) або
  використай `mergeSort` з `package:collection`.

## Як це влаштовано всередині

- **`List`** з літерала — масив, що росте (`_GrowableList`): неперервний блок пам'яті із запасом,
  `add` у кінець — амортизовано O(1), вставлення на початок — O(n). `List.filled` без `growable`
  — масив фіксованої довжини, у нього немає запасу.
- **`LinkedHashMap`/`LinkedHashSet`** — геш-таблиця плюс порядок вставлення. Ключі мають
  правильно реалізувати `==` і `hashCode`; для своїх класів — урок 15.
- **Ліниві `Iterable`** — об'єкти-обгортки (`MappedListIterable`, `WhereIterable`), які
  зберігають джерело й функцію. Перебір створює ітератор, і він викликає функцію на кожному
  `moveNext`. Кешу немає — тому повторний перебір повторює роботу.
- **Незмінність** перевіряється під час роботи: у незмінного списку `add` реалізовано як
  `throw UnsupportedError(...)`. Статичний тип той самий `List<E>`.
- **Літерали з `if`/`for`** компілюються у створення списку й послідовність `add` — це
  не повільніше за ручний цикл, але читається як вираз.
- **Коваріантність**: `List<int>` можна присвоїти `List<num>`, і запис `double` туди
  перевіряється під час роботи (урок 02).

## Типові помилки

**`map` без `toList()` з побічним ефектом.**

```dart
users.map((u) => sendEmail(u)); // нічого не надішле: результат не перебрано
```

Для дій над кожним елементом — `for`-цикл (або `forEach`).

**Лінивий `Iterable` у полі або значенні, що повертається.** Джерело змінилося — результат
змінився; дорога функція викликається під час кожного звернення. Зберігай `toList()`.

**`firstWhere` без `orElse` на даних, де збігу може не бути.** `Bad state: No element`.
Використовуй `where(...).firstOrNull`.

**`reduce` на можливо порожній колекції.** Використовуй `fold` з початковим значенням.

**Порівняння списків через `==`.** Завжди `false` для різних об'єктів. Порівнюй вміст.

**`List.filled(n, [])`.** Та сама вкладена колекція в усіх комірках. `List.generate`.

**`{}` як порожня множина.** Це `Map`. Пиши `<T>{}`.

**Зміна колекції під час перебору.** `ConcurrentModificationError`. Використовуй
`removeWhere`, `retainWhere` або перебирай копію.

**Віддати назовні внутрішній список.** `List<Item> get items => _items;` — будь-хто може
зробити `items.clear()`. Віддавай `UnmodifiableListView(_items)`, копію або `Iterable`.

## Контрольні запитання

1. Чим `Iterable` відрізняється від `List`? Чому `map` повертає `Iterable`, а не `List`?
2. Скільки разів викличеться функція і що надрукується?

   ```dart
   var n = 0;
   final squares = [1, 2, 3].map((x) { n++; return x * x; });
   print(squares.last);
   print(squares.toList());
   print(n);
   ```

3. Назви три ситуації, коли результат `where`/`map` треба зберегти через `toList()`.
4. Чому `users.map(sendEmail);` нічого не робить? Як виправити?
5. Чим `firstWhere(test)` відрізняється від `where(test).firstOrNull`? Коли що обрати?
6. Що надрукує код?

   ```dart
   final a = [1, 2];
   final b = [1, 2];
   print(a == b);
   print({a, b}.length);
   print(const [1, 2] == const [1, 2]);
   ```

7. Чим відрізняються `const [1, 2]`, `List.unmodifiable(xs)` і `UnmodifiableListView(xs)`? Що
   з них побачить подальшу зміну `xs`?
8. Клас зберігає `List<Task> _tasks` і хоче віддати задачі назовні так, щоб їх не можна було
   змінити. Запропонуй три варіанти та їхню ціну.
9. Перепиши через літерал з `if`/`for`/`?`:

   ```dart
   final args = <String>[];
   args.add('run');
   if (verbose) args.add('-v');
   for (final f in files) {
     args.add(f);
   }
   if (output != null) args.add(output);
   ```

10. Чому `prices.fold(0, (s, p) => s + p)` не компілюється всередині `print(...)`, але
    компілюється у `final total = ...`?
11. Як перебрати `Map` з ключами й значеннями? Чому `for (final x in map)` не
    компілюється?
12. Напиши компаратор, який сортує людей за віком (спадання), а за однакового віку —
    за іменем. Чому `b.age - a.age` гірше, ніж `b.age.compareTo(a.age)`?
13. Який тип у `var x = {};`? Як оголосити порожню множину рядків?

## Вправи

Файли — в `exercises/lib/lesson_06/`, тести — `exercises/test/lesson_06_test.dart`.

### Вправа 1 ★ — передбач

Файл `predictions.dart`: лінивість `map`, рівність, `List.filled`, тип `{}` і
`List.unmodifiable`.

```bash
dart test test/lesson_06_test.dart --name "exercise 1"
```

Підказки: розділи «`Iterable` і лінивість», «Рівність колекцій», «Незмінні колекції».
Для першого запитання уважно порахуй кожен рядок, включно з `length`.

### Вправа 2 ★ — частота слів

Файл `words.dart`: `wordFrequencies(text)` і `topWords(frequencies, n)`.

```bash
dart test test/lesson_06_test.dart --name "exercise 2"
```

Підказки: `RegExp(...).allMatches` знайде всі слова; лічильник у `Map` — розділ «`Map`».
Для `topWords` відсортуй копію `entries` компаратором із двома ключами й візьми перші `n`.

### Вправа 3 ★★ — замовлення

Файл `orders.dart`: `totalsByCustomer`, `customersByTotal`, `largestOrder` над
`Iterable<Order>`.

```bash
dart test test/lesson_06_test.dart --name "exercise 3"
```

Підказки: `update` з `ifAbsent`. `largestOrder` на порожньому вході — `null`: `reduce` не
підійде як є. Останній тест передає генератор, який можна осмислено перебрати лише один
раз: не перебирай вхід двічі.

### Вправа 4 ★★ — рядок запиту

Файл `query.dart`, `buildQuery({search, page, tags, archived})`. Збери частини одним літералом
списку з `if` і `for`.

```bash
dart test test/lesson_06_test.dart --name "exercise 4"
```

Підказки: розділ «`if`, `for` і spread усередині літерала». `Uri.encodeQueryComponent`
кодує пробіл як `+`.

### Вправа 5 ★★★ — склад (проєктування)

Файл `inventory.dart`, клас `Inventory`. Проєктне рішення: стан складу змінюють лише
його методи, а назовні він віддається двома способами — живим представленням лише для читання
(`stock`) і свіжою копією (`itemsByName`). Подумай, що з `dart:collection` дає перше, і
чому друге не може бути тим самим.

```bash
dart test test/lesson_06_test.dart --name "exercise 5"
```

Підказки: внутрішнє поле — приватний `Map<String, int>`. `UnmodifiableMapView`. Перевірка
«чи вистачає» — до зміни, щоб у разі помилки нічого не змінилося. Недодатна
кількість — помилка програміста (`assert`).

## Далі

- [Collections](https://dart.dev/language/collections)
- [Iterable collections tutorial](https://dart.dev/libraries/collections/iterables)
- [`Iterable` API](https://api.dart.dev/dart-core/Iterable-class.html)
- [`dart:collection`](https://api.dart.dev/dart-collection/dart-collection-library.html)

Перед наступним уроком перевір, що ти:

- [ ] пам'ятаєш, що `map`/`where` ліниві, і знаєш, коли викликати `toList()`;
- [ ] будуєш колекції літералом з `if`, `for`, `...` і `?`;
- [ ] розрізняєш `const`, `List.unmodifiable` і `UnmodifiableListView`;
- [ ] не порівнюєш колекції через `==`;
- [ ] перебираєш `Map` через `entries` і сортуєш компаратором із кількома ключами.
