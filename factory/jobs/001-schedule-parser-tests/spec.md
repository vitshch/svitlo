# Schedule parser tests

## Goal
Pin down how `Schedule.fromJson` and `Schedule.fromText` turn an API response into `{"o", "d"}`, so later changes cannot silently break parsing or crash on bad data. This job adds tests only, plus one type guard in `fromText` so that wrong input returns null instead of crashing.
Reading: "missing queue" covers both branches of the current code. With several queues, the day counts as published but has no outages. With exactly one queue under another key, that queue's list is used. The tests pin this behaviour; they do not change it.

## Behaviour
No change on the watch and no new strings. In the tests, `dayStart` reads the clock, so expected epochs are computed relative to it: `var b = Schedule.dayStart("05.12.2026");` then expect `b + 8 * 3600` and so on. `dayStart("06.12.2026") - b == 86400` holds exactly. Queue `"3.2"` is used throughout. JSON input is built from Monkey C literals, e.g. `[{"eventDate" => "05.12.2026", "queues" => {"3.2" => [{"from" => "08:00", "to" => "12:00"}]}}]`.

The only code change is the first line of `fromText`: `if (!(text instanceof Lang.String)) { return null; }`.

## Acceptance criteria
- [ ] AC1 [test] `fromJson` with a plain array of two days (05.12 and 06.12, intervals 08:00-12:00 and 16:00-20:00 on the first) returns `"d" == [b, b + 86400]` and `"o" == [[b+8h, b+12h], [b+16h, b+20h]]`.
- [ ] AC2 [test] `fromJson({"days" => <same array>}, "3.2")` gives the same `"o"` and `"d"` as AC1.
- [ ] AC3 [test] Missing queue: with queues `{"1.1" => [...], "2.1" => [...]}`, the day is in `"d"` and `"o"` is empty. With exactly one queue `{"5.1" => [08:00-10:00]}`, `"o" == [[b+8h, b+10h]]`.
- [ ] AC4 [test] Crossing midnight: `22:00`-`02:00` gives `[[b+22h, b+26h]]`. `22:00`-`24:00` on 05.12 plus `00:00`-`02:00` on 06.12 merge into one interval `[[b+22h, b+26h]]`.
- [ ] AC5 [test] `fromJson` returns null for `null`, `"text"`, `5`, `{}` and `{"days" => "x"}` (check with `Test.assert(x == null)`).
- [ ] AC6 [test] `fromJson` skips bad entries without crashing, using one array whose only valid entry is 05.12 08:00-12:00. The array also holds a non-dictionary day (`5`), a day without `eventDate`, `eventDate` `"bad"` or `"aa.bb.cccc"`, `queues` that is not a dictionary, a queue list that is not an array, an interval item that is not a dictionary, `from` missing, `from` as the number `8`, and `to` `"abc"`. Result: `"d" == [b]` and `"o" == [[b+8h, b+12h]]`.
- [ ] AC7 [test] `fromText` on the JSON text of AC1 (written as a string literal with `\"`) returns the same `"o"` and `"d"`. Another queue's intervals in the same text (e.g. `"13.2"`) are not picked up.
- [ ] AC8 [test] `fromText` returns null for `null`, `5` and text without `"eventDate":"`. Text cut off mid-interval (ending in `"to":`) does not crash and keeps only the complete intervals before the cut.
- [ ] AC9 [build] The tests are in a new file `source/test/ScheduleParserTest.mc` that follows the `ScheduleTest.mc` pattern. Function names are unique and start with `scheduleParser`. `factory/check.sh` prints `RESULT: ALL PASSED`.

## Scope
New: `source/test/ScheduleParserTest.mc`. Changed: `source/Schedule.mc` (only the type guard in `fromText`).
Out of scope:
- any other parser changes (making `dayStart` take `now`, handling whitespace in the text fallback, or changing the single-queue fallback)
- `Fetcher.mc` and the UI
- README

## Risks
- Time zones and midnight: `dayStart` uses `Time.now()`/`Time.today()`, so tests must compare relative to `dayStart(...)` and never against fixed epochs. A run that straddles local midnight could flake; this is accepted.
- Memory: `Schedule` is `(:background :glance)`. The guard is a single `instanceof` check, and the tests are left out of release builds.
