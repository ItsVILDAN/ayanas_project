# StudyFlow Testing

The assignment requires at least 5 unit tests and 3 UI tests, plus static analysis.

## 1. Unit tests

`test/unit/task_repository_test.dart` runs `TaskRepositoryImpl` against a real in-memory Drift database (`NativeDatabase.memory()`) and a Mocktail `TaskApi`:

| # | Test name | Checks |
|---|---|---|
| 1 | `1. addTask inserts and the task appears in the stream` | Insert + stream emission, local source |
| 2 | `2. updateTask changes title and deadline` | Updated values are returned |
| 3 | `3. deleteTask removes the task` | Only the remaining task is listed |
| 4 | `4. setCompleted toggles and persists completion` | Completion on → off persists |
| 5 | `5. refreshFromRemote maps DTOs and upserts without duplicates` | DTO → row mapping, `deadline == null`, no duplicates, local completion kept |
| 6 | `6. failed refresh throws TaskSyncException and keeps cached tasks` | Network failure does not erase cache |
| 7 | `7. deleting a subject nulls task.subjectId and cascades schedule` | Foreign-key policy |
| 8 | `stream emits again after insert (reactive query)` | Drift `watch()` reacts to inserts |
| 9 | `seeded subjects exist on first open` | `onCreate` seeding |

`test/unit/reminders_controller_test.dart` covers reminders: permission granted, denied, and revoked in system settings.

`test/unit/task_logic_test.dart` covers pure domain logic: search/filter/sort, `DashboardSummary`, `checkDeadlines`, DummyJSON JSON parsing (including malformed input), and schedule validation.

## 2. UI (widget) tests

`test/widget/app_flow_test.dart` pumps the whole `StudyFlowApp` with provider overrides (in-memory fake repositories, fake notification service and scheduler, fixed clock), so no network or platform plugins are used:

| # | Test name | Checks |
|---|---|---|
| 1 | `UI 1: navigates Dashboard -> Tasks -> Schedule -> Settings` | Correct screen at each bottom-nav step |
| 2 | `UI 2: creates a task through the form` | Empty title is rejected; valid task is saved and appears in the list |
| 3 | `UI 3: switching theme to dark applies and persists` | Theme brightness changes; `theme_mode` saved |
| 4 | `task completion toggle updates the list` | Toggling marks the task "Done" |

## 3. Recorded results

| Date | Command | Result |
|---|---|---|
| 2026-12-13 | `flutter analyze` | No issues found |
| 2026-12-13 | `flutter test` | 22 tests, all passed (re-run after the fixes below) |
| 2026-12-13 | `flutter test` (after the requirements review) | 29 tests, all passed: added schema migration (2), state holders (5) |
| 2026-12-13 | `flutter analyze` (after the requirements review) | No issues |
| 2026-12-13 | `flutter build apk --release` | Built, 62.1 MB |
| 2026-12-13 | `flutter build apk --debug` | Built `build/app/outputs/flutter-apk/app-debug.apk` |
| 2026-12-13 | `flutter build apk --release` | Built and signed with the upload key (`apksigner verify`: v2 OK) |

Environment: Flutter 3.47.6, Dart 3.13.5, Windows host.

## 4. Manual checks on an emulator (2026-12-13)

Device: Android Emulator "Medium Phone", API 37, x86_64. Debug APK.

