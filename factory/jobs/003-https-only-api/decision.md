ESCALATE

Reason: check.sh could not be confirmed. Both builds pass, but the simulator test step hung twice with no output.

## Checks
- factory/check.sh: NOT CONFIRMED. Release build and test build were both `BUILD SUCCESSFUL`. The `== unit tests` step (monkeydo -> simulator on 127.0.0.1:1234) connected but printed nothing. Run 1 was stopped after about 6 minutes and run 2 after 5 minutes. No `RESULT:` line was printed. build.md reports `RESULT: ALL PASSED` (19 tests), but the gate rules do not allow trusting that. The hang looks like a simulator problem (simulator pid 27503, started 17:10), not a code problem. My orphaned runner processes were cleaned up. The simulator itself was left running.
- Reviews round 1: security PASS, ux PASS, ui PASS, code PASS.
- AC1 ✓ `isHttpsUrl` checks length > 8 and a lowercased `https://` prefix, and handles null. Test `settingsIsHttpsUrlChecksScheme` covers every value in the spec.
- AC2 ✓ `urlFrom` returns raw for https and `DEFAULT_URL` otherwise. Test `settingsUrlFromFallsBackToDefault` covers this.
- AC3 ✓ `urlIgnored` returns false for null and "", and true for any other non-https value. Test `settingsUrlIgnoredOnlyForCustomNonHttps` covers this.
- AC4 ✓ in code: `url()` is `Settings.urlFrom(Settings.get("apiUrl", null))`, and Fetcher.mc:17 is still the only use. The "check.sh passes" part is NOT confirmed, see above.
- AC5 ✓ The notice uses `Txt.t("адресу API ігноровано", "API address ignored")`, only in `MainView.drawDays`, and the README Troubleshooting row was added.
- AC6 manual (low risk; the notice shows only when the URL is bad): in the fr255 simulator, set `apiUrl` to `http://example.com`, refresh (should use the default server), then open the list page. Look for the orange line under the header, no overlap, and no clipping at the bottom with 3 or more intervals a day. Reset `apiUrl` and the line should be gone. Repeat with English.
- Scope: README.md, source/MainView.mc, source/Settings.mc, source/test/SettingsTest.mc. All four are in the spec. The manifest, default API URL, proxy/worker.js, monkey.jungle and factory/ are untouched. `DEFAULT_URL` is unchanged.

## For the human (ESCALATE only)
The code and reviews look ready to approve. The only blocker is that the gate could not run the unit tests itself, because the Connect IQ simulator hangs on `monkeydo -t`. Restart the simulator (quit ConnectIQ, then run `factory/check.sh` in `.worktrees/003-https-only-api`). If it prints `RESULT: ALL PASSED`, approve. Do the AC6 simulator check above at some point.

/factory approve 003-https-only-api  or  /factory rework 003-https-only-api <note>
