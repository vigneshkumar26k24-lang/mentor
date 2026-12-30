# Mentorio

Mentorio is a cross-platform mentorship platform built with **Flutter**, **Dart**, **Material 3**, and **Firebase**, targeting **Android** and **Web**.

## Architecture

Feature-first Clean Architecture (`data` → `domain` ← `presentation`) with `provider` state management and `go_router` URL-synced navigation:

```text
Source-Code/
├── android/                  # Android platform project (com.mentorio.app)
├── web/                      # Web entry, manifest, SVG favicon, FCM worker
├── firestore.rules           # Strict RBAC Firestore security rules
├── storage.rules             # Safe MIME-type & size Storage rules
├── firebase.json             # Firebase CLI deployment configuration
├── lib/
│   ├── main.dart             # App bootstrap, Firebase & FCM init, error zone
│   ├── app/                  # Root app, DI composition root, role shells
│   ├── core/                 # Auth, config, errors, routing, services, theme, utils
│   ├── shared/widgets/       # Accessible Material 3 reusable components
│   └── features/
│       ├── admin/            # Dashboard, users, mentors, meetings, reports
│       ├── auth/             # User/Admin login, register, reset, verify email
│       ├── home/             # Personalized dashboard & progress chart
│       ├── mentors/          # Directory, filters, mentor details
│       ├── notifications/    # FCM ingestion, preferences, Notification Centre
│       ├── onboarding/       # Splash & onboarding flow
│       ├── profile/          # Profile view & edit
│       ├── sessions/         # Booking (conflict-safe), agendas, history, details
│       ├── settings/         # ThemeMode & text-scale preferences
│       └── tasks/            # Action items & status tracking
└── test/                     # Unit, widget, RBAC & responsive layout tests
```

## Implemented Features (Phases 1–5)

### Phase 1 – Foundation & Auth
- Material 3 light/dark themes, Indigo/Teal brand tokens, large touch targets, text-scale presets.
- Responsive navigation: `NavigationBar` (mobile), compact `NavigationRail` (tablet), extended `NavigationRail` (desktop/Web).
- Separate **User** (`/login`) and **Administrator** (`/admin-login`) Firebase Auth experiences with email verification, password reset, and registration (normal users only).

### Phase 2 – Core Mentorship Workflows
- **Mentor Discovery**: searchable, filterable directory and full mentor profile screen.
- **Meeting Booking**: select mentor, date, duration (30/45/60 min), time slot, and purpose. Uses atomic Firestore transactions over deterministic `/bookingSlots/{slotId}` blocks to prevent double-bookings and overlapping durations across timezones.
- **Meeting Agendas**: create, edit, save, view, and delete per-meeting agendas (`/sessions/:sessionId/agenda`) with discussion topics, goals, questions, and notes.
- **Action Items & Tasks**: personal and mentor-assigned follow-up tasks (`/tasks`) with descriptions, deadlines, priority (`low`/`normal`/`high`), and lifecycle tracking (`pending`, `inProgress`, `completed`).

### Phase 3 – History & Notifications
- **Meeting History & Details**: searchable, filterable history (`/sessions/history`) covering **Upcoming**, **Pending**, **Completed**, and **Cancelled** meetings with date-range filters, sorting, and rich detail view (`/sessions/:sessionId`).
- **Notifications**: Firebase Cloud Messaging (FCM) integration for **booking requests**, **meeting approvals**, **reminders**, **cancellations**, and **task deadlines**, Android foreground heads-up notifications, per-category preferences, live unread badge in the app bar, and the in-app **Notification Centre** (`/notifications`).

### Phase 4 – Admin Portal
- **Admin Dashboard** (`/admin`): live KPIs for Total Users, Total Mentors, Total Meetings, Pending Requests, and Completed Sessions.
- **User Administration** (`/admin/users`): search, filter by role/status, activate/deactivate accounts, assign roles, and inspect user details.
- **Mentor Administration** (`/admin/mentors`): add, edit, approve, and deactivate mentor profiles (expertise, availability, experience, bio).
- **Meeting Administration** (`/admin/sessions`): approve, reject, reschedule, and cancel bookings with automatic user notifications.
- **Reports & Analytics** (`/admin/reports`): date filters, `fl_chart` meeting statistics chart, user activity summary, task completion progress, mentor performance breakdown, and CSV report export.

### Phase 5 – Security & Production Readiness
- **Firestore Security Rules** (`firestore.rules`):
  - Role-based access control using `isSignedIn()`, `isOwner(userId)`, and server-assigned `isAdmin()` custom claims.
  - Prevents client self-elevation (`role: 'admin'`, `isAdmin: true`) and prevents deactivated users from re-activating themselves.
  - Create-only `/bookingSlots/{slotId}` locks guarantee no client can overwrite another user's reservation.
  - Scoped read/write rules for `sessions`, `agendas`, `tasks`, `activities`, `notifications`, and `fcmTokens`, with default deny-all fallback.
- **Storage Security Rules** (`storage.rules`):
  - Avatars restricted to owner writes (`< 5 MB`, `image/*`).
  - Session attachments restricted to safe MIME types (`< 20 MB`, images, PDF, text, Office docs).

## Firebase Setup & Rule Deployment

Run from `Source-Code/`:

```powershell
dart pub global activate flutterfire_cli
flutterfire configure --platforms=android,web
firebase deploy --only firestore:rules,storage
```

For Web Push (FCM), generate a VAPID key in Firebase Console → Cloud Messaging, pass `--dart-define=FIREBASE_WEB_VAPID_KEY=...`, and update the config in `web/firebase-messaging-sw.js`.

## Verification & Production Builds

Run from `Source-Code/` once Flutter (`>=3.44.0`) is installed on `PATH`:

```powershell
flutter pub get
flutter analyze
flutter test

# Production builds
flutter build web --release
flutter build apk --release
```

## Notes on Demo vs. Live Mode

When `DefaultFirebaseOptions` is not configured (`useFirestore: false`), repositories fall back cleanly to in-memory data sources so the app remains runnable for local development and automated widget tests. Once `flutterfire configure` is completed (or `--dart-define` Firebase values are supplied), `main.dart` automatically activates live Firebase Auth, Cloud Firestore, Storage, and FCM across every feature.
