---
name: new-feature
description: Create a new feature module in lib/features (model, repository, Riverpod notifier, screen, route, tests) following this project's conventions. Use when the user asks to add a new feature, domain entity or CRUD section to the app.
argument-hint: <feature_name>
---

# New feature

Use `lib/features/category/` and `test/features/category/` as the reference implementation. Read them before writing code.

1. **Scaffold**: `dart run scripts/generate.dart feature <name>` (snake_case; `--plain` for a model without Freezed). Existing files are skipped. The stubs insert the name as is, so for multi-word names rename identifiers such as `goal_itemRepository` to `goalItemRepository`.
2. **Model** (`models/`): Freezed + `fromJson`. JSON keys are converted to snake_case globally in `build.yaml`, so do not add `@JsonKey` just for that. If the API format is unknown, ask the user; do not invent fields.
3. **Repository** (`repository/`): takes `ApiClient`, `Talker`, `AppCache`. The payload is in `response['data']`. Log failures with `_talker.error(message, e, st)` and rethrow. Scope cached lists to the family (`family_$familyId`) and remove that cache entry after every create, update and delete.
4. **Notifier** (`providers/`): `@riverpod` class; `build()` loads the data. Mutations keep `previousState`, restore it on error and rethrow so the UI can show a toast.
5. **UI**: the screen and `widgets/` only watch state and call notifier methods. Add the route in `lib/core/router/router_pod.dart`.
6. **Generate code**: `dart run build_runner build -d`.
7. **Tests** in `test/features/<name>/`: a repository test (request, parsing, cache read, cache invalidation) and a notifier test (load, each mutation, rollback on error), using `mocktail`.
8. **Verify**: run `dart analyze lib test` and `flutter test test/features/<name>` in parallel.
