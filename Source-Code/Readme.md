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

## Configured Dependencies

Aligned for **Dart `>=3.12.0 <4.0.0`** and **Flutter `>=3.44.0`** with zero known version conflicts:

| Category | Packages | Version | Conflict-Resolution / Setup Notes |
| --- | --- | --- | --- |
| Firebase | `firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_storage`, `firebase_messaging` | `^5.3.0`, `^7.2.0`, `^7.3.0`, `^14.2.0`, `^17.2.0` | Aligned to FlutterFire BoM `5.3.0` (Android BoM `35.3.0`, Web SDK `13.4.0`); `minSdk = 23` in `android/app/build.gradle`. |
| State management | `provider` | `^6.1.5+1` | Wired in `lib/app/app.dart` via `MultiProvider`. |
| Navigation | `go_router` | `^18.2.1` | Wired in `lib/core/routing/app_router.dart` using `StatefulShellRoute.indexedStack` for Android & Web URL sync. |
| Form validation | `flutter_form_builder`, `form_builder_validators` | `^11.0.0`, `^11.3.0` | `FormBuilderLocalizations.delegate` registered in `MaterialApp.router`. |
| Date & data selection | `intl`, `table_calendar`, `file_picker` | `^0.20.3`, `^3.3.0`, `^13.6.3` | `intl: ^0.20.3` satisfies both `table_calendar` (`>=0.20.3 <0.21.0`) and `form_builder_validators` (`>=0.20.0 <0.21.0`). |
| Notifications | `flutter_local_notifications`, `timezone`, `flutter_timezone` | `^22.3.3`, `^0.11.2`, `^5.1.1` | Android Java 11 + `coreLibraryDesugaringEnabled = true` + `desugar_jdk_libs:2.1.5`; uses v22 named `settings:` and `flutter_timezone` v5 `.identifier`. |
| Charts | `fl_chart` | `^1.3.2` | Used in `ProgressChartCard` on the Home dashboard. |
| Persistence | `shared_preferences` | `^2.5.3` | Backs `SharedPreferencesStorageService` (`SharedPreferencesAsync`). |

### Enabling Firebase

1. Install the FlutterFire CLI and run `flutterfire configure` inside `Source-Code/`.
2. Uncomment `id "com.google.gms.google-services"` in `android/app/build.gradle`.
3. Pass `DefaultFirebaseOptions.currentPlatform` to `dependencies.firebaseService.initialize(options: ...)` in `lib/main.dart`.

## Verification & Run Commands

Run all commands from inside `Source-Code/` once the Flutter SDK (`>=3.44.0`) is installed and on `PATH`:

```powershell
# Generate missing Android Gradle wrapper files and platform launch assets
flutter create --platforms=android,web --org com.mentorio --project-name mentorio .

# Resolve and verify dependencies
flutter pub get
flutter pub outdated

# Static analysis & tests
flutter analyze
flutter test

# Build verification
flutter build web --release
flutter build apk --release
```
