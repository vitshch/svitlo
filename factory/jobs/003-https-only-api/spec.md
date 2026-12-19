# Only use https API addresses

## Goal
The app only sends requests to an `https://` address, so a mistyped or `http://` API address in the settings cannot send the queue over plain HTTP. If the address is not https, the app uses the default address and says so on the list page, so the user knows why their custom address (for example, a proxy) is not used.
Reading chosen: an empty setting means "not set" and falls back without a notice. Any other non-https value counts as an ignored custom address.

## Behaviour
1. `Settings.url()` reads `apiUrl`. If it is a valid https address, it is used as it is. Otherwise `Settings.DEFAULT_URL` is used. This applies to the app, the background and the glance, because all of them get the address only through `Fetcher` -> `Settings.url()`.
2. Valid https address: a String longer than 8 characters whose first 8 characters, lowercased, are `https://`. So `HTTPS://x.dev/q` is valid, and `http://…`, `ftp://…`, `be-svitlo.oe.if.ua` and `https://` alone are not.
3. A custom address is ignored when the setting is not null, not an empty string, and not a valid https address.
4. List page (`MainView.drawDays`): when the address is ignored, draw one extra line right under the "Графік, черга …" header, in `FONT_XTINY`, `COLOR_ORANGE`:
   "адресу API ігноровано" / "API address ignored". The rest of the page moves down by one line. The existing check still decides whether the bottom "updated" line fits.
5. The main page and the glance do not change.
6. README: add a Troubleshooting row. What you see: "Адресу API ігноровано" (API address ignored). What to do: "The API address in the settings must start with https://. Until then the default address is used."

## Acceptance criteria
- [ ] AC1 [test] `Settings.isHttpsUrl(s)` returns true for `"https://be-svitlo.oe.if.ua/schedule-by-queue"`, `"https://my.workers.dev"` and `"HTTPS://x.dev/q"`. It returns false for `"http://x.dev"`, `"https://"`, `"x.dev"`, `""` and `null`.
- [ ] AC2 [test] `Settings.urlFrom(raw)` returns `raw` for a valid https address. It returns `Settings.DEFAULT_URL` for `null`, `""`, `"http://x.dev"` and `"ftp://x.dev"`.
- [ ] AC3 [test] `Settings.urlIgnored(raw)` returns true for `"http://x.dev"` and `"abc"`. It returns false for `null`, `""` and any valid https address.
- [ ] AC4 [build] `Settings.url()` is `Settings.urlFrom(Settings.get("apiUrl", null))` or does the same thing. `Fetcher` still gets its address only from `Settings.url()`. The new tests are in `source/test/SettingsTest.mc`. `factory/check.sh` prints `RESULT: ALL PASSED`.
- [ ] AC5 [build] The notice text uses `Txt.t("адресу API ігноровано", "API address ignored")` and appears only in `drawDays`. The README has the new Troubleshooting row.
- [ ] AC6 [manual] Simulator, fr255. Steps:
  1. Set `apiUrl` to `http://example.com` (File -> Edit Persistent Storage -> Edit Application.Properties data) and restart the app.
  2. Press START. The refresh should succeed against the default server, with no network error.
  3. Press DOWN. The orange line should appear under the header, and the text below should not overlap it.
  4. Set `apiUrl` back to the default. The line should be gone.
  5. Repeat with the watch language set to English.

## Scope
Files: `source/Settings.mc`, `source/MainView.mc`, `source/test/SettingsTest.mc` (new), `README.md`.
Out of scope:
- `Fetcher.mc`, `BgService.mc`, `SvitloGlance.mc` and the main page.
- Settings XML and resources.
- Validating the host or path, and checking the request's response code or certificate.
- Rewriting the user's setting.
- Showing the notice anywhere else, such as a menu item or a notification.

## Risks
- `Settings` is in the background and glance build. Keep the helpers small: no new globals and no caching. They use only String functions (`length`, `substring`, `toLower`).
- `Application.Properties.getValue` may return a non-String value. Call `toString()` on any non-null value before checking it.
- Round screen: the list page is about one line closer to its bottom limit. With three or more intervals a day, the "updated" line may be hidden. This is acceptable, but the manual check in AC6 must confirm that nothing overlaps.
