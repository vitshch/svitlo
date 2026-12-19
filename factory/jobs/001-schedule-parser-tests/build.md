# Build: Schedule parser tests

## Pass 1
Note on AC6: the spec asks for one array with `"d" == [b]` that also holds "a queue list that is not an array". That cannot be done with the current code. Any day with a valid date and a dictionary of queues is added to `"d"` before its list is checked, so such a day adds a second `b`. The test checks everything else in the single array as specified. It then checks the non-array queue list in a second `fromJson` call in the same test, expecting `"d" == [b]` and an empty `"o"`. The parser was not changed.

Summary: Added `source/test/ScheduleParserTest.mc` with 8 tests that fix the current behaviour of `Schedule.fromJson` and `Schedule.fromText`: the plain array, the `{"days"}` wrapper, the missing-queue branches, crossing midnight, bad top-level input, skipping bad entries, the text fallback (including that `"13.2"` is not taken for `"3.2"`) and cut-off text. The only code change is the guard on the first line of `fromText`, so input that is not a string returns null instead of crashing. Arrays are compared with `toString()` because `assertEqual` on arrays compares references. Expected epochs are relative to `dayStart("05.12.2026")`.
Commits:
e259817 Return null from fromText for non-string input
13a7fb0 Add unit tests for the schedule JSON and text parsers
Files:
source/Schedule.mc
source/test/ScheduleParserTest.mc

### Acceptance criteria
- [x] AC1: test `scheduleParserJsonPlainArray` (also checks `dayStart("06.12.2026") - b == 86400`)
- [x] AC2: test `scheduleParserJsonDaysWrapper`
- [x] AC3: test `scheduleParserJsonMissingQueue` (several queues give an empty `"o"` with the day in `"d"`; a single `"5.1"` queue is used)
- [x] AC4: test `scheduleParserJsonCrossesMidnight` (22:00-02:00, and 22:00-24:00 plus 00:00-02:00 merged)
- [x] AC5: test `scheduleParserJsonRejectsBadTop`
- [x] AC6: test `scheduleParserJsonSkipsBadEntries` (the non-array queue list is checked in a second call; see the note above)
- [x] AC7: test `scheduleParserTextMatchesJson` (`"13.2"` comes before `"3.2"` in the same day, and is the only queue on 06.12)
- [x] AC8: test `scheduleParserTextRejectsBadInput` (null, `5`, text without `"eventDate":"`, text cut off after `"to":`); guard at Schedule.mc:70
- [x] AC9: new file `source/test/ScheduleParserTest.mc`, every function name starts with `scheduleParser`, and `factory/check.sh` prints `RESULT: ALL PASSED`

### factory/check.sh
```
RESULTS
Test:                               Status:
scheduleParserJsonPlainArray        PASS
scheduleParserJsonDaysWrapper       PASS
scheduleParserJsonMissingQueue      PASS
scheduleParserJsonCrossesMidnight   PASS
scheduleParserJsonRejectsBadTop     PASS
scheduleParserJsonSkipsBadEntries   PASS
scheduleParserTextMatchesJson       PASS
scheduleParserTextRejectsBadInput   PASS
scheduleHmParsesTimes               PASS
scheduleNormalizeSortsAndMerges     PASS
scheduleAddIntervalCrossesMidnight  PASS
scheduleStateFindsCurrentAndNext    PASS
Ran 12 tests

PASSED (passed=12, failed=0, errors=0)
RESULT: ALL PASSED
```
