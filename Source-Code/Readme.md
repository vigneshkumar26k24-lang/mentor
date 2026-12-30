# Mentorio

Mentorio is a cross-platform mentorship application built with **Flutter**, **Dart**, and **Material 3**, targeting **Android** and **Web**.

## Architecture

This project follows a **feature-first Clean Architecture** layout (`data` → `domain` ← `presentation`) with a lightweight `InheritedWidget` dependency scope (`AppDependenciesScope`) and zero heavy third-party state/routing dependencies:

```text
Source-Code/
├── android/                  # Android platform project (com.mentorio.app)
├── web/                      # Web platform entry, manifest, and SVG favicon
├── assets/
│   ├── images/               # Bundled app images
│   └── icons/                # Bundled app icons
├── lib/
│   ├── main.dart             # App bootstrap, preference restore, error zone
│   ├── app/
│   │   ├── app.dart          # Root MaterialApp (Material 3, light/dark, l10n)
│   │   ├── app_dependencies.dart # Composition root & DI scope
│   │   └── app_shell_page.dart   # Responsive multi-tab app shell
│   ├── core/
│   │   ├── config/           # Environment config & shared constants
│   │   ├── errors/           # Sealed Failure hierarchy & Result<T>
│   │   ├── routing/          # Central route names & onGenerateRoute router
│   │   ├── services/         # LoggerService & StorageService abstractions
│   │   ├── theme/            # Material 3 colors, spacing, typography, themes
│   │   └── utils/            # Date formatter, responsive helpers, validators
│   ├── shared/
│   │   └── widgets/          # Reusable UI primitives & adaptive layout shell
│   └── features/
│       ├── home/             # Dashboard overview & quick actions
│       ├── mentors/          # Domain, data, and UI for mentor discovery
│       ├── sessions/         # Domain, data, and UI for mentorship sessions
│       ├── profile/          # User profile entity and screen
│       └── settings/         # ThemeMode controller and settings screen
└── test/                     # Unit and widget tests
```

## Key Features (Phase 1 Foundation)

- **Material 3 Design System**: Complete light & dark themes with Indigo/Teal brand tokens, typography scale, spacing/radius tokens, and a `ThemeMode` toggle backed by a replaceable storage abstraction.
- **Responsive Android & Web Shell**: Adaptive `NavigationBar` on mobile (`< 600px`), compact `NavigationRail` on tablet (`600–1023px`), and extended `NavigationRail` with brand mark on desktop/Web (`>= 1024px`).
- **Clean Architecture Boundaries**: Repositories return typed `Result<T>` (`Success` / `ErrorResult`) wrapping domain `Failure` objects. Swap in-memory data sources and storage for REST/GraphQL and `shared_preferences` without changing UI widgets.
- **Reusable Widgets**: `AppButton`, `AppCard`, `AppAvatar`, `AppSearchBar`, `AppSectionHeader`, `AppStatusBadge`, `AsyncStateView`, `EmptyStateView`, `ResponsiveContentContainer`, `ResponsiveLayout`, and `AppScaffoldShell`.
- **Strict Analyzer & Lints**: Configured in `analysis_options.yaml` with `strict-casts`, `strict-inference`, and `strict-raw-types`.

## Verification & Run Commands

Run all commands from inside `Source-Code/` once the Flutter SDK is installed and on `PATH`:

```powershell
# Generate missing Android Gradle wrapper files and platform launch assets
flutter create --platforms=android,web --org com.mentorio --project-name mentorio .

# Install dependencies
flutter pub get

# Static analysis & tests
flutter analyze
flutter test

# Run on Web or Android
flutter run -d chrome
flutter run

# Release builds
flutter build web --release
flutter build apk --release
```
