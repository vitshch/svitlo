VERDICT: PASS

## Findings
None.

## Notes
- AC6 deviates from the spec: the non-array queue list is tested in a second fromJson call. The builder's reason is correct, because a day with a valid date and a dictionary of queues is added to "d" before its list is checked. The deviation is documented in build.md and the behaviour is pinned.
- The guard at Schedule.mc:70 matches the spec. It is a single instanceof check, so it adds almost nothing to the memory use of background and glance.
- All 8 tests compute their expected epochs relative to dayStart. build.md shows RESULT: ALL PASSED with 12 tests.
- Arrays are compared with toString(), which is acceptable.
