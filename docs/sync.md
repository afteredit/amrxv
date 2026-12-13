# Sync

AMIR OS is **offline-first**: the local SQLite database is authoritative for
the UI, and the network only ever reconciles it. Nothing in the app waits on a
request to render.

## The outbound queue

Every mutation writes a row into `sync_queue` inside the same transaction as
the data change:

| column | meaning |
| --- | --- |
| `entity` | table name (`tasks`, `notes`, …) |
| `entity_id` | primary key of the record |
| `op` | `upsert` or `delete` |
| `payload` | JSON snapshot (or `{"id": …}` for a delete) |
| `attempts`, `last_error` | retry bookkeeping |

`UNIQUE(entity, entity_id)` — **at most one pending operation per record**.
`enqueue` deletes any existing row for that record first, so the newest state
wins: create-then-delete before a sync leaves a single `delete`, and repeated
edits collapse into one upsert.

`validation` and `not_found` are permanent: the server's `rejected[]` entry
drops that queue row only. Everything else keeps the row and increments
`attempts`, retrying with backoff on the next cycle.

## One cycle

```
sync()
 ├─ _push()   group consecutive queue rows by entity → one `push` request
 │            ├─ success  → mark each row synced, except those in rejected[]
 │            └─ failure  → mark rows for retry (or drop permanent ones)
 ├─ _pull()   rows changed since `last_pull_at`
 │            └─ _applyRows() per record, see below
 └─ emit idle + store `last_sync_at`
```

`sync()` never throws: failures land in `SyncStatus.lastError` and the phase
becomes `SyncPhase.error`. A second call while one is in flight returns the
current status immediately.

Auto-sync runs every 5 minutes (configurable in Settings, persisted as
`settings.auto_sync`), or on demand from the UI.

## Reconciling a pulled record

For each row the server sends:

1. **Local missing** → insert, unless the server marks it `deleted`.
2. **Still queued locally** → skip. An outbound row is newer than anything on
   the server; the push will land first.
3. **`remote.version < local.version`** → skip, local wins.
4. **equal version and `remote.updated_at <= local.updated_at`** → skip.
5. **otherwise** → the server copy wins, and if the versions were equal with
   different timestamps it is a genuine conflict: both snapshots are stashed
   under `sync_state` key `conflict:<table>:<id>` and a system notification is
   raised so the user can review it. The local snapshot is never lost.

Unknown columns sent by a newer server are filtered against the local schema,
so a schema upgrade on the server cannot break an older client.

## Transport

`ApiClient` sends the envelope with a 30 s timeout and up to 3 retries
(400/800/1600 ms + jitter) on `timeout`, `network`, `server_error` and
`rate_limited`.

Apps Script answers a POST with a 302 to `script.googleusercontent.com`, and
some HTTP stacks rewrite that follow-up into a GET and drop the body. If the
reply is not JSON, the client retries **once** as a GET with the envelope in
the query string — but only when the encoded body is ≤ 1500 bytes.

Errors are mapped to a stable code:

| code | meaning | retried |
| --- | --- | --- |
| `not_configured` | no endpoint set | no |
| `unauthorized`, `token_expired` | sign in again | no |
| `validation`, `not_found` | that record is bad | no (row dropped) |
| `rate_limited` | 429 | yes |
| `server_error` | 5xx / `success:false` | yes |
| `timeout`, `network` | transport | yes |
| `bad_response` | body was not the envelope | no |

## Tokens

Access token, refresh token, expiry, username and device id live in
`flutter_secure_storage` — Android Keystore, Windows DPAPI by default.
The endpoint, `last_pull_at`, `last_sync_at` and `last_login_at` are plain
SQLite values, because they are not secrets.

`AuthService.restore()` loads the stored session on startup; `ensureValid()`
refreshes a token that is missing or within 60 s of expiry; `logout()` revokes
remotely when possible and always clears the local store.

## Conflict surface

Conflicts are visible in **Settings → Sync** (`SyncEngine.conflicts()` returns
`{table, id, detectedAt, local, remote}`). The server copy is already applied;
the local copy is kept as JSON so nothing is silently discarded.
