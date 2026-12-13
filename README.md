# StudyFlow — Student Planner

> **Project type:** Android Development final project  
> **Track:** Flutter (Dart)  
> **Status:** Implemented and checked on an Android 37 emulator. `flutter analyze` is clean, `flutter test` passes (22 tests). Remaining open items are listed in [docs/TESTING.md](docs/TESTING.md#5-not-verified-yet).

## 1. Project overview

StudyFlow is a student productivity application for organizing assignments, subjects, and class schedules. It is designed to help students track deadlines, monitor task completion, and receive reminders.

### Planned core features

- Dashboard with today's tasks and upcoming deadlines.
- Assignment list with search, filtering, and completion status.
- Create, edit, and delete assignments.
- Subject management and weekly class schedule.
- Light and dark themes.
- Local persistence and offline access to saved data.
- REST API integration for retrieving sample task data.
- Background deadline checks and local notifications.

## Screenshots

Taken from the running app on an Android 37 emulator. The UI follows the StudyFlow design (indigo Flat Design, Plus Jakarta Sans); see "Design" below.

| Dashboard (light) | Tasks with imported samples | Dashboard (dark) |
|---|---|---|
| <img src="docs/screenshots/01_dashboard_light.png" width="240" alt="Dashboard, light theme"> | <img src="docs/screenshots/02_tasks_imported.png" width="240" alt="Task list after importing sample tasks"> | <img src="docs/screenshots/05_dashboard_dark.png" width="240" alt="Dashboard, dark theme"> |

| New task form | Weekly schedule | Deadline notification |
|---|---|---|
| <img src="docs/screenshots/03_task_form.png" width="240" alt="New task form with subject chips and quick dates"> | <img src="docs/screenshots/11_schedule.png" width="240" alt="Schedule with week strip and the current class highlighted"> | <img src="docs/screenshots/07_notification.png" width="240" alt="Deadline reminder notification"> |

## Design

The interface implements the StudyFlow design canvas (made with the ui-ux-pro-max skill):

- **Style:** Flat Design with micro-interactions: no shadows or gradients, 150 ms tap feedback, 250 ms content changes.
- **Colours:** explicit light and dark tokens in `lib/core/theme/app_theme.dart` (primary #4F46E5, accent #EA580C, success #047857, error #DC2626). Status colours live in the `StatusColors` theme extension.
- **Font:** Plus Jakarta Sans (bundled in `assets/fonts/`, SIL Open Font License, see `assets/fonts/OFL.txt`).
- **Components:** bordered cards, a square 24 dp checkbox inside a 44 dp touch target, status pills that always pair an icon with a word (Overdue, Today, Done), and filter buttons with counts.
- **Screens:** "Your day" dashboard with a progress ring, a task form with labels above fields, subject chips and quick dates, and a schedule with a week strip and a highlighted "Now" class.

Shared widgets are in `lib/core/widgets/ui.dart`.

## 2. Selected development track

This project uses **Flutter (Dart)** only. Do not mix Kotlin application code into the Flutter implementation. Android platform configuration may still be required for permissions, notification channels, and background execution.

## 3. Technology stack

| Concern | Selected technology | Purpose |
|---|---|---|
| Language and UI | Dart, Flutter Material 3 | Application and UI |
| State management / DI | Riverpod | Reactive state and dependency providers |
| Navigation | go_router | Named routes and navigation |
| HTTP | Dio + Retrofit | REST requests |
| JSON | json_serializable | Typed JSON conversion |
| Local relational database | Drift (SQLite) | Tasks, subjects, schedule |
| Key-value storage | shared_preferences | Theme and simple preferences |
| Background work | workmanager | Deferred background deadline checks |
| Notifications | flutter_local_notifications | Local reminders |
| Tests | flutter_test, mocktail | Unit and widget tests |

Use compatible package versions when implementing; record the actual versions in `pubspec.yaml`.

## 4. Screens and navigation

The application should contain at least four screens:

1. **Dashboard** — summary cards, today's assignments, upcoming deadlines.
2. **Tasks** — task list, search, filters, completion controls.
3. **Schedule** — weekly class schedule.
4. **Settings** — theme and notification preferences.

Additional routes:

- `/tasks/new` — create assignment form.
- `/tasks/:id` — assignment details.
- `/tasks/:id/edit` — edit assignment.

Bottom navigation should expose Dashboard, Tasks, Schedule, and Settings. Back navigation must behave correctly from detail and form routes.

## 5. Architecture

The application follows a layered architecture:

`UI → State holder (Riverpod Notifier) → Repository → Data sources`

- **Presentation:** screens, widgets, route configuration, state holders.
- **Domain:** application entities and repository contracts.
- **Data:** repository implementations, API client/DTOs, Drift DAOs and local data sources.
- **Core:** theme, database setup, networking, notifications, and shared configuration.

The UI must not call Dio, Retrofit, Drift, or SharedPreferences directly. All data access must go through an injected repository.

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## 6. Data and offline behaviour

Drift is the local source of truth for user-created tasks, subjects, and schedule entries. The UI observes database streams so database changes are reflected without manual refresh.

The remote API supplies sample tasks. Imported remote records should be mapped into the app's model and persisted locally. User-created and edited StudyFlow tasks remain local unless a real write-capable backend is added.

**Important API limitation:** DummyJSON Todos is a demonstration API. Do not claim that it permanently stores StudyFlow user-created tasks. See [docs/API.md](docs/API.md).

See [docs/DATABASE.md](docs/DATABASE.md).

## 7. Background work and notifications

A WorkManager job should periodically inspect locally stored, incomplete assignments and schedule or display appropriate reminders. Android 13+ notification permission must be requested at runtime. Background execution is deferred by Android and is not guaranteed to run at an exact minute.

The background callback must initialize the required plugins/database independently and must not access widget state.

## 8. Accessibility, animation, and theming

- Material 3 light and dark themes, with colours defined centrally in `ColorScheme`.
- AnimatedContainer / AnimatedSwitcher for meaningful state transitions.
- Hero transitions where they improve navigation.
- Semantics labels, tooltips, sufficient contrast, and support for larger system text.
- Avoid communicating task status by colour alone.

## 9. Setup and run

Prerequisites:
- Flutter 3.47+ / Dart 3.13+ (developed with Flutter 3.47.6).
- Android SDK with **platform 37** installed (`compileSdk = 37` is required by `flutter_local_notifications` 23), plus an emulator or device.
- Git.

```bash
flutter doctor
flutter pub get
dart run build_runner build   # regenerates *.g.dart (Drift, Retrofit, json_serializable)
flutter run
```

Generated `*.g.dart` files are committed, so `build_runner` is only needed after changing tables, DAOs, DTOs or the API interface.

### Release build

```bash
flutter build apk --release   # build/app/outputs/flutter-apk/app-release.apk
```

Signing reads `android/key.properties` (git-ignored):

```properties
storePassword=...
keyPassword=...
keyAlias=upload
storeFile=C:/path/to/upload-keystore.jks
```

Without that file the release build is signed with the debug key. The keystore and passwords are never committed — keep a backup of the keystore, it cannot be regenerated.

## 10. Tests and quality checks

```bash
flutter test
flutter analyze
```

Last recorded run (2026-12-13): `flutter analyze` — no issues; `flutter test` — 22 tests passed (9 repository, 6 domain-logic, 3 reminders, 4 widget). Details and the list of manual device checks still to do: [docs/TESTING.md](docs/TESTING.md).

## 11. Core requirement mapping

| Requirement area | Implementation |
|---|---|
| 1. Screens | `lib/features/dashboard/presentation/dashboard_screen.dart`, `tasks/presentation/tasks_screen.dart`, `schedule/presentation/schedule_screen.dart`, `settings/presentation/settings_screen.dart`; plus `task_form_screen.dart`, `task_detail_screen.dart`, `subjects/presentation/subjects_screen.dart` |
| 2. Lists | `TasksScreen` — `ListView.builder` over the Drift stream (`tasksProvider`), search + status filter chips |
| 3. Theming | `lib/core/theme/app_theme.dart` (Material 3 `ColorScheme.fromSeed`, light/dark), `theme_controller.dart` |
| Animation | `AnimatedContainer` (`TaskTile`, stat cards), `AnimatedSwitcher` (async states, check icon), `Hero` (task title list → detail), `TweenAnimationBuilder` (progress) |
| Accessibility | `Semantics` labels/headers, tooltips on all icon buttons, status shown as icon + text (not colour only), Material 3 contrast, no fixed text sizes |
| 6. Lifecycle | Data in Drift; `AppLifecycleListener` in `lib/app.dart` refreshes the clock on resume; `RestorationMixin` in `task_form_screen.dart`; `restorationScopeId` on app and router |
| 7. State | Riverpod 3 `Notifier`s: `TaskActions`, `TaskFilterController`, `ThemeController`, `RemindersController`; `StreamProvider`s for data |
| 8. Navigation | `lib/core/router/app_router.dart` — go_router `StatefulShellRoute` (bottom nav), `/tasks/new`, `/tasks/:id`, `/tasks/:id/edit`, `/schedule/subjects` |
| 9. Async UI | `lib/core/widgets/state_views.dart` (`LoadingView`, `ErrorView` with retry, `EmptyView`); sync errors show a `MaterialBanner` with Retry while cached tasks stay visible |
| 10. Network | `lib/features/tasks/data/task_api.dart` (Retrofit), `task_dto.dart` (json_serializable), `lib/core/network/dio_client.dart` (timeouts) |
| 11. Architecture and DI | `TaskRepository` / `SubjectRepository` / `ScheduleRepository` contracts in `domain/`, implementations in `data/`, wired in `*_providers.dart` |
| 12. Persistence | `lib/core/database/` — Drift, 3 tables with foreign keys; `shared_preferences` for `theme_mode` and `notifications_enabled` |
| 13. Background work | `lib/background/deadline_worker.dart` (WorkManager periodic task, own DB/plugin init), `lib/core/notifications/notification_service.dart`, `POST_NOTIFICATIONS` runtime request in `settings_controller.dart` |

## 12. Extra credit

Implemented (pending instructor confirmation of what counts):

- **Offline-first sync** — UI always reads Drift; "Import samples" / pull-to-refresh fetches the API and upserts by `remote_id`.
- **Adaptive layout** — `NavigationRail` instead of bottom bar at ≥ 600 dp (`lib/features/shell/home_shell.dart`); dashboard shows 4 stat columns.
- **Navigation test across ≥ 3 screens** — `UI 1` in `test/widget/app_flow_test.dart`.

- **Signed release APK with app name and launcher icon** — "StudyFlow" label, adaptive icon (`android/app/src/main/res/mipmap-anydpi-v26/`), monochrome notification icon, release signing from `android/key.properties`.

Not done: debounced search *against the API* (search is local, debounced 300 ms).

## 13. Git and submission checklist

The assignment requests a shared repository with at least 15 meaningful commits spread over at least 2 weeks, and no API keys/passwords committed. Do not fabricate commit dates or history. If the deadline is earlier than the required history window, ask the instructor how this requirement will be assessed.

Before submission:
- [x] App builds and runs on an emulator without crashing.
- [x] At least four screens are accessible.
- [x] List is backed by API/database data, not a hardcoded-only list.
- [x] Light and dark themes both work. *(widget test UI 3)*
- [x] Lifecycle: data, preferences, rotation and process-death restoration checked on the emulator.
- [x] Navigation and back behaviour work (widget test UI 1 + emulator).
- [x] Error/retry and empty states demonstrated on the emulator.
- [x] REST API uses typed models.
- [x] Repository and dependency injection are used.
- [x] Relational database has at least two tables and reactive UI updates.
- [x] Key-value preference survives app restart.
- [x] Offline list works in airplane mode.
- [x] Background task and notification permission demonstrated on the emulator.
- [x] At least 5 unit tests and 3 UI tests pass.
- [x] `flutter analyze` reports no issues.
- [x] README includes real light/dark screenshots.
- [x] No secrets committed (`key.properties` and keystores are git-ignored); [ ] 15 commits over 2 weeks — history starts 2026-12-13, see note above.

## 14. Academic integrity and accuracy

Items marked unchecked above have not been verified yet. Screenshots in `docs/screenshots/` were taken from the running app on 2026-12-13.
