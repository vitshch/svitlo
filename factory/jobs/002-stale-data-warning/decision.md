APPROVE

Reason: Stale warning matches the spec, 16/16 tests pass, all four reviews PASS, the diff stays in the five scoped files.

## Checks
- factory/check.sh: ALL PASSED (16 tests, 4 new in source/test/StaleTest.mc), run by the gate in the worktree. Release build for fr255 and test build both succeeded.
- Reviews round 1: security PASS, ux PASS, ui PASS, code PASS
- AC1 ✓ `staleNullTimeIsNotStale`: a null t is never stale.
- AC2 ✓ `staleAfterThreeIntervalsOf15`: +2700 gives false, +2701 gives true.
- AC3 ✓ `staleAfterThreeIntervalsOf60And30`: the 60 min boundary is exact, and 30 min at +5401 gives true.
- AC4 ✓ `staleClockMovedBackIsNotStale`: when now < t, the result is false.
- AC5 ✓ check.sh printed RESULT: ALL PASSED. The tests are in the new source/test/StaleTest.mc.
- AC6 ✓ SvitloGlance.mc:49 and MainView.mc:196 both call `Schedule.isStale(..., Settings.updateMinutes())`. MainView.mc has no `3600` left. Settings is `(:background :glance)`, so the glance can call it.
- AC7 ✓ The only two uses are exactly `Txt.t("дані застаріли", "data is stale")`.
- AC8 manual (low risk): in the fr255 simulator, check English and Ukrainian with the refresh interval at 15 min and the clock moved forward more than 45 min. The glance's line 2 should show the stale text in orange and line 1 should not change. On main page 0, the bottom line should show the orange text fully inside the round screen. After a successful refresh with START, "оновлено HH:MM" should come back in grey.
- Scope: README.md, source/Schedule.mc, source/SvitloGlance.mc, source/MainView.mc and the new source/test/StaleTest.mc. All are listed in the spec. The diff does not touch manifest.xml, the default URL, proxy/worker.js, monkey.jungle or factory/. Glance memory cost is one small function and one local variable, with no new class or storage key.
- Non-blocking notes for later: the security review suggests guarding `t instanceof Number` in isStale. The ux review notes that the stale text hides the error reason on the main screen, which the spec accepts.
