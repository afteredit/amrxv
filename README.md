# AMIR OS

A Persian-first, offline-first personal operating system: tasks, projects,
calendar, notes, finance, contacts and reminders — with a local SQLite store
that is always authoritative, and an optional Google Apps Script backend that
keeps devices in sync.

Built with **Flutter 3.24.5**. Targets **Android** and **Windows**.

---

## Highlights

- **Local-first.** Every screen reads from SQLite. The network is only used to
  reconcile; the app stays fully usable offline.
- **Persian by default.** Vazirmatn type, RTL layout, and a hand-ported Jalali
  calendar (golden-tested against `jalaali-js`). English is a toggle, not a
  rewrite.
- **Own sync engine.** An outbound mutation queue with per-item server
  rejections, pull reconciliation by `version`/`updatedAt`, and conflicts
  preserved for review instead of silently overwritten.
- **No heavy dependencies.** Charts are `CustomPainter`; state is
  `ChangeNotifier`; the only third-party runtime deps are `http`, `sqlite3`,
  `sqlite3_flutter_libs`, `path`, `path_provider` and
  `flutter_secure_storage`.
- **Secrets stay in the OS keystore.** Access/refresh tokens live in Android
  Keystore / Windows DPAPI. Nothing sensitive touches SharedPreferences or
  plain files.

---

## Feature set (Phase 5)

Everything below is implemented and backed by SQLite. Nothing is mocked, and
nothing is labelled as "coming later".

| Area | What works |
| --- | --- |
| Dashboard | Command / Focus / Analytics modes, today's agenda, active projects, income-expense donut and bars, live specialised snapshot |
| Planner | Task list with status/project/date/search filters, priority, due dates, routines board |
| Calendar | Jalali month grid, event creation, 15-minute pre-start reminders |
| Goals | Short / mid / long horizons, progress, status, due dates, CRUD |
| Habits | Check-ins, streak + best-streak, 30-day heat strip, frequency and target |
| Health | Sleep, weight, stress, energy, steps, exercise, water, meditation — averages, 14-point trends, history, honest no-diagnosis disclaimer |
| Notes | Folders, tags, full-text search, pinning, plus article / video / audio / podcast / book library |
| Finance | Accounts, income-expense, category and daily breakdowns, **monthly budget with a live spend bar** |
| Contacts | Categories, search, tap-to-call ready fields |
| Reports | 6-month cash flow, financial ratios, project report, contact breakdown, health report, month-over-month growth |
| Assistant | Today's plan, overdue priorities, week summary, note digest, budget suggestion, stalled-progress alerts — all computed locally, no cloud |
| Notifications | In-app inbox, unread badge, mark-all-read |
| Settings | Server connection, login, auto-sync interval, **app-lock PIN**, JSON export **and restore**, logout |
| Global search | Fuzzy search across all entity types, opens the record |

---

## Repository layout

```
app/                    Flutter project
  lib/
    core/               theme, Jalali calendar, formatters, secure storage,
                        auth service, export helpers
    data/               models, SQLite schema/migrations, repositories,
                        API client, sync engine
    state/              DataStore (UI collections), AppScope (InheritedWidget)
    ui/
      shell/            desktop / compact / mobile shells, navigation drawer
      pages/            one directory per feature
      widgets/          shared widgets, charts, row builders
  test/                 unit tests (Jalali, formatters, models, DB, sync)
  android/  windows/    hand-written platform runners
backend/Code.gs         Google Apps Script backend (single file)
.github/workflows/      ci.yml — analyze, test and on-demand release builds
```

The Android and Windows runners are written by hand from the official
Flutter 3.24.5 templates rather than committed as `flutter create` output, so
the custom `MainActivity.kt`, manifest and icons are first-class source.

---

## Getting started

### Prerequisites

- Flutter **3.24.5** (`flutter --version` must match — the platform runners are
  written against that template generation)
- For Android: JDK 17, Android SDK 34
- For Windows: Visual Studio 2022 with the C++ workload

### Run

```bash
cd app
flutter create --platforms=android,windows --org com.amiros --project-name amir_os .
flutter pub get
flutter run                 # pick a device
```

`flutter create` only fills in files the repository does not already carry
(gradle wrapper, `res/values`, launch themes, …). Everything committed under
`app/android` and `app/windows` is left untouched.

### Test and analyze

```bash
cd app
flutter analyze --no-fatal-infos --no-fatal-warnings
flutter test
```

CI runs exactly these two commands on every push. See
`.github/workflows/ci.yml`.

### Release builds

Release builds run from the same workflow and are opt-in, so an ordinary
push stays fast. Two ways to start one:

**1. The Run workflow button (easiest)**

Actions → **CI** → **Run workflow**, tick *Build the release APK* and/or
*Build the Windows release EXE*, then *Run workflow*. Download the result
from the run's **Artifacts** section.

**2. A commit-message marker**

| Marker in the commit message | Job |
| --- | --- |
| `[apk]` | `flutter build apk --release` → artifact `AMIR-OS-APK` |
| `[exe]` | `flutter build windows --release` → artifact `AMIR-OS-Windows` |

```bash
git commit -m "chore: cut a build [apk] [exe]"
git push
```

Both jobs need `analyze-and-test` to pass first. The APK is signed with the
debug key so it installs straight from the artifact; swap in a real keystore
before publishing to a store.

---

## Documentation

- [`docs/architecture.md`](docs/architecture.md) — layers, state flow, shells,
  platform channels, testing.
- [`docs/backend.md`](docs/backend.md) — Apps Script deploy, contract,
  security model, sheet layout.
- [`docs/sync.md`](docs/sync.md) — outbound queue, one sync cycle,
  reconciliation, conflicts, transport.

---

## Backend

