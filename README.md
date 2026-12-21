# amrxv

A blank Flutter application with a build pipeline attached.

There is no product in here yet — `app/lib/main.dart` is a placeholder whose
only job is to compile. What this repository does guarantee is that whatever
gets written next can be turned into a distributable binary.

---

## Builds

| Target | How to trigger |
| --- | --- |
| **Android APK** | push with `[apk]` in the commit message, or run *Actions → CI → Run workflow → Build the release APK* |
| **Windows EXE** | push with `[exe]` in the commit message, or *… → Build the Windows release EXE* |
| **Analyze + test** | every push, every pull request |

All runs: **https://github.com/afteredit/amrxv/actions**

| Artifact | Contents |
| --- | --- |
| `AMIR-OS-APK` | `app-release.apk` — debug-signed; a release keystore is a separate step once there is something to release |
| `AMIR-OS-Windows` | the `release/` folder — run `amir_os.exe` |

---

## Layout

```
app/
  lib/main.dart           the placeholder app
  test/smoke_test.dart    one test, so `flutter test` has something to do
  pubspec.yaml            Flutter only — no dependencies yet
  analysis_options.yaml
.github/workflows/ci.yml  analyze + test, and the two opt-in release builds
```

`app/android/` and `app/windows/` are **not** checked in. CI regenerates them
with `flutter create --platforms=android,windows` on every run, so the
platform scaffolding always matches the pinned SDK instead of drifting from
it.

---

## Toolchain

- **Flutter 3.24.5**, pinned. The Windows job runs on `windows-2022` because
  newer runner images ship a Visual Studio version this SDK does not
  recognise, and it shells out to a direct `flutter/flutter` clone rather
  than `subosito/flutter-action` (which needs `unzip`, missing on Windows).
- Nothing needs to be installed locally — every check runs on GitHub Actions.
