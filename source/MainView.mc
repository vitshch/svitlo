import Toybox.Communications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Time;
import Toybox.Timer;
import Toybox.WatchUi;

// Main screen. Page 0 — current state and schedule bars for today/tomorrow,
// page 1 — list of intervals as text.
class MainView extends WatchUi.View {
    var page = 0;
    var loading = false;
    var _fetcher = null;
    var _timer = null;
    // Give up on a request after this long (the server sometimes never answers)
    const TIMEOUT_MS = 30000;

    function initialize() {
        View.initialize();
    }

    function onShow() {
        var d = Schedule.load();
        var t = (d == null) ? null : d["ct"];
        if (t == null || Time.now().value() - t > 300) {
            refresh();
        }
    }

    function refresh() {
        if (loading) {
            return;
        }
        loading = true;
        _fetcher = new Fetcher(method(:onFetched));
        _fetcher.start();
        if (_timer == null) {
            _timer = new Timer.Timer();
        }
        _timer.start(method(:onTimeout), TIMEOUT_MS, false);
        WatchUi.requestUpdate();
    }

    function onTimeout() as Void {
        if (!loading) {
            return;
        }
        Communications.cancelAllRequests();
        loading = false;
        Schedule.store(-300, null, null);
        WatchUi.requestUpdate();
    }

    function onFetched(code, res) {
        if (_timer != null) {
            _timer.stop();
        }
        loading = false;
        if (!Schedule.isCurrent(res)) {
            refresh(); // queue changed during the request, load the new one
            return;
        }
        Schedule.store(code, res, null);
        WatchUi.requestUpdate();
    }

    function flip() {
        page = 1 - page;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc) {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        var d = Schedule.load();
        if (page == 0) {
            drawMain(dc, d);
        } else {
            drawDays(dc, d);
        }
    }