`backend/Code.gs` is a single-file Google Apps Script that stores every
entity in a spreadsheet ("AMIR OS — Database") and speaks the same envelope
the app's `ApiClient` produces.

**Contract (schemaVersion 1)**

```
request  {action, accessToken, deviceId, requestId, payload, timestamp, schemaVersion}
response {success, data, error:{code,message}, serverTimestamp, schemaVersion}
```

### Deploy

1. Create a new Apps Script project and paste in `backend/Code.gs`.
2. Run `setup()` from the editor — it creates the spreadsheet, all 17 sheets,
   and writes `SPREADSHEET_ID` plus a random `PEPPER` to Script Properties.
3. Run `createUser(username, password, displayName)` once to seed an account.
   Passwords are stored as `sha256(pepper|salt|password)`.
4. **Deploy → New deployment → Web app**
   - Execute as: **Me**
   - Who has access: **Anyone**
   - Copy the `/exec` URL.
5. In the app: **Settings → Server connection**, paste the URL, log in.

Public actions are `ping`, `login` and `refresh`; everything else requires a
valid access token. Tokens are stored only as `sha256(pepper|token|raw)` and
rotate on refresh. Requests are rate-limited (180/min per identity) and
idempotent for 300 s by `requestId`.

---

## Sync model

1. **Every mutation** writes a row into `sync_queue` (`entity`, `entity_id`,
   `op`, `payload`) — unique on the triple, so repeated edits collapse.
2. **Push** batches consecutive rows of one entity into a single `push`
   request. The server answers `{applied, rejected[]}`; a rejected item only
   drops *that* queue row (permanently for `validation`/`not_found`, retried
   with backoff otherwise).
3. **Pull** fetches rows changed since `last_pull_at` and reconciles:
   - higher `version` wins;
   - equal version with a newer `updated_at` wins;
   - a row still sitting in the outbound queue is never overwritten;
   - an equal-version/different-timestamp clash stashes both snapshots under
     `sync_state` key `conflict:<table>:<id>` and raises a system notification.
4. **Auto-sync** runs every 5 minutes (configurable), or on demand.

Tokens and device id live in `flutter_secure_storage`; the endpoint and sync
cursors live in SQLite.

---

## Design notes

### BLACKRIDGE EDITION

| Role | Token | Hex |
| --- | --- | --- |
| Canvas (70 %) | Jet Black | `#0B0B0C` |
| Cards | Deep Graphite | `#18191C` |
| Panels | Dark Titanium | `#25262A` |
| Secondary text (20 %) | Smoke Grey | `#8A8D93` |
| Primary text | Pure White | `#F5F5F5` |
| Signature (10 %) | Cherry Red | `#C8102E` |

Cherry Red is the signature, never the dominant colour: it appears on primary
actions, current selections and deliberate points of emphasis only, so that
when it shows up it commands attention.

**Framing.** Outlines are *lit edges* rather than uniform wires: brighter
across the top, quiet down the sides, so a panel reads as a surface catching
light instead of a boxed-in rectangle. Radii are 10/14/20/28, and depth comes
from a single soft shadow — never from a heavy border.

Surfaces are **smoky glass** — a translucent wash over the black canvas with
hairline edges (`AmosGlass`), a faint cherry sheen on a handful of hero panels,
and a live backdrop blur on the bars that float over content (`GlassPanel`).
Radii run 10/14/20/28 for a soft contemporary curve, and page transitions use
the short, soft Cupertino builder.

### Ten switchable styles

`Settings → ظاهر → استایل ظاهری` picks between ten surface treatments. The
palette, typography and iconography never change — only how depth, outlines,
radii and fill are expressed, which is what actually distinguishes these
styles from one another.

| | Style | Reads as |
| --- | --- | --- |
| 1 | Skeuomorphism | lit top edge, brushed gradient, weighted physical shadow |
| 2 | Neumorphism | same-colour fill as the canvas, two opposed shadows |
| 3 | Glassmorphism | smoked glass, lit edge, live backdrop blur (default) |
| 4 | Claymorphism | puffy, very round, fill lighter than the canvas |
| 5 | Brutalism | 2 px bone rule, 0–4 px radius, hard 7 px offset shadow |
| 6 | Minimalism | flat, one micro-shadow, no depth at all |
| 7 | Maximalism | tinted fill, Cherry-to-violet wash, coloured shadow |
| 8 | Liquid Glass | heavy blur, vertical translucency ramp, bright bevel |
| 9 | Bento Grid | uniform squircles, flat fill, no shadow — the grid leads |
| 10 | Spatial UI | deep ambient + tight contact shadow, z-axis hierarchy |

Each style is a recipe of `AmosStyleTokens` (radii, outline, depth, fill,
blur, gutter) resolved by `AmosStyleScope`. The selection persists in the
`settings` table under `theme_style`, and the whole tree repaints on change.

**Implementation note:** `BoxShadow` has no `inset` in Flutter — the moulded
look of Claymorphism and Neumorphism comes from a directional fill ramp, not
inner shadows. And `Alignment.topStart` does not exist; it is
`AlignmentDirectional.topStart`.

### Behaviour

- **Week starts Saturday**, matching the Persian calendar.
- `div(a,b) = a ~/ b`, `mod(a,b) = a - (a~/b)*b` — Dart's `%` has the wrong
  sign convention for the Jalali arithmetic, so the port never uses it.
- Charts, the month grid and the ring progress are all `CustomPainter`; there
  is no charting dependency.
- Notification scheduling uses a Kotlin `MethodChannel` +
  `AlarmManager.setExactAndAllowWhileIdle` on Android and is a no-op on
  Windows, where the in-app inbox covers reminders.

## Licence

Font: **Vazirmatn** (OFL). Application code in this repository is your own.
