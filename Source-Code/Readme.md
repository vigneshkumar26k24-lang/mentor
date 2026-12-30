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
- **Separate User & Admin Login Experiences**: `/sign-in` presents distinct User (`/login`) and Administrator (`/admin-login`) flows backed by Firebase Authentication email/password. Both include email/password validation, show/hide password toggles, and inline error messages. Admin sign-in verifies server-side claims or the Firestore user role before granting the Admin Portal; `/register` creates normal user accounts only.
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

### Enabling Firebase (Android & Web)

Mentorio includes full wiring for **Firebase Authentication**, **Cloud Firestore**, **Firebase Storage**, and **Firebase Cloud Messaging (FCM)** (`lib/core/services/firebase/`), plus Firestore repositories (`MentorFirestoreRepository`, `SessionFirestoreRepository`), `firebase.json`, `firestore.rules`, `storage.rules`, Android Google Services auto-activation, and `web/firebase-messaging-sw.js`.

1. **Generate credentials** inside `Source-Code/`:
   ```powershell
   dart pub global activate flutterfire_cli
   flutterfire configure --platforms=android,web
   ```
   This creates `android/app/google-services.json` (auto-detected by `android/app/build.gradle`) and populates `lib/firebase_options.dart`.
   *(Alternatively, supply `--dart-define=FIREBASE_API_KEY=...` values listed in `lib/firebase_options.dart`.)*
2. **Enable products in Firebase Console**:
   - **Authentication**: enable Email/Password provider.
   - **Admin access**: grant administrator privileges with a Firebase Auth custom
     claim (`admin: true` or `role: 'admin'`) via the Admin SDK, or set
     `role: 'admin'` on the trusted `users/{uid}` Firestore document. Admin
     accounts cannot self-register; `firestore.rules` prevents users from
     elevating their own role.
   - **Cloud Firestore**: create a database and deploy `firestore.rules`.
   - **Storage**: create a default bucket and deploy `storage.rules`.
   - **Cloud Messaging (Web)**: generate a Web Push certificate (VAPID key), pass it as `--dart-define=FIREBASE_WEB_VAPID_KEY=...`, and update the config object in `web/firebase-messaging-sw.js`.
3. **Deploy security rules**:
   ```powershell
   firebase deploy --only firestore:rules,storage
   ```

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
