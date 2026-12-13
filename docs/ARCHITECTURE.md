# StudyFlow Architecture

## 1. Architectural goals

- Separate UI from data access.
- Keep a single repository boundary for each feature's data.
- Make state reactive and testable.
- Prefer local persistence for reliable offline use.
- Inject dependencies rather than constructing services inside widgets.

## 2. Dependency direction

```text
Screens / Widgets
       |
       v
Riverpod Notifier (presentation state holder)
       |
       v
Repository contract
       |
       v
Repository implementation
      / \
     v   v
 REST API  Local database
 (Dio)     (Drift)
```

The presentation layer depends on repository abstractions/providers, not on concrete network or database APIs.

## 3. Source tree

```text
lib/
  main.dart
  app.dart
  core/
    database/
      app_database.dart
      tables/
    network/
      dio_client.dart
    notifications/
      notification_service.dart
    theme/
      app_theme.dart
      theme_controller.dart
    router/
      app_router.dart
  features/
    tasks/
      data/
        task_api.dart
        task_dto.dart
        task_dao.dart
        task_repository_impl.dart
      domain/
        task.dart
        task_repository.dart
      presentation/
        tasks_screen.dart
        task_form_screen.dart
        task_notifier.dart
        task_providers.dart
    subjects/
    schedule/
    dashboard/
    settings/
  background/
    deadline_worker.dart
```

The actual tree differs slightly: DAOs live in each feature's `data/`, `task_mapper.dart` converts DTO ↔ row ↔ domain, `deadline_check.dart` and `task_filter.dart` hold pure domain logic, `features/shell/home_shell.dart` holds the adaptive navigation, and `core/widgets/state_views.dart` the loading/error/empty views.

## 4. Main components

### Presentation
Screens render state and send user events to Notifiers. Widgets must not contain SQL, HTTP calls, or persistence logic.

### State holders
Riverpod Notifier/AsyncNotifier classes coordinate UI actions and expose loading/data/error states. Keep business rules out of widgets.

### Repository
The repository coordinates remote and local sources. For example, refresh may fetch remote todos, map them into domain entities, and upsert them into Drift. The task list itself should observe Drift so it remains available offline.

### Data sources
- Remote: Retrofit API interface backed by Dio.
- Local: Drift database and DAOs.
- Preferences: SharedPreferences for small settings only.

### Dependency injection
Providers construct and expose the database, API client, DAOs, repository implementations, and Notifiers. Tests override providers with fakes.

## 5. Data flow examples

### Load task list
1. Tasks screen watches the tasks provider.
2. Notifier subscribes to the repository's local task stream.
3. Repository reads from Drift.
4. UI renders the current local state.
5. A refresh action requests the API and upserts remote sample records.
6. Drift emits an updated stream; UI rebuilds.

### Create task
1. User submits the task form.
2. Form validates required fields and deadline.
3. Notifier calls repository `addTask`.
4. Repository inserts into Drift.
5. Drift stream emits updated tasks.
6. Tasks screen updates automatically.

### Complete task
1. User toggles completion.
2. Notifier calls repository `updateTask`.
3. Drift updates the row.
4. Dashboard and Tasks observers receive the change.

## 6. Error handling

Represent asynchronous states distinctly:
- Loading: progress indicator or skeleton.
- Error: concise message and retry action.
- Empty: explanation and call-to-action.
- Data: populated UI.

Network failure must not erase already cached local data. Avoid showing a network error as an empty list if cached records exist.

## 7. Lifecycle

Persist durable application data in Drift. Persist preferences separately. On app resume, refresh time-sensitive information where appropriate. Verify rotation and background/foreground transitions on an emulator or physical device; do not rely on widget memory for durable state.

## 8. Background execution

WorkManager runs deferred work under Android scheduling constraints. Its callback executes outside the foreground widget tree. Initialize Flutter/plugin dependencies in the background entry point, open the database safely, query incomplete tasks, and create notifications. Android may delay periodic work; do not promise exact-time delivery.

## 9. Testing seams

Inject repositories and services through providers. Unit tests can replace the repository with a fake; widget tests can override providers with deterministic states. Keep API and database tests separate from presentation tests.
