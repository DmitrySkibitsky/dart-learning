# How the course is written

The rules every lesson follows, so that the course reads as one. The learner's guide is
`README.md`; this file is for whoever writes or extends a lesson.

## The learner

Builds Vue + PHP applications on their own; knows Dart's basic types, arithmetic and OOP only on
the surface. Wants to understand *why* the language and Flutter work as they do, not to copy
code. Compare with JavaScript/TypeScript, PHP and Vue wherever it helps; never assume knowledge
of Java or Kotlin.

## Languages

- Lesson prose, control questions and answers: **Ukrainian**, natural technical Ukrainian as
  Ukrainian developers write it, not a calque of Russian. Never Russian.
- Code, identifiers, code comments and test names: **English**.
- Technical terms stay in English where Ukrainian developers use them (`Future`, `Stream`,
  `widget`, `null safety`), with a Ukrainian explanation the first time.

## Files of lesson NN

| File | Contents |
|------|----------|
| `course/NN-<slug>.md` | the lesson (slug from the table in `README.md`) |
| `answers/NN.md` | an answer to every control question, numbered as in the lesson |
| `exercises/lib/lesson_NN/<name>.dart` | stubs the learner fills in (Dart lessons 01–21) |
| `exercises/test/lesson_NN_test.dart` | the tests of all the lesson's exercises |
| `solutions/exercises/lib/lesson_NN/<name>.dart` | the reference solution, same path as the stub |
| `flutter_exercises/...`, `solutions/flutter_exercises/...` | the same for Flutter lessons 22–31 |

A stub keeps the full signature and doc comment of what to write; its body is
`throw UnimplementedError('lesson NN, exercise K');`. Types, classes and enums the learner must
design are described in the doc comment and in the lesson; the stub declares as much as the
test needs to compile (the test must compile against the stub, and fail).

## Lesson outline

```markdown
# NN. <Title>

> **Після уроку ти зможеш:** 3–5 concrete abilities.
> **Треба знати:** previous lessons it builds on.

## Навіщо це
Why the topic matters; how the learner solves it in JS/TS, PHP or Vue, and what is different.

## <Theory sections>
Each concept: a short explanation, a runnable example, then what happens under the hood.
Nuances as quotes:

> ⚠️ **Нюанс.** ...

Comparisons as:

> 🔁 **У JS/PHP/Vue:** ...

## Як це влаштовано всередині
The model behind the rules (the runtime, the compiler, the type system), enough to predict
behaviour in a case the lesson did not show.

## Типові помилки
Each: the wrong code, what happens (exact analyzer or runtime message where it helps), the fix.

## Контрольні запитання
10–15 numbered questions. Mix: explain why; predict the output of a snippet; find the bug;
choose between two designs. Answers in `answers/NN.md`.

## Вправи
3–6 exercises, ★ to ★★★. For each: what to write, the file, the command
(`dart test test/lesson_NN_test.dart --name "<group>"`), and hints that point to the theory
without giving the code. At least one exercise asks to predict behaviour (the learner fills in
an expected value: an order of prints, a type, a result) and one asks to design an API.

## Далі
2–4 links to the official docs (only https://dart.dev, https://api.dart.dev,
https://docs.flutter.dev, https://api.flutter.dev, https://riverpod.dev), and a checklist of
what to be sure of before the next lesson.
```

## Content rules

- Correct for Dart 3.14 and Flutter 3.50: records, patterns, class modifiers, sealed classes,
  extension types, null-aware elements, dot shorthands where available. When a feature is
  recent, say since which Dart version, and that older tutorials miss it.
- Every claim about behaviour is checked by running code (`dart run` in a scratch file, or a
  test). A lesson never contains output it has not seen.
- Every snippet compiles unless it shows an error on purpose; then say so and quote the error.
- Explain the *why*: the design reason (soundness, performance, AOT compilation, hot reload),
  not only the rule.
- Depth: a lesson is long enough to cover its nuances (typically 600–1200 lines of Markdown).
  No filler, no motivational text.
- Tests: `package:test` (Dart) or `flutter_test`; `group('exercise K: <name>')` per exercise,
  several cases each including edge cases; failure messages that say what was expected.
  `tool/check_solutions.sh NN` must pass, and the tests must fail against the stubs.
