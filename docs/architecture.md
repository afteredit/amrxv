# Architecture

AMIR OS is a single Flutter app with a deliberately small dependency graph.
Everything that could be a package (calendar, charts, state management) lives
in this repository so the behaviour is explicit and testable.

```
┌─────────────────────────────────────────────────────────────┐
│  ui/        shells + pages + shared widgets                 │
│             every screen reads through AppScope             │
├─────────────────────────────────────────────────────────────┤
│  state/     DataStore   – in-memory collections + filters   │
│             AppScope    – InheritedWidget bridge to the UI  │
├─────────────────────────────────────────────────────────────┤
│  data/      repositories – typed queries over SQLite        │
│             database    – schema, migrations, sync queue    │
│             api_client   – envelope + retries + fallback    │
│             sync_engine  – push / pull / reconcile          │
├─────────────────────────────────────────────────────────────┤
│  core/      theme, Jalali calendar, formatters,             │
│             secure storage, auth service, JSON export       │
└─────────────────────────────────────────────────────────────┘
```

## Rules of the road

1. **Screens never touch SQL or HTTP.** They read collections from `DataStore`
   and mutate through `DataStore.saveX/removeX`, which write to SQLite, refresh
   the collections and kick off a background sync.
2. **SQLite is the source of truth.** There is no cache layer and no
   optimistic network state; the network only ever *reconciles* what is already
   in the database.
3. **Secrets never touch SQLite.** Access tokens, refresh tokens and the
   device id live in `flutter_secure_storage` (Android Keystore / Windows
   DPAPI). Non-secret sync metadata — endpoint, cursors, last-sync times —
   lives in the `settings` and `sync_state` tables.

## State and rebuilds

`AppGraph.wrap(...)` builds the object graph once at startup and exposes it
through `AppScope`, an `InheritedWidget`. The root widget wraps the whole app
in a `ListenableBuilder` that listens to **both** `DataStore` and `SyncEngine`,
so any mutation or sync-phase change rebuilds everything below.

```dart
// reading
final scope = AppScope.of(context);   // subscribes this element to changes
final store  = AppScope.read(context); // imperative read, no subscription
```

`updateShouldNotify` always returns `true`: `DataStore` swaps whole lists, so
equality-based notifications would silently swallow updates.

A widget pushed onto a route (an editor, for example) must call
`AppScope.of(context)` itself — a parent's cached reference will not see
subsequent changes.

## Layout shells

| Shell | Breakpoint | Used by |
| --- | --- | --- |
| `DesktopShell` | width ≥ 900 | Windows, wide windows |
| `CompactShell` | width < 900 | narrow Windows, embedded in Android tabs |
| `AndroidHomeShell` | `Platform.isAndroid` | launcher home: home / apps / compact / settings |

Navigation items live in `kNavItems` (`desktop_shell.dart`) and are shared by
the desktop sidebar and the compact bottom bar, so both stay in sync.

## Data layer

`AppDatabase` is a thin, synchronous wrapper over `package:sqlite3`:

- `forTesting(...)` builds an in-memory instance, which is what every unit
  test uses — no mocks, no platform channels.
- `transaction(fn)` drives `BEGIN`/`COMMIT`/`ROLLBACK` directly
  (`package:sqlite3` exposes no helper) and rolls back on any throw.
- `enqueue(entity, id, op)` keeps **at most one** pending operation per
  record: the newest state wins, so create-then-delete before a sync leaves a
  single `delete`.

`Repositories` is the only place SQL is written by hand. Every method returns
a typed model built by `Model.fromRow`.

## Theming and typography

`core/theme.dart` holds the design tokens (`AmosColors`, `AmosType`,
`AmosSpacing`, `AmosRadius`) and the **BLACKRIDGE** glass tokens (`AmosGlass`);
`core/app_theme.dart` turns them into a `ThemeData`.

- **70 % black** — Jet Black `#0B0B0C` carries the canvas.
- **20 % grey** — Deep Graphite `#18191C` cards, Dark Titanium `#25262A`
  panels, Smoke Grey `#8A8D93` secondary text.
- **10 % red** — Cherry Red `#C8102E` is the signature: primary actions,
  current selections, points of emphasis. Nowhere else.

`GlassCard` is the standard container — a translucent wash and a hairline
edge, no blur cost. `GlassPanel` adds a real `BackdropFilter` and is reserved
for surfaces that genuinely float above content (the navigation bars). Radii
are 8/12/18/24; page transitions use the short Cupertino builder.

Vazirmatn is bundled in `assets/fonts` at four weights.

## Jalali calendar

`core/jalali.dart` is a direct port of the Borkowski algorithm (the same one
`jalaali-js` implements). `Jalali` is a value class; `JalaliDate` is a
typedef alias for it.

- `div(a, b) = a ~/ b`, `mod(a, b) = a - (a ~/ b) * b` — Dart's `%` follows a
  different sign convention than the algorithm needs, so it is never used.
- The week starts on **Saturday** (`Jalali.weekday` is Saturday-based).
- Golden values in `test/jalali_test.dart` were generated from `jalaali-js`;
  do not re-derive them by hand.

## Platform channels

`MainActivity.kt` exposes three channels:

| Channel | Methods |
| --- | --- |
| `com.amiros.amir_os/apps` | `isSupported`, `getInstalledApps`, `launchApp` |
| `com.amiros.amir_os/system` | `isDefaultLauncher`, `openHomeSettings`, `openDefaultLauncherSettings` |
| `com.amiros.amir_os/alarms` | `schedule`, `cancel` |

All of them return plain Dart-friendly types (booleans, `List<Map>`); JSON
strings are never sent across the bridge. Every channel call is wrapped so a
missing plugin degrades to "unsupported" instead of throwing.

Android reminders use `AlarmManager.setExactAndAllowWhileIdle` guarded by
`canScheduleExactAlarms()` on S+, with `AlarmReceiver` posting the notification
and `BootReceiver` re-arming after a reboot. Windows has no equivalent —
reminders there are in-app only.

## Testing

| File | Covers |
| --- | --- |
| `jalali_test.dart` | golden conversions, leap years, month lengths, round trips |
| `formatters_test.dart` | digits, grouping, compact/money, dates, relative labels |
| `models_test.dart` | row round-trips, derived flags, id shape |
| `database_test.dart` | schema, filters, totals, notifications, queue, transactions |
| `sync_engine_test.dart` | envelope, rejections, pull rules, conflicts, ApiClient |

The database and sync tests run against a real in-memory SQLite database with
a stubbed HTTP client, so they exercise the actual SQL and the actual
reconciliation logic.

CI (`ci.yml`) runs `flutter analyze` and `flutter test` on every push. Release
builds hang off the same workflow and only run when the commit message carries
a marker — `[apk]` for the Android release, `[exe]` for the Windows one — so
ordinary pushes stay fast.
