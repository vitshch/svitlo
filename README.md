# Svitlo: power outage schedule on Garmin Forerunner 255

A Connect IQ widget that shows the power outage schedule from `be-svitlo.oe.if.ua` for your queue (3.2 by default).

<p align="center">
  <img src="screen.png" alt="Main screen of the Svitlo widget on a Forerunner 255: queue 3.2, power on, next outage 18:30–21:00 tomorrow, schedule bars for today and tomorrow" width="360">
</p>



## Features

- **Glance** (the row in the widget list): "СВІТЛО Є · 18:30-21:00, за 2:15" (power on · next outage 18:30–21:00, in 2:15) or "НЕМАЄ СВІТЛА · до 21:00, ще 1:20" (power off · until 21:00, 1:20 left).
- **Main screen**: current status, the next outage, and schedule bars for today and tomorrow (red is an outage, the white tick is now, grey means the schedule hasn't been published yet).
- **Second page** (DOWN button): today's and tomorrow's intervals as text, plus the time of the last update.
- **Background refresh** every 15 min (can be changed to 30 or 60 min).
- **Stale data warning**: if the last successful update is more than three refresh intervals old (e.g. over 45 min with the 15 min interval), the glance's second line and the bottom line of the main screen show "дані застаріли" (data is stale) in orange. It goes away after the next successful refresh.
- **Reminder** before an outage (30 min ahead by default). The watch shows a notification with the outage time and offers to open the app. The reminder can be turned on and off in the menu.
- **Schedule change notification**: if the background refresh finds that the remaining outages for an already published day (today or tomorrow) have changed, the watch shows "Графік змінено (завтра): 08:00-12:00, 16:00-20:00" (schedule changed (tomorrow): …). A newly published day doesn't count as a change. Turned on by default; can be switched off in the menu or in Garmin Connect.
- **New schedule notification**: when the schedule for the next day (or a later one) is published, the watch shows "Новий графік (завтра): 08:00-12:00, 16:00-20:00" (new schedule (tomorrow): …). Each day is announced once. Turned on by default; can be switched off in the menu or in Garmin Connect.

## Buttons

| Button | Action |
|---|---|
| START | refresh now |
| UP / DOWN | switch page |
| Hold UP (menu) | choose the queue, turn the reminder on or off, change how far ahead it fires, change the refresh interval (15/30/60 min), turn schedule change and new schedule notifications on or off, refresh |
| BACK | exit |

## Building

1. Install **VS Code** and the **Connect IQ SDK Manager**: https://developer.garmin.com/connect-iq/sdk/
2. In the SDK Manager, download the latest SDK and the **Forerunner 255** device (or 255S / Music, depending on your model).
3. In VS Code, install the **Monkey C** extension (by Garmin).
4. `Ctrl+Shift+P` → **Monkey C: Generate a Developer Key** (only needed once).
5. Open this folder in VS Code (File → Open Folder).
6. **Test in the simulator:** press `F5` (Run → Start Debugging) and choose the `fr255` device.
   - Network requests in the simulator go through your computer's internet connection.
   - To test the background refresh: in the simulator, Simulation → Background Events → Temporal Event.
7. **Build for the watch:** `Ctrl+Shift+P` → **Monkey C: Build for Device** → `fr255` → choose an output folder. This produces `svitlo.prg`.

## Installing on the watch (without the store)

1. Connect the watch to your computer with the cable.
   - Windows: the watch shows up as a drive.
   - macOS: you need **OpenMTP** or Android File Transfer.
2. Copy `svitlo.prg` into the `GARMIN/APPS/` folder on the watch.
3. Disconnect the cable. The "Світло" widget will appear in the widget list (press UP or DOWN on the watch face). If you don't see it, add it: Settings → Appearance → Widgets (Glances) → Add.
4. **Open the widget once** (START on the glance). This starts the background refresh.

> The phone must be nearby and paired with the watch: the watch reaches the internet through the Garmin Connect app.

Settings (queue, reminder, schedule change and new schedule notifications, refresh interval, API address) are changed in Garmin Connect: Device → Connect IQ Apps → Світло → Settings. For apps sideloaded as a `.prg`, this entry may not appear. In that case, change the queue, reminder and refresh interval from the menu on the watch (hold UP → Queue). The menu offers queues 1.1–6.2; a different one can be set in `resources/properties/properties.xml` (then rebuild).

## Troubleshooting

| What you see | What to do |
|---|---|
| "Немає зв'язку з телефоном" (no connection to phone) | Check Bluetooth and that Garmin Connect is running on the phone. |
| "Невідомий формат даних" (unknown data format) | Your firmware can't parse the API response. Deploy the proxy from `proxy/worker.js` (instructions inside the file) and enter its address in the settings. |
| Type-checking errors during the build | In VS Code: Settings → "Monkey C: Type Check Level" → `Silent`, then build again. |
| Boxes instead of letters | The watch font has no Cyrillic. Switch the watch language to English and the texts will switch to English. |

## Structure

```
manifest.xml            — app description, permissions, supported watches
resources/              — icon, settings, strings
source/SvitloApp.mc     — entry point, background refresh registration
source/BgService.mc     — background process: schedule refresh + reminders
source/Fetcher.mc       — API request (JSON, with a plain-text fallback parser)
source/Schedule.mc      — parsing, storage, status calculation, formatting
source/SvitloGlance.mc  — glance
source/MainView.mc      — main screen and the list page
source/MainDelegate.mc  — buttons and menu
source/Settings.mc      — settings and texts (Ukrainian/English)
source/test/            — unit tests ((:test) functions, run with factory/check.sh)
proxy/worker.js         — optional Cloudflare proxy
factory/                — the software factory: board, backlog, dashboard, job records
.claude/                — the /factory skill and its agents
```

## Tests

`factory/check.sh` does a release build for `fr255`, then runs the unit tests in the Connect IQ
simulator, which it starts if needed. It prints `RESULT: ALL PASSED` on success.

## Software factory

New features can go through a small agent pipeline in Claude Code: `/factory <feature>` or
`/factory next` (the first item in `factory/backlog.md`). A spec-writer writes the spec. A builder
implements it on a `factory/<job-id>` branch. Four reviewers (security, UX, UI, code) check it in
parallel, and an approver merges it into `main` or escalates it to you (`/factory approve <job-id>`,
`/factory rework <job-id> <note>`). The loop is drawn and defined in
`.claude/skills/factory/SKILL.md`. To watch the factory: `cd factory && python3 -m http.server 8000`,
then open http://localhost:8000/dashboard.html.
