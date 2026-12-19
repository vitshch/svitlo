VERDICT: PASS

## Findings
None.

## Notes
- isStale matches the spec (null, clock-back, strict >). Tests cover AC1-AC4 with exact boundaries; build.md shows ALL PASSED.
- Settings is (:background :glance), so updateMinutes() is available in the glance. Glance and MainView use Txt.t with the exact strings; no `3 * 3600` left.
- AC8 is manual and not verified by code review.
- Main screen shows the stale warning even when d["o"] is empty, since drawUpdated only checks t. This is consistent with the spec.
