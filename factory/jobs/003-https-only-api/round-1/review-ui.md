VERDICT: PASS

## Findings
None. The only drawn change is one orange FONT_XTINY line on the list page (drawDays), shown only when apiUrl is non-empty and not https.

## Notes
- Visual language is reused: FONT_XTINY, COLOR_ORANGE (same as the "data is stale" and error lines), and the existing line() helper. The message is text, so meaning does not rely on colour alone. Orange on black has full contrast.
- Fit: "адресу API ігноровано" is about 21 chars in XTINY, roughly 190 px. It is drawn at y of about 47-68, where the chord is about 210 px wide, so it fits with little margin. A shorter Ukrainian string (e.g. "API: адресу ігноровано" is no shorter, so "адресу API проігноровано" should be avoided) would be safer. Keep the current wording.
- Vertical budget: the extra line costs one XTINY height (about 20 px). With the warning shown and 3-4 outage intervals on both days (two SMALL lines per day), the last day line can reach the bottom of the circle and clip. The "updated" footer is already hidden by the 93% guard. This only happens with a bad URL and a busy schedule, so it is not blocking. If you want to be safe, skip the "Графік, черга" header gap or drop y += 2 when the warning is shown.
- Hierarchy: the warning sits under the header and above Today, in orange. It is below the outage times in importance, but it is visible enough. The main screen is unchanged.
- The glance is unchanged.
