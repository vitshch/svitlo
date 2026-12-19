# Build: Stale data warning

## Pass 1
Summary: Added the pure helper `Schedule.isStale(t, now, intervalMin)`. It returns true only when t is not null, now >= t, and now - t > 3 * intervalMin * 60.
The glance keeps line 1 and replaces line 2 with "дані застаріли" / "data is stale" in orange when a schedule exists and is stale. `MainView.drawUpdated` shows the same text in orange before checking for an error or "оновлено HH:MM".
The fixed `3 * 3600` orange threshold is gone, so "оновлено HH:MM" is always light grey. Both callers pass `Settings.updateMinutes()`.
The warning clears once `t` changes after a successful refresh. No fetch or background code changed. README Features has one new bullet.
Commits:
dc71b96 Add Schedule.isStale helper with unit tests
83da976 Show stale data warning on the glance and main screen
077dfeb Document the stale data warning in README
Files:
source/Schedule.mc
source/test/StaleTest.mc
source/SvitloGlance.mc
source/MainView.mc
README.md

### Acceptance criteria
- [x] AC1: test `staleNullTimeIsNotStale`
- [x] AC2: test `staleAfterThreeIntervalsOf15`
- [x] AC3: test `staleAfterThreeIntervalsOf60And30`
- [x] AC4: test `staleClockMovedBackIsNotStale`
- [x] AC5: `factory/check.sh` prints `RESULT: ALL PASSED`; tests are in the new `source/test/StaleTest.mc`
- [x] AC6: SvitloGlance.mc:49 and MainView.mc:196 call `Schedule.isStale(..., Settings.updateMinutes())`; no `3 * 3600` left in MainView.mc
- [x] AC7: SvitloGlance.mc:50 and MainView.mc:197 use `Txt.t("дані застаріли", "data is stale")`
- [ ] AC8 [manual]: Simulator, fr255, in English and in Ukrainian. Load a schedule, then set the refresh interval to 15 min and move the clock forward by more than 45 min with the phone disconnected. Glance: line 1 is unchanged and line 2 shows the stale text in orange. Main page 0: the bottom line shows the stale text in orange, fully inside the round screen. Reconnect and press START: "оновлено HH:MM" comes back in grey.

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
staleNullTimeIsNotStale             PASS
staleAfterThreeIntervalsOf15        PASS
staleAfterThreeIntervalsOf60And30   PASS
staleClockMovedBackIsNotStale       PASS
Ran 16 tests

PASSED (passed=16, failed=0, errors=0)
RESULT: ALL PASSED
```
