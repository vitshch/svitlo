# Backlog

`/factory next` runs the first unchecked item and checks it off with its job id.
Add one feature per line; write it the way you would explain it to a colleague.

- [x] Unit tests for Schedule.fromJson and Schedule.fromText: the plain API array, the proxy's {"days": [...]} wrapper, a queue that is missing from the response, an interval that crosses midnight, and malformed input (wrong types, missing fields) returning null or skipping the entry instead of crashing. → 001-schedule-parser-tests
- [x] Stale data warning: when the last successful update is older than three refresh intervals, the glance and the main screen show that the schedule may be out of date ("дані застаріли" / "data is stale"), so nobody trusts an old schedule. → 002-stale-data-warning
- [x] Only use https API addresses: if the apiUrl setting is not an https:// URL, Settings.url() falls back to the default address, and the list page says the custom address was ignored. → 003-https-only-api
- [ ] Power-back notification: when the background refresh sees that an outage has just ended, notify "Світло мало повернутися" / "Power should be back". On by default; can be switched off in the watch menu and in Garmin Connect.
