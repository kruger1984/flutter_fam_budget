# 💰 Family Budget

A Flutter mobile app for managing a shared family budget. Family members join a common workspace, keep track of their accounts and record income, expenses and transfers in one place.

> 🚧 **Work in progress.** Accounts, categories and transactions are done. Budget analytics, savings goals and the learning section are on the way.

---

## 📱 Screenshots

| Sign in | Family | Home | Transactions |
|:---:|:---:|:---:|:---:|
| <img src="docs/1.png" width="200" alt="Sign in screen"> | <img src="docs/4.png" width="200" alt="Family selection screen"> | <img src="docs/2.png" width="200" alt="Home screen with accounts"> | <img src="docs/3.png" width="200" alt="Account transactions screen"> |

---

## ✨ Features

- **Authentication**: email/password and Google Sign-In (Sign in with Apple is also supported).
- **Families**: create a family, join one with an invite code, or switch between your families.
- **Accounts**: multiple accounts with their own currencies (UAH, USD, …) and live balances.
- **Categories**: a two-level tree of categories and subcategories with icons and colors.
- **Transactions**: record expenses, income and transfers between accounts, and edit them afterwards.
- **Subscriptions**: in-app purchases for premium access.
- **Localization**: Ukrainian by default, English supported.

### 🗺 Roadmap

- [ ] Budget and analytics
- [ ] Savings goals and planning
- [ ] Academy (financial literacy content)

---

## 🛠 Tech Stack

| Area | Packages |
|---|---|
| State management & DI | `flutter_riverpod`, `riverpod_annotation`, `riverpod_generator` |
| Routing | `go_router` |
| Networking | `dio`, `talker_dio_logger` |
| Models & JSON | `freezed`, `json_serializable` |
| Storage & cache | `shared_preferences`, `flutter_secure_storage`, file cache via `path_provider` |
| Auth | `google_sign_in`, `sign_in_with_apple` |
| Payments | `in_app_purchase` |
| Analytics & logging | `firebase_analytics`, `talker_flutter` |
| Localization | `slang`, `flutter_localizations` |
| UI | `heroicons`, `toastification` |
| Testing | `flutter_test`, `mocktail`, `http_mock_adapter` |

---

## 🏗 Architecture

The project follows a **Feature-First Architecture** with Riverpod. Each feature is isolated and contains its own models, repository, providers and widgets. See [ARCHITECTURE.md](ARCHITECTURE.md) for the full set of rules.

```text
lib/
├── core/        # Infrastructure: API client, cache, config, router, services
├── features/    # account, auth, category, family, goal, home, payment, transaction
│   └── <feature>/
│       ├── models/       # Freezed data classes
│       ├── repository/   # API calls and caching
│       ├── providers/    # Riverpod notifiers (state & business logic)
│       ├── widgets/      # Feature-specific UI
│       └── <feature>_screen.dart
├── shared/      # Reusable UI: themes and widgets
└── i18n/        # slang translation files
```

---

## 🚀 Getting Started

### Prerequisites

- Flutter SDK (Dart `^3.11.1`)
- A running instance of the Family Budget backend API
- Firebase project configuration for Android/iOS
- LCOV (optional, for HTML coverage reports)

### Install and run

```bash
git clone https://github.com/kruger1984/flutter_fam_budget.git
cd flutter_fam_budget
flutter pub get
dart run build_runner build -d
flutter run --dart-define=API_BASE_URL=https://api.yourdomain.com/api/
```

### Environment variables

Configuration is passed with `--dart-define`:

| Variable | Description |
|---|---|
| `API_BASE_URL` | Base URL of the backend API, including `api/` and the trailing slash |
| `DEV_AUTH_TOKEN` | Optional. A token for skipping sign-in during development |

In Android Studio / IntelliJ, add them under **Run → Edit Configurations… → Additional run args**.

---

## 🧑‍💻 Development

### Code generation

`freezed`, `json_serializable` and `riverpod_generator` need generated files:

```bash
dart run build_runner build -d   # once
dart run build_runner watch -d   # on every change
```

### Generating a new feature or service

```bash
dart run scripts/generate.dart feature <name>   # lib/features/<name>/...
dart run scripts/generate.dart service <name>   # lib/core/services/<name>_service.dart
```

### Localization

Translations live in `lib/i18n/` (`strings.i18n.json` is the Ukrainian base, `strings_en.i18n.json` is English). After editing them, regenerate the classes:

```bash
dart run slang
```

To add a new language:

```bash
dart run scripts/add_language.dart
```

### App icons

```bash
./scripts/generate_icons.sh
```

### Testing

```bash
flutter test

# With an HTML coverage report (coverage/html/index.html)
./scripts/test_generator.sh

# A single feature, without coverage
./scripts/test_generator.sh --target test/features/transaction/ --no-coverage
```

---

## 📄 License

This project is licensed under the MIT License. See [LICENSE.md](LICENSE.md) for details.
