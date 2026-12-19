# Repo brief (every factory agent reads this first)

**Svitlo** is a Garmin Connect IQ **widget** for the Forerunner 255 (`fr255`, 260×260 round
MIP screen). It shows the power outage schedule for one queue, fetched from
`be-svitlo.oe.if.ua`. Read `README.md` for features and buttons.

## Stack
- Language: **Monkey C** (Connect IQ SDK 9.x, `minApiLevel` 4.0.0). No package manager.
- Build config: `manifest.xml` (products, permissions), `monkey.jungle`.
- Resources: `resources/properties/properties.xml` (setting defaults),
  `resources/settings/settings.xml` (Garmin Connect settings screen),
  `resources/strings/strings.xml` (settings labels, Ukrainian).

## Code map
| File | What |
|---|---|
| `source/SvitloApp.mc` | entry point, registers the background refresh |
| `source/BgService.mc` | background: refresh, reminder, change and new-day notifications |
| `source/Fetcher.mc` | web request (JSON, with a plain-text fallback) |
| `source/Schedule.mc` | parsing, storage, status, formatting: pure helpers, easy to test |
| `source/SvitloGlance.mc` | the glance (one line in the widget list) |
| `source/MainView.mc` | main screen and the list page (drawing with `dc`) |
| `source/MainDelegate.mc` | buttons and the on-watch menu (`Menu2`) |
| `source/Settings.mc` | settings getters, and `Txt.t(ua, en)` for every user-facing text |
| `source/test/*Test.mc` | unit tests |
| `proxy/worker.js` | optional Cloudflare Worker proxy |

## Test command
`factory/check.sh`, run from the root of the tree under test (your job worktree).
It does a release build for `fr255`, then builds and runs every `(:test)` function in the
Connect IQ simulator (starting it if needed). It prints `RESULT: ALL PASSED` and exits 0,
or exits 1. `factory/check.sh --build` only builds. Compiler `WARNING` lines are hidden;
the existing code has many, and they are not failures.

## Writing tests
- One file per area: `source/test/<Area>Test.mc`. Copy the pattern in `source/test/ScheduleTest.mc`.
- `(:test) function name(logger as Logger) as Boolean { … return true; }` with `import Toybox.Test;`.
- `Test.assertEqual(a, b)` raises an ERROR when a value is `null`; use `Test.assert(x == null)`.
- An empty array literal that is filled later needs a type: `[] as Array<Array<Number> >`.
- Tests can call module functions (`Schedule.*`, `Settings.toNum`) but not drawing,
  the network or the clock. Move logic into a pure helper that takes `now` as an argument, then test it.

## Conventions
- 4-space indent; English `//` comments above functions, saying why rather than what.
- Module functions are called with the module prefix, even inside the module: `Schedule.hm(s)`.
- Every user-facing string is bilingual: `Txt.t("Українською", "In English")`.
  Ukrainian is the default; English is shown when the watch language is English.
- Code used by the background service or the glance must be in a module or class annotated
  `(:background)` / `(:glance)`. Those processes get only tens of KB of memory, so keep them lean.
- A new setting touches four places: `properties.xml`, `settings.xml`, `strings.xml`, and a
  getter in `Settings.mc` (plus a menu item in `MainDelegate.mc` if the watch menu should offer it).
- User-visible features are documented in `README.md` (Features, Buttons, Troubleshooting).
- Commit messages: one short line in plain English, e.g. "Add stale-data marker to the glance".
- Never commit `bin/`, the developer key, or anything outside the job's scope.
