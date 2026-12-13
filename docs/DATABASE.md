# StudyFlow Database Design

## 1. Storage strategy

Use Drift on SQLite for relational application data. Use SharedPreferences only for simple key-value settings such as theme mode and notification preference.

SQLite is the local source of truth for user-created assignments and timetable data. This enables the main list to work offline.

## 2. Tables (implemented in `lib/core/database/tables/`)

### tasks

| Column | Suggested type | Notes |
|---|---|---|
| id | integer primary key | Local identifier |
| title | text | Required |
| description | text, nullable | Optional details |
| subject_id | integer, nullable | Foreign key to subjects |
| deadline | date/time integer representation | Due date/time |
| is_completed | boolean | Defaults to false |
| created_at | date/time integer representation | Creation timestamp |
| source | text | `local` or `remote` |
| remote_id | integer, nullable, unique | DummyJSON id; upsert key for imported tasks |
| remote_user_id | integer, nullable | DummyJSON `userId` of an imported task (added in v2); used for the owner avatar |

### subjects

| Column | Suggested type | Notes |
|---|---|---|
| id | integer primary key | Local identifier |
| name | text | Required |
| color_value | integer/text | Theme-independent colour value |

### schedule_entries

| Column | Suggested type | Notes |
|---|---|---|
| id | integer primary key | Local identifier |
| subject_id | integer | Foreign key to subjects |
| day_of_week | integer | `DateTime.weekday`: 1 = Monday … 7 = Sunday |
| start_minutes | integer | Minutes from midnight |
| end_minutes | integer | Minutes from midnight |
| room | text, nullable | Optional location |

## 3. Relationships

- One subject can have many tasks.
- One subject can have many schedule entries.
- A task may have no subject if the user has not assigned one.

Foreign keys are enforced (`PRAGMA foreign_keys = ON` in `beforeOpen`). Selected deletion policy:

- `tasks.subject_id` → `ON DELETE SET NULL`: deleting a subject keeps its tasks, without a subject.
- `schedule_entries.subject_id` → `ON DELETE CASCADE`: deleting a subject removes its classes.

The Subjects screen explains this in its delete confirmation. Covered by unit test 7.

## 4. Reactive queries

Expose Drift `watch()` streams for task lists and dashboard summaries. The UI should update when an insert, update, or delete occurs without requiring a manual reload.

## 5. Migrations

Use Drift schema versioning. When the schema changes:
1. Increment the schema version.
2. Add a migration step.
3. Test migration from the previous schema.
4. Preserve existing user data.

Current `schemaVersion` is 2. Migration v1 → v2 (`onUpgrade` in `app_database.dart`) adds `tasks.remote_user_id`; existing rows keep their data and get the value on the next import. `test/unit/migration_test.dart` builds a real v1 database with data, opens it with the current code and checks the upgrade. On first creation three subjects (Mathematics, Programming, English) are seeded.

## 6. Key-value preferences

Suggested keys:
- `theme_mode`: `system`, `light`, or `dark`.
- `notifications_enabled`: boolean.
- `onboarding_completed`: boolean, if onboarding is implemented.

Do not store relational task records or large collections in SharedPreferences.