    // Centered text; returns the y below it
    function line(dc, y, font, color, s) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(dc.getWidth() / 2, y, font, s, Graphics.TEXT_JUSTIFY_CENTER);
        return y + dc.getFontHeight(font);
    }

    function drawMain(dc, d) {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var now = Time.now().value();
        var today = Time.today().value();
        var list = (d == null) ? null : d["o"];

        var y = h / 10;
        y = line(dc, y, Graphics.FONT_XTINY, Graphics.COLOR_LT_GRAY,
                 Txt.t("Черга ", "Queue ") + Settings.queue() + (loading ? " ..." : ""));

        if (list == null) {
            y = line(dc, h * 2 / 5, Graphics.FONT_SMALL, Graphics.COLOR_WHITE,
                     loading ? Txt.t("Завантаження", "Loading") : Txt.t("Немає даних", "No data"));
            if (!loading && d != null) {
                y = line(dc, y, Graphics.FONT_XTINY, Graphics.COLOR_ORANGE, Schedule.errText(d["c"]));
            }
            if (!loading) {
                line(dc, y, Graphics.FONT_XTINY, Graphics.COLOR_LT_GRAY, Txt.t("START - оновити", "START - refresh"));
            }
            return;
        }

        var st = Schedule.state(list, now);
        if (st[0] == 2) {
            y = line(dc, y, Graphics.FONT_MEDIUM, Graphics.COLOR_RED, Txt.t("НЕМАЄ СВІТЛА", "POWER OFF"));
            y = line(dc, y, Graphics.FONT_SMALL, Graphics.COLOR_WHITE,
                     Txt.t("до ", "until ") + Schedule.hhmmEnd(st[2]));
            y = line(dc, y, Graphics.FONT_TINY, Graphics.COLOR_LT_GRAY,
                     Txt.t("ще ", "for ") + Schedule.dur(st[2] - now));
        } else if (st[0] == 1) {
            y = line(dc, y, Graphics.FONT_MEDIUM, Graphics.COLOR_GREEN, Txt.t("СВІТЛО Є", "POWER ON"));
            y = line(dc, y, Graphics.FONT_SMALL, Graphics.COLOR_WHITE,
                     Schedule.hhmm(st[1]) + " - " + Schedule.hhmmEnd(st[2]));
            var sub;
            if (st[1] >= today + Schedule.DAY) {
                sub = Txt.t("вимкнення завтра", "outage tomorrow");
            } else {
                sub = Txt.t("вимк. через ", "off in ") + Schedule.dur(st[1] - now);
            }
            y = line(dc, y, Graphics.FONT_TINY, Graphics.COLOR_LT_GRAY, sub);
        } else {
            y = line(dc, y, Graphics.FONT_MEDIUM, Graphics.COLOR_GREEN, Txt.t("СВІТЛО Є", "POWER ON"));
            y = line(dc, y, Graphics.FONT_SMALL, Graphics.COLOR_WHITE, Txt.t("без вимкнень", "no outages"));
            y = line(dc, y, Graphics.FONT_TINY, Graphics.COLOR_LT_GRAY, Txt.t("у графіку", "scheduled"));
        }

        // Daily bars: green — power on, red — outage, gray — schedule not published yet
        var bx = w * 15 / 100;
        var bw = w - 2 * bx;
        var bh = h / 26;
        y += h / 40;
        y = line(dc, y, Graphics.FONT_XTINY, Graphics.COLOR_LT_GRAY, Txt.t("сьогодні", "today"));
        drawBar(dc, d, list, today, bx, y, bw, bh, now);
        y += bh + 2;
        y = line(dc, y, Graphics.FONT_XTINY, Graphics.COLOR_LT_GRAY, Txt.t("завтра", "tomorrow"));
        drawBar(dc, d, list, today + Schedule.DAY, bx, y, bw, bh, now);
        y += bh + 3;

        if (y + dc.getFontHeight(Graphics.FONT_XTINY) < h * 93 / 100) {
            drawUpdated(dc, y, d, now);
        }
    }

    function drawBar(dc, d, list, d0, x, y, bw, bh, now) {
        var d1 = d0 + Schedule.DAY;
        if (!Schedule.hasDay(d, d0)) {
            dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x, y, bw, bh);
            return;
        }
        dc.setColor(Graphics.COLOR_DK_GREEN, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x, y, bw, bh);
        dc.setColor(Graphics.COLOR_RED, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < list.size(); i++) {
            var s = list[i][0];
            var e = list[i][1];
            if (s < d0) { s = d0; }
            if (e > d1) { e = d1; }
            if (e > s) {
                var x1 = x + (s - d0) * bw / Schedule.DAY;
                var x2 = x + (e - d0) * bw / Schedule.DAY;
                dc.fillRectangle(x1, y, (x2 - x1 < 1) ? 1 : x2 - x1, bh);
            }
        }
        // tick marks at 6/12/18 h
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        for (var k = 1; k < 4; k++) {
            var tx = x + k * bw / 4;
            dc.drawLine(tx, y, tx, y + bh);
        }
        // current time
        if (now >= d0 && now < d1) {
            var nx = x + (now - d0) * bw / Schedule.DAY;
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(nx - 1, y - 3, 3, bh + 6);
        }
    }

    function drawUpdated(dc, y, d, now) {
        if (d == null) {
            return;
        }
        var t = d["t"];
        var c = d["c"];
        // The stale warning wins over an error text: trust in the schedule matters more
        if (Schedule.isStale(t, now, Settings.updateMinutes())) {
            line(dc, y, Graphics.FONT_XTINY, Graphics.COLOR_ORANGE, Txt.t("дані застаріли", "data is stale"));
        } else if (c != null && c != 200 && d["ct"] != null && (t == null || d["ct"] > t)) {
            line(dc, y, Graphics.FONT_XTINY, Graphics.COLOR_ORANGE, Schedule.errText(c));
        } else if (t != null) {
            line(dc, y, Graphics.FONT_XTINY, Graphics.COLOR_LT_GRAY, Txt.t("оновлено ", "updated ") + Schedule.hhmm(t));
        }
    }

    function drawDays(dc, d) {
        var h = dc.getHeight();
        var today = Time.today().value();
        var list = (d == null) ? null : d["o"];
        var y = h / 10;
        y = line(dc, y, Graphics.FONT_XTINY, Graphics.COLOR_LT_GRAY,
                 Txt.t("Графік, черга ", "Schedule, queue ") + Settings.queue());

        for (var k = 0; k < 2; k++) {
            var d0 = today + k * Schedule.DAY;
            var d1 = d0 + Schedule.DAY;
            y += 2;
            y = line(dc, y, Graphics.FONT_TINY, Graphics.COLOR_WHITE,
                     (k == 0) ? Txt.t("Сьогодні", "Today") : Txt.t("Завтра", "Tomorrow"));
            if (list == null || !Schedule.hasDay(d, d0)) {
                y = line(dc, y, Graphics.FONT_XTINY, Graphics.COLOR_DK_GRAY,
                         Txt.t("графік ще не оприлюднено", "not published yet"));
                continue;
            }
            var parts = [];
            for (var i = 0; i < list.size(); i++) {
                var s = list[i][0];
                var e = list[i][1];
                if (e > d0 && s < d1) {
                    if (s < d0) { s = d0; }
                    if (e > d1) { e = d1; }
                    parts.add(Schedule.hhmm(s) + "-" + Schedule.hhmmEnd(e));
                }
            }
            if (parts.size() == 0) {
                y = line(dc, y, Graphics.FONT_XTINY, Graphics.COLOR_GREEN, Txt.t("без вимкнень", "no outages"));
            }
            // two intervals per line
            for (var j = 0; j < parts.size(); j += 2) {
                var s2 = parts[j];
                if (j + 1 < parts.size()) {
                    s2 = s2 + ", " + parts[j + 1];
                }
                y = line(dc, y, Graphics.FONT_SMALL, Graphics.COLOR_RED, s2);
            }
        }
        y += 4;
        if (y + dc.getFontHeight(Graphics.FONT_XTINY) < h * 93 / 100) {
            drawUpdated(dc, y, d, Time.now().value());
        }
    }
}
