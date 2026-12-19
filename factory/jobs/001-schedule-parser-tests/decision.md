APPROVE

Reason: Tests only plus one instanceof guard in fromText; check.sh passes (12 tests), all 4 reviews PASS, AC6 split is a correct, documented fix of a spec inconsistency.

## Checks
- factory/check.sh: ALL PASSED (12 tests, 8 new), run by the gate just now in the worktree at 13a7fb0, exit 0
- Reviews round 1: security PASS, ux PASS, ui PASS, code PASS
- AC1 ✓ `scheduleParserJsonPlainArray`: d == [b, b+86400], o == [[b+8h,b+12h],[b+16h,b+20h]]; also asserts dayStart(06.12) - b == 86400
- AC2 ✓ `scheduleParserJsonDaysWrapper`: same result via {"days" => ...}
- AC3 ✓ `scheduleParserJsonMissingQueue`: two other queues give the day in d and an empty o; a single "5.1" queue gives [[b+8h,b+10h]]
- AC4 ✓ `scheduleParserJsonCrossesMidnight`: 22:00-02:00 -> [[b+22h,b+26h]]; 22:00-24:00 + 00:00-02:00 next day merge into the same interval
- AC5 ✓ `scheduleParserJsonRejectsBadTop`: null, "text", 5, {}, {"days" => "x"} all give null (checked with Test.assert(x == null))
- AC6 ✓ with a documented deviation, `scheduleParserJsonSkipsBadEntries`: every bad entry the spec lists is in one array, and the result is d == [b], o == [[b+8h,b+12h]]. The exception is the "queue list not an array" case, which is checked in a second call (d == [b], o empty). I checked Schedule.mc:50: `dayList.add(base)` runs before the array check on the list. A single array cannot give d == [b] in that case unless the parser changes, and the spec rules that out. So this is a spec slip, and the builder's split is correct. The intent (skip bad data without crashing) is met.
- AC7 ✓ `scheduleParserTextMatchesJson`: the text result matches the JSON result; "13.2" intervals are not taken for "3.2"
- AC8 ✓ `scheduleParserTextRejectsBadInput`: null, 5, and text without eventDate give null; text cut off after `"to":` keeps only the complete 08:00-12:00 interval
- AC9 ✓ new file source/test/ScheduleParserTest.mc follows the ScheduleTest.mc pattern; all 8 function names are unique and start with `scheduleParser`; check.sh prints RESULT: ALL PASSED
- No [manual] criteria.
- Scope: source/Schedule.mc (+1 line, the instanceof guard at the start of fromText, as specified) and source/test/ScheduleParserTest.mc (new, 161 lines, test-only). Untouched: manifest.xml, the default API URL, proxy/worker.js, monkey.jungle, factory/. The only caller of fromText (Fetcher.mc) already handles a null result, according to the security review.
- Follow-up idea from the security review (not part of this job): add a range check for day, month and year in `dayStart` before `Gregorian.moment`.
