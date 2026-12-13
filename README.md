# StudyFlow — Student Planner

> **Project type:** Android Development final project  
> **Track:** Flutter (Dart)  
> **Status:** Implemented and checked on an Android 37 emulator. `flutter analyze` is clean, `flutter test` passes (29 tests). Remaining open items are listed in [docs/TESTING.md](docs/TESTING.md#5-not-verified-yet).

## 1. Project overview

StudyFlow is a student productivity application for organizing assignments, subjects, and class schedules. It is designed to help students track deadlines, monitor task completion, and receive reminders.

### Features

- Dashboard with today's tasks and upcoming deadlines.
- Assignment list with search, filtering, and completion status.
- Create, edit, and delete assignments.
- Subject management and weekly class schedule.
- Light and dark themes.
- Local persistence and offline access to saved data.
- REST API integration (DummyJSON `/todos`) for sample tasks, with owner avatars loaded by `cached_network_image`.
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

This project uses **Flutter (Dart)** only, with no Kotlin application code. Android configuration is limited to permissions, notification resources, signing and the launcher icon.

**Why Flutter:** it is the stack used in class, labs and code reviews, so every required layer (Riverpod, go_router, drift, Retrofit, WorkManager) has an in-class reference. Hot reload also made UI iteration fast. Riverpod providers act as the DI graph, so tests can swap any repository or service with `ProviderScope` overrides.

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
| Network images | cached_network_image | Avatars of imported sample tasks, cached on disk |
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

Last recorded run (2026-12-13): `flutter analyze` — no issues; `flutter test` — 29 tests passed (9 repository, 2 migration, 6 domain-logic, 3 reminders, 5 state-holder, 4 widget). Details and the list of manual device checks still to do: [docs/TESTING.md](docs/TESTING.md).

## 11. Core requirement mapping

| Requirement area | Implementation |
|---|---|
| 1. Screens | `lib/features/dashboard/presentation/dashboard_screen.dart`, `tasks/presentation/tasks_screen.dart` (list), `tasks/presentation/task_detail_screen.dart` (detail), `tasks/presentation/task_form_screen.dart` (create/edit form), `schedule/presentation/schedule_screen.dart`, `settings/presentation/settings_screen.dart`, `subjects/presentation/subjects_screen.dart` |
| 2. Lists | `TasksScreen`: `ListView.builder` over the Drift stream (`tasksProvider`). `DashboardScreen`: `GridView.builder` for the stat cards. Network images: `tasks/presentation/widgets/owner_avatar.dart` (`cached_network_image` with placeholder and error image) |
| 3. Theming | `lib/core/theme/app_theme.dart`: Material 3, `ColorScheme.fromSeed` pinned to the design tokens, light and dark, `StatusColors` theme extension; widgets take colours only from the theme. Choice persisted by `theme_controller.dart` |
| 4. Animation | `AnimatedContainer` (task cards, stat cards, filters, chips), `AnimationController` (`PulsingDot` in `lib/core/widgets/ui.dart`, the "Now" class), `Hero` (task title list → detail), `AnimatedSwitcher` (async states, checkbox), `TweenAnimationBuilder` (progress ring) |
| 5. Accessibility | `Semantics` labels, headers and selected state; tooltips on icon buttons; status shown as icon + text; 44–48 dp touch targets; looping animation stops when the system reduces motion |
| 6. Lifecycle | `AppLifecycleListener` in `lib/app.dart` refreshes the clock and re-checks notification permission on resume; `initState`/`dispose` for controllers and timers; `RestorationMixin` in `task_form_screen.dart` and `schedule_screen.dart` (rotation and process death) |
| 7. State | Riverpod `Notifier`s: `TaskActions`, `TaskFilterController` (`task_providers.dart`), `ScheduleActions` (`schedule_providers.dart`), `SubjectActions` (`subject_providers.dart`), `ThemeController`, `RemindersController` (`settings_controller.dart`). Derived state: `dashboardSummaryProvider`, `taskCountsProvider`, `filteredTasksProvider`. Screens only render state and forward events |
| 8. Navigation | `lib/core/router/app_router.dart`: go_router `StatefulShellRoute` (bottom nav with saved stacks), `/tasks/:id` and `/tasks/:id/edit` (arguments), `/tasks/new`, `/schedule/subjects` |
| 9. Async UI | `lib/core/widgets/state_views.dart` (`LoadingView`, `ErrorView` with retry, `EmptyView`) used by every data screen; sync errors show a `MaterialBanner` with Retry while cached tasks stay visible |
| 10. Network | `lib/features/tasks/data/task_api.dart` (Retrofit), `task_dto.dart` (json_serializable), `lib/core/network/dio_client.dart` (timeouts) |
| 11. Architecture and DI | `TaskRepository` / `SubjectRepository` / `ScheduleRepository` contracts in `domain/`, implementations in `data/`, injected through Riverpod providers in `*_providers.dart`. No screen file contains HTTP or SQL |
| 12. Persistence | `lib/core/database/`: Drift, 3 tables with foreign keys, `watch()` streams, schema v2 with a migration; `shared_preferences` for `theme_mode` and `notifications_enabled`; works in airplane mode |
| 13. Background work | `lib/background/deadline_worker.dart` (WorkManager periodic task with a battery constraint, own DB/plugin setup), `lib/core/notifications/notification_service.dart`, Android 13+ `POST_NOTIFICATIONS` request in `settings_controller.dart` |
| Tests | `test/unit/` (repository, migration, domain logic, reminders, state holders, with fakes and mocktail) and `test/widget/app_flow_test.dart` (4 UI tests with `ProviderScope` overrides) |

## 12. Extra credit

- **Offline-first sync**: the UI reads only from Drift; "Import samples" and pull-to-refresh fetch the API and upsert by `remote_id`.
- **Periodic background work with constraints, cancellable from Settings**: 3-hour periodic task that runs only while the battery is not low; the Settings switch cancels it (`deadline_worker.dart`, `settings_controller.dart`).
- **Database migration**: schema v2 adds `tasks.remote_user_id`; `onUpgrade` in `app_database.dart`; tested from a real v1 database in `test/unit/migration_test.dart`.
- **Navigation test across ≥ 3 screens**: `UI 1` in `test/widget/app_flow_test.dart` taps Dashboard → Tasks → Schedule → Settings.
- **Signed release APK with app name and launcher icon**: "StudyFlow" label, adaptive icon (`android/app/src/main/res/mipmap-anydpi-v26/`), monochrome notification icon, release signing from `android/key.properties`.

Not done: debounced search *against the API* (search is local, debounced 300 ms); list and detail side by side on wide screens (wide screens get a `NavigationRail` only).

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
