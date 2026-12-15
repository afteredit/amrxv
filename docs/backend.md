# Backend — Google Apps Script

`backend/Code.gs` is the entire server: one file, no dependencies, no
infrastructure. It stores every entity in a Google Spreadsheet and speaks the
same JSON envelope the app's `ApiClient` produces.

## Deploy

1. Create a new Apps Script project at <https://script.google.com> and paste
   in the contents of `backend/Code.gs`.
2. From the editor, run **`setup()`**. It will:
   - create a spreadsheet named **AMIR OS — Database**,
   - create all 17 sheets with their headers,
   - write `SPREADSHEET_ID` and a random `PEPPER` into Script Properties.
3. Run **`createUser(username, password, displayName)`** once to seed an
   account. It prompts for values in the editor.
4. **Deploy → New deployment → Web app**
   - Execute as: **Me**
   - Who has access: **Anyone**
   - Copy the URL — it ends in `/exec`.
5. In the app: **Settings → Server connection**, paste the URL, log in.

Useful helpers, all runnable from the editor:

| Function | Purpose |
| --- | --- |
| `setup()` | create the spreadsheet, sheets and script properties |
| `createUser(...)` | seed an account |
| `listUsers()` | print accounts (no secrets) |
| `sheetStats()` | row counts per sheet |

## Request / response envelope

Schema version **1**.

```jsonc
// request
{
  "action": "push",
  "accessToken": "...",        // omitted for ping / login / refresh
  "deviceId": "...",
  "requestId": "uuid",         // idempotency key
  "payload": { ... },
  "timestamp": "2026-12-12T10:00:00.000Z",
  "schemaVersion": 1
}

// response
{
  "success": true,
  "data": { ... },
  "error": { "code": "...", "message": "..." },
  "serverTimestamp": "2026-12-12T10:00:00.000Z",
  "schemaVersion": 1
}
```

Both `doGet` and `doPost` are implemented: `doGet` reads the envelope from the
`payload` query parameter, which is what the client's one-shot GET fallback
uses when Apps Script answers a POST with a 302 that the HTTP stack rewrites.

## Actions

| Access | Action | Notes |
| --- | --- | --- |
| public | `ping` | liveness + server clock |
| public | `login` | username/password → access + refresh token |
| public | `refresh` | rotates the refresh token, returns a new access token |
| authed | `logout` | revokes the current token |
| authed | `register_device` | records a device name/platform |
| authed | `pull` | rows changed since `since`, default 500 / max 2000, `hasMore` |
| authed | `push` | ≤ 200 operations, always answers `{applied, rejected, serverTimestamp}` |
| authed | `get` / `query` / `delete` | single-record helpers |

After `ping`, `login` and `refresh`, every request passes the rate limiter
(180 requests/minute per access-token | device | anonymous identity) and then
authentication.

## Security model

- **Password**: `sha256(pepper | salt | password)`. `PEPPER` lives in Script
  Properties; `salt` is per-user. Plaintext is never stored or logged.
- **Tokens**: stored only as `sha256(pepper | token | raw)` and compared in
  constant time. The raw token is returned to the client exactly once.
- **Lifetimes**: access token 1800 s, refresh token 30 days. Refreshing
  rotates the refresh token.
- **Idempotency**: `requestId` results are cached in `CacheService` for
  300 s, so a retried request replays the original answer instead of applying
  twice.

## Write path (`push`)

```
LockService.waitLock(20000)
for each operation:
    version = max(existing, incoming, 0) + 1      // server is authoritative
    delete  -> write a tombstone (deleted = 1)
    on failure -> append {entityId, code, message} to rejected[]
SpreadsheetApp.flush() when anything changed
always return {applied, rejected, serverTimestamp}
```

A single bad record never fails the batch: the client drops or retries that
queue row only.

## Sheet layout

17 sheets, created by `setup()`. Each row carries `user_id` plus the sync
metadata `updated_at` / `version` / `deleted`. `publicRow_` strips
`user_id`, `username_lower`, `password_hash`, `salt`, `token_hash` and
`__row` before anything leaves the server.

Entities with a required-field list (checked by `push`):

```
tasks, projects, notes, events, accounts, transactions, contacts,
notifications, habits, goals, files, businesses
```

## Reading the code

`Code.gs` is organised top to bottom as:

1. constants (`ENTITIES`, `SHEET_DEFS`, TTLs),
2. `doGet` / `doPost` → `route_`,
3. public handlers, then authenticated handlers,
4. storage helpers (`readTable_`, `writeCells_`, `publicRow_`),
5. auth + rate limiting + idempotency,
6. setup / admin utilities.
