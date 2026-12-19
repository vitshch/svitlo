# Stale data warning

## Goal
When the last successful update (`d["t"]` in storage) is older than three refresh intervals,
the glance and the main screen say the schedule may be out of date, so nobody trusts an old schedule.
Reading: "refresh interval" is the current `Settings.updateMinutes()` (15/30/60). On the main screen, the bottom status line shows the warning.

## Behaviour
1. New pure helper in `Schedule` (module is already `(:background :glance)`):
   `Schedule.isStale(t, now, intervalMin)` returns `true` only when `t != null` and
   `now - t > 3 * intervalMin * 60` (strictly greater). If `t` is null, or `now < t` (clock moved back), it returns `false`.
2. Glance (`SvitloGlance.onUpdate`): when a schedule exists (`list != null`) and
   `Schedule.isStale(d["t"], now, Settings.updateMinutes())`, line 1 stays as it is now
   (status text and colour). Line 2 is replaced by
   "дані застаріли" / "data is stale", drawn in `COLOR_ORANGE`. When there is no schedule, the glance does not change ("відкрийте для оновлення").
3. Main screen (`MainView.drawUpdated`, used on both pages): if the data is stale, the line reads
   "дані застаріли" / "data is stale" in `COLOR_ORANGE`. This takes precedence over both the
   error text and "оновлено HH:MM". If the data is not stale, the line behaves as it does today (error text, or
   "оновлено HH:MM"). The old fixed `3 * 3600` orange threshold is removed; the colour is then always `COLOR_LT_GRAY`.
4. The warning goes away as soon as a successful refresh (foreground or background) updates `t`.
5. README.md, Features: add one bullet about the stale warning (texts in both languages, the three-intervals rule).

## Acceptance criteria
- [ ] AC1 [test] `Schedule.isStale(null, 100000, 15)` is false.
- [ ] AC2 [test] With intervalMin 15 and t = 100000: now = t + 2700 → false (exactly 3 intervals); now = t + 2701 → true.
- [ ] AC3 [test] With intervalMin 60: now = t + 3*3600 → false, t + 3*3600 + 1 → true; with intervalMin 30, now = t + 5400 + 1 → true.
- [ ] AC4 [test] `now < t` (e.g. now = t - 10000) → false.
- [ ] AC5 [build] `factory/check.sh` prints `RESULT: ALL PASSED`; the tests are in a new `source/test/StaleTest.mc` or in `ScheduleTest.mc`.
- [ ] AC6 [build] `SvitloGlance.mc` and `MainView.drawUpdated` both call `Schedule.isStale(..., Settings.updateMinutes())`, and neither hardcodes a stale threshold (no `3 * 3600` left in `MainView.mc`).
- [ ] AC7 [build] New strings use `Txt.t("дані застаріли", "data is stale")` exactly.
- [ ] AC8 [manual] Simulator, fr255, English and Ukrainian. Load a schedule, then advance the simulator time (or set the refresh interval to 15 min and move the clock forward by more than 45 min with the phone disconnected). The glance's line 2 should show the orange stale text with line 1 unchanged. Main page 0 should show the orange stale text on the bottom line, fully visible inside the round screen. Pressing START with the connection back should bring back "оновлено HH:MM" in grey.

## Scope
Files: `source/Schedule.mc` (add `isStale`), `source/SvitloGlance.mc`, `source/MainView.mc`
(`drawUpdated`), `source/test/` (tests), `README.md` (Features).
Out of scope: no new setting for the threshold, no notification when data goes stale, no change to the background
refresh or the fetch logic, no date/age in the warning (e.g. "2 год тому"), and no layout changes
to the main screen beyond the bottom line text and colour.

## Risks
- Glance memory: `isStale` is a few arithmetic ops in an existing `(:glance)` module. Add no new
  class, string table or storage key.
- Time: compare epoch seconds only, so time zones and midnight have no effect. A clock moved back is handled by AC4.
- On page 1 the bottom line may be skipped when there is not enough room (existing behaviour). Page 0 must still show it (AC8).
- When stale, the error text (e.g. "Немає зв'язку з телефоном") is hidden on the main screen; this is accepted
  because the stale warning matters more for trust.
