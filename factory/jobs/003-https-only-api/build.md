# Build: Only use https API addresses

## Pass 1
Summary: `Settings.url()` now returns `Settings.urlFrom(Settings.get("apiUrl", null))`, which uses
the setting only when `Settings.isHttpsUrl` accepts it (longer than 8 chars, first 8 lowercased
equal `https://`) and otherwise falls back to `DEFAULT_URL`. `Settings.urlIgnored(raw)` is true for
any non-null, non-empty, non-https value; `MainView.drawDays` then draws an orange FONT_XTINY line
"адресу API ігноровано" / "API address ignored" under the header, moving the rest down. README has a
new Troubleshooting row. Helpers call `toString()` on non-null values and add no globals or caching.
Commits:
b330447 Use only https API addresses, with unit tests
d2dd67f Show ignored API address notice on the list page
3b562bd Document the ignored API address notice in README
Files:
source/Settings.mc
source/test/SettingsTest.mc
source/MainView.mc
README.md

### Acceptance criteria
- [x] AC1: test `settingsIsHttpsUrlChecksScheme`
- [x] AC2: test `settingsUrlFromFallsBackToDefault`
- [x] AC3: test `settingsUrlIgnoredOnlyForCustomNonHttps`
- [x] AC4: Settings.mc `url()` is `Settings.urlFrom(Settings.get("apiUrl", null))`; Fetcher.mc:17 is unchanged and still the only source (`_url = Settings.url()`); tests in source/test/SettingsTest.mc; check.sh passes
- [x] AC5: MainView.mc `drawDays` (right after the header line) uses `Txt.t("адресу API ігноровано", "API address ignored")`, the only use of the text; README Troubleshooting row added
- [ ] AC6 [manual]: in the fr255 simulator set `apiUrl` to `http://example.com`, restart, press START (refresh should succeed against the default server), press DOWN (orange line under the header, nothing overlaps, including the "updated" line when it fits); set `apiUrl` back to the default (line gone); repeat with English watch language

### factory/check.sh
```
RESULTS
Test:                                   Status:
scheduleParserJsonPlainArray            PASS
scheduleParserJsonDaysWrapper           PASS
scheduleParserJsonMissingQueue          PASS
scheduleParserJsonCrossesMidnight       PASS
scheduleParserJsonRejectsBadTop         PASS
scheduleParserJsonSkipsBadEntries       PASS
scheduleParserTextMatchesJson           PASS
scheduleParserTextRejectsBadInput       PASS
scheduleHmParsesTimes                   PASS
scheduleNormalizeSortsAndMerges         PASS
scheduleAddIntervalCrossesMidnight      PASS
scheduleStateFindsCurrentAndNext        PASS
settingsIsHttpsUrlChecksScheme          PASS
settingsUrlFromFallsBackToDefault       PASS
settingsUrlIgnoredOnlyForCustomNonHttps PASS
staleNullTimeIsNotStale                 PASS
staleAfterThreeIntervalsOf15            PASS
staleAfterThreeIntervalsOf60And30       PASS
staleClockMovedBackIsNotStale           PASS
Ran 19 tests

PASSED (passed=19, failed=0, errors=0)
RESULT: ALL PASSED
```