| Check | How | Result | Evidence |
|---|---|---|---|
| App starts, empty state | Fresh install | Dashboard and "No tasks yet" shown, no crash | — |
| REST import | Tasks → Import samples | "Imported 30 sample tasks", labelled "Sample task · no deadline" | `screenshots/02_tasks_imported.png` |
| Create task | New task → title → Create | Task appears at top of list, due tomorrow 18:00 | `screenshots/03_task_form.png` |
| Edit task, back navigation | Detail → Edit → change deadline → Save → Back | Saved, returned to list | — |
| Dark theme | Settings → Dark | Applied immediately | `screenshots/04_settings_dark.png` |
| Preference + data survive restart | `am force-stop`, relaunch | Dark theme and all 31 tasks still there | `screenshots/05_dashboard_dark.png` |
| Offline + error/retry | Airplane mode → Import | Banner with Dismiss/Retry, cached list still shown | `screenshots/06_offline_error.png` |
| Notification permission | Enable "Deadline reminders" | Android 13+ system dialog shown; granted | — |
| Local notification | Task due today 18:00 → Check deadlines now | "StudyFlow: 1 due within 24h" | `screenshots/07_notification.png` |
| WorkManager worker | Re-enable reminders, app in background | Worker ran in background isolate and posted the reminder (~50 s after enabling) | logcat / `dumpsys notification` |
| Rotation with form open | Fill title + description → rotate to landscape | Both fields and deadline kept | `screenshots/08_form_landscape.png` |
| Process death | Form open → Home → `am kill` → reopen | Form restored with typed text (`RestorationMixin`) | — |
| Permission denied | Enable reminders → "Don't allow" | Switch stays off, snackbar explains how to enable | `screenshots/09_permission_denied.png` |
| Permission revoked in system settings | `pm revoke POST_NOTIFICATIONS` → reopen app | Reminders switch turned itself off | — |
| Release build | Signed `app-release.apk` installed, import + create + notification | All work; custom launcher icon and status-bar icon shown | `screenshots/10_launcher_icon.png` |

Bugs found and fixed during these checks:
- Offline message said "Showing saved tasks" twice → shortened.
- Reminders switch stayed "on" after the permission was revoked in Android settings → now re-checked on start and resume (`syncWithPermission`).
- Periodic task was re-registered with `update` on every app start, resetting its schedule → app start now uses `keep`; the 15-minute initial delay was removed so the first check runs right after reminders are enabled.

## 4a. Redesign check on the emulator (2026-12-13)

The design canvas was applied to the app (theme tokens, Plus Jakarta Sans, restyled Dashboard, Tasks, task form, Schedule and Settings). Release APK installed over the existing data.

| Check | Result | Evidence |
|---|---|---|
| Dashboard: "Your day", progress ring, 2×2 stats, Today / Upcoming sections, Today and Done pills | Matches the design | `screenshots/01_dashboard_light.png` |
| Tasks: search field, filter buttons with counts, bordered cards, subject dot + due time | Matches the design | `screenshots/02_tasks_imported.png` |
| Task form: labels above fields, subject chips, separate date and time buttons, quick dates, "Due in …" hint | Matches the design; created and edited tasks with it | `screenshots/03_task_form.png` |
| Dark theme persisted from the previous run | Dark tokens applied | `screenshots/05_dashboard_dark.png` |
| Schedule: week strip, day header with class count and total time, "Now" highlight with minutes left | Matches the design; "50 min left" updated by the per-minute clock | `screenshots/11_schedule.png` |

Found and fixed: the "Now" class showed a stale "1 h left" because the clock only refreshed on app resume. `nowProvider` now also refreshes at every minute boundary.

Screenshots `04`, `06`, `07`, `08`, `09` and `10` were taken before the redesign. `05` was taken just before the final wording change of the progress-card hint. Settings, the offline banner and landscape were not re-captured in the new style: the emulator was shared with another app at that point.

## 5. Not verified yet

- The worker's 3-hour periodic runs over a long period (only the first run after enabling was observed).
- On Android 16 the notification shade shows the app icon; after reinstalling over the old debug build SystemUI kept showing the cached Flutter icon there (the status-bar icon is the new one).
- Changes from the requirements review were not run on the emulator, because another app was using it: avatars of imported tasks (`cached_network_image`), the v1 → v2 upgrade of the existing emulator database (covered by `migration_test.dart` on real SQLite), the pulsing "Now" dot, and the battery constraint on the worker.

## 6. Commands

```bash
flutter test
flutter test --coverage
flutter analyze
```

Never mark a test as passed unless it was executed successfully.
