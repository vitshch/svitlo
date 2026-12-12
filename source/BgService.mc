import Toybox.Application;
import Toybox.Background;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;

// Background process: every N minutes refreshes the schedule and, if needed, reminds about an outage.
(:background)
class BgService extends System.ServiceDelegate {
    var _fetcher;

    function initialize() {
        ServiceDelegate.initialize();
    }

    function onTemporalEvent() {
        _fetcher = new Fetcher(method(:onFetched));
        _fetcher.start();
    }

    function onFetched(code, res) {
        var now = Time.now().value();
        var out = {"c" => code, "ct" => now};
        if (res != null) {
            out["o"] = res["o"];
            out["d"] = res["d"];
            out["q"] = res["q"];
            var msg = checkChange(res, now);
            var rem = checkReminder(res["o"], now);
            if (rem != null) {
                out["r"] = rem[0];
                msg = (msg == null) ? rem[1] : msg + "\n" + rem[1];
            }
            if (msg != null) {
                Background.requestApplicationWake(msg);
            }
        }
        Background.exit(out);
    }

    // Compares the fresh schedule with the last one seen (key "base") and
    // returns a notification text if an already published day has changed
    // and/or a schedule for a new day (tomorrow or later) has appeared.
    function checkChange(res, now) {
        var base = null;
        try {
            base = Application.Storage.getValue(Schedule.BASE_KEY);
        } catch (e) {
            base = null;
        }
        // Remember the new schedule as the baseline even when notifications are off,
        // so turning them on later doesn't report old differences.
        try {
            Application.Storage.setValue(Schedule.BASE_KEY, {"o" => res["o"], "d" => res["d"], "q" => res["q"]});
        } catch (e) {
        }
        if (!(base instanceof Lang.Dictionary)) {
            return null;
        }
        if (base["q"] == null || !base["q"].toString().equals(res["q"].toString())) {
            return null;
        }
        var msg = null;
        if (Settings.changeNotifyOn()) {
            var day = Schedule.changedDay(base, res, now);
            if (day != null) {
                msg = Schedule.changeText(res["o"], day, now);
            }
        }
        if (Settings.newDayNotifyOn()) {
            var nd = checkNewDay(base, res, now);
            if (nd != null) {
                msg = (msg == null) ? nd : msg + "\n" + nd;
            }
        }
        return msg;
    }

    // Text about a newly published day, or null. Each day is announced only once,
    // even if the API drops it for a while and publishes it again.
    function checkNewDay(base, res, now) {
        var day = Schedule.newDay(base, res, now);
        if (day == null) {
            return null;
        }
        var done = null;
        try {
            done = Application.Storage.getValue(Schedule.NEW_KEY);
        } catch (e) {
            done = null;
        }
        if (done instanceof Lang.Number && done - day > -7200 && done - day < 7200) {
            return null;
        }
        try {
            Application.Storage.setValue(Schedule.NEW_KEY, day);
        } catch (e) {
        }
        return Schedule.newText(res["o"], day);
    }

    // Returns [start time of the outage just reminded about, message], or null
    function checkReminder(list, now) {
        if (!Settings.reminderOn()) {
            return null;
        }
        var st = Schedule.state(list, now);
        if (st[0] != 1) {
            return null;
        }
        // Reminder window is at least the update interval, so it is never missed
        var lead = Settings.remindMinutes();
        var upd = Settings.updateMinutes();
        var win = ((lead > upd) ? lead : upd) * 60;
        var diff = st[1] - now;
        if (diff <= 0 || diff > win) {
            return null;
        }
        var done = null;
        try {
            done = Application.Storage.getValue("rem");
        } catch (e) {
            done = null;
        }
        if (done != null && done == st[1]) {
            return null; // already reminded about this outage
        }
        try {
            Application.Storage.setValue("rem", st[1]);
        } catch (e) {
        }
        return [st[1],
                Txt.t("Вимкнення світла о ", "Power outage at ") + Schedule.hhmm(st[1]) +
                Txt.t(" (через ", " (in ") + Schedule.dur(diff) + ")"];
    }
}
