# StudyFlow API Notes

## 1. Purpose

The REST API is used to demonstrate networking, typed JSON parsing, repository integration, and remote-to-local data import. Local user-created assignments remain in Drift unless a write-capable StudyFlow backend is added.

## 2. Demonstration endpoint

Suggested endpoint:

```http
GET https://dummyjson.com/todos?limit=30
```

DummyJSON is a public sample API. Its todo records are sample remote data and should not be treated as a persistent backend for StudyFlow users.

## 3. Example response shape

```json
{
  "todos": [
    {
      "id": 1,
      "todo": "Complete project documentation",
      "completed": false,
      "userId": 5
    }
  ],
  "total": 254,
  "skip": 0,
  "limit": 30
}
```

## 4. Mapping

Map remote fields to an explicit DTO, then to the app's domain model. The remote API does not provide StudyFlow-specific subject IDs or assignment deadlines. Define a transparent mapping policy; do not invent real deadlines from remote data. For imported demo tasks, use a clearly labelled sample/default deadline or keep deadline nullable if the domain model permits it.

**Implemented policy** (`lib/features/tasks/data/task_mapper.dart`): imported todos get `deadline = null`, `subject_id = null`, `source = remote`, `remote_id = id`. The UI labels them "Sample task · no deadline". On re-import only the title is refreshed; local completion and edits are preserved.

Recommended separation:
- `RemoteTodoResponse` / DTO: mirrors API JSON.
- `Task`: app domain entity.
- Mapper: converts DTO to domain/local representation.

## 5. Networking behaviour

- Use Dio as the HTTP client and Retrofit for typed endpoint definitions.
- Handle timeouts, non-success responses, malformed JSON, and connectivity failures.
- Preserve cached local tasks when a refresh fails.
- Provide a retry action in the UI.
- Do not commit API secrets. This sample endpoint does not require a key.

## 6. API contract limitations

Do not use a sample API's demo write endpoints as proof of permanent remote persistence. Demonstrate local CRUD with Drift. If remote create/update/delete is required, implement or select a backend that explicitly supports persistent writes and document its contract.
