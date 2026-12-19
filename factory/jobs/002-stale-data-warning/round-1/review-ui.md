VERDICT: PASS

## Findings
None.

## Notes
- The main screen stale text reuses the existing bottom line (FONT_XTINY, centered, same y). "дані застаріли" (14 chars) is shorter than "оновлено HH:MM" and the error texts, so it fits where they already fit.
- Glance line 2 uses the same FONT_XTINY, left-aligned. It is short, so truncation is not a risk. Line 1 (the status) is unchanged. COLOR_ORANGE is a full-contrast value on black.
- Orange is now used for both stale and error text on the main screen. The wording tells them apart, so meaning does not rest on colour alone.
- Taste: on the glance, orange (stale) can look close to red (outage) in sunlight. The text still carries the meaning, so this is not blocking.
