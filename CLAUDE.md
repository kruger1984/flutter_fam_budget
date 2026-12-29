# Family Budget

Flutter app for a shared family budget: feature-first, Riverpod with code generation. The backend API is a separate project.

Architecture rules: @ARCHITECTURE.md

## Commands

- `dart run build_runner build -d`: run after changing any `@riverpod`, `@freezed` or JSON model
- `dart run slang`: run after editing `lib/i18n/*.i18n.json`
- `dart analyze lib test`
- `flutter test test/features/<feature>`: one feature; `flutter test`: everything
- `dart run scripts/generate.dart feature <name>`: scaffold a feature (see the `new-feature` skill)

## Conventions

- `*.g.dart` and `*.freezed.dart` are generated and gitignored. Never edit them; change the source and run the generator. A fresh clone does not compile until both generators have run.
- Do not run `dart format` on existing files: most of the code is not formatted with it, so it creates large unrelated diffs. Match the surrounding style.
- Provider names drop the `Notifier` suffix: `CategoryNotifier` is read through `categoryProvider`.
- Repositories cache per family. Every mutation must invalidate the matching cache key.
- User-facing text is Ukrainian first.
- Tests use `mocktail` and mirror the `lib/` structure. Test names are in Ukrainian.

A Stop hook (`.claude/hooks/check-dart.mjs`) runs the analyzer and the affected tests whenever Dart files have changed.
