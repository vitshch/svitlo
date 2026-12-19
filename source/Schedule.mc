import Toybox.Application;
import Toybox.Lang;
import Toybox.Time;
import Toybox.Time.Gregorian;

// API response parsing, storage and helper functions.
//
// Internal result format:
//   { "o" => [[startEpoch, endEpoch], ...],   // outage intervals, sorted and merged
//     "d" => [dayStartEpoch, ...] }           // days for which a schedule is published
//
// Format in Storage (key "sched"):
//   { "o", "d" — as above; "t" — time of the last successful update;
//     "c" — code of the last attempt; "ct" — time of the last attempt;
//     "q" — queue the schedule was loaded for }
(:background :glance)
module Schedule {
    const KEY = "sched";
    // Last schedule seen by the app (foreground or background), used to detect changes
    const BASE_KEY = "base";
    // Start of the last day announced as newly published
    const NEW_KEY = "newd";
    const DAY = 86400;

    // ---------- Parsing ----------

    // JSON response: array of days (as the API returns) or {"days": [...]} (via the proxy)
    function fromJson(data, queue) {
        var days = null;
        if (data instanceof Lang.Array) {
            days = data;
        } else if (data instanceof Lang.Dictionary) {
            days = data["days"];
        }
        if (!(days instanceof Lang.Array)) {
            return null;
        }
        var out = [];
        var dayList = [];
        for (var i = 0; i < days.size(); i++) {
            var day = days[i];
            if (!(day instanceof Lang.Dictionary)) {
                continue;
            }
            var base = Schedule.dayStart(day["eventDate"]);
            var queues = day["queues"];
            if (base == null || !(queues instanceof Lang.Dictionary)) {
                continue;
            }
            dayList.add(base);
            var list = queues[queue];
            if (list == null && queues.size() == 1) {
                list = queues.values()[0];
            }
            if (!(list instanceof Lang.Array)) {
                continue;
            }
            for (var j = 0; j < list.size(); j++) {
                var it = list[j];
                if (it instanceof Lang.Dictionary) {
                    Schedule.addInterval(out, base, it["from"], it["to"]);
                }
            }
        }
        return {"o" => Schedule.normalize(out), "d" => dayList};
    }

    // Fallback: response as text, parsed by substring search
    function fromText(text, queue) {
        if (!(text instanceof Lang.String)) { return null; }
        var key = "\"eventDate\":\"";
        var pos = text.find(key);
        if (pos == null) {
            return null;
        }
        var out = [];
        var dayList = [];
        var rest = text.substring(pos + key.length(), text.length());
        while (rest != null) {
            var next = rest.find(key);
            var chunk = (next == null) ? rest : rest.substring(0, next);
            var base = Schedule.dayStart(chunk);
            if (base != null) {
                dayList.add(base);
                var qk = "\"" + queue + "\":[";
                var qi = chunk.find(qk);
                if (qi != null) {
                    var qs = chunk.substring(qi + qk.length(), chunk.length());
                    var qe = qs.find("]");
                    if (qe != null) {
                        qs = qs.substring(0, qe);
                    }
                    Schedule.parseIntervalsText(out, base, qs);
                }
            }
            rest = (next == null) ? null : rest.substring(next + key.length(), rest.length());
        }
        return {"o" => Schedule.normalize(out), "d" => dayList};
    }

    function parseIntervalsText(out, base, s) {
        var fk = "\"from\":\"";
        var tk = "\"to\":\"";
        var i = s.find(fk);
        while (i != null) {
            s = s.substring(i + fk.length(), s.length());
            var q = s.find("\"");
            if (q == null) { return; }
            var from = s.substring(0, q);
            var ti = s.find(tk);
            if (ti == null) { return; }
            s = s.substring(ti + tk.length(), s.length());
            q = s.find("\"");
            if (q == null) { return; }
            var to = s.substring(0, q);
            Schedule.addInterval(out, base, from, to);
            i = s.find(fk);
        }
    }

    // "05.12.2026" -> epoch of local midnight of that day
    function dayStart(s) {
        if (!(s instanceof Lang.String) || s.length() < 10) {
            return null;
        }
        var d = s.substring(0, 2).toNumber();
        var mo = s.substring(3, 5).toNumber();
        var y = s.substring(6, 10).toNumber();
        if (d == null || mo == null || y == null) {
            return null;
        }
        // Difference in days between the date and today (both via the same
        // Gregorian.moment, so the time zone does not matter), then offset from local midnight.
        var ti = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var a = Gregorian.moment({:year => y, :month => mo, :day => d, :hour => 12});
        var b = Gregorian.moment({:year => ti.year, :month => ti.month, :day => ti.day, :hour => 12});
        var diff = a.value() - b.value();
        var days = (diff >= 0) ? (diff + DAY / 2) / DAY : (diff - DAY / 2) / DAY;
        return Time.today().value() + days * DAY;
    }

    // "18:30" -> seconds since start of day ("24:00" works too)
    function hm(s) {
        if (!(s instanceof Lang.String)) {
            return null;
        }
        var i = s.find(":");
        if (i == null) {
            return null;
        }
        var h = s.substring(0, i).toNumber();
        var m = s.substring(i + 1, s.length()).toNumber();
        if (h == null || m == null) {
            return null;
        }
        return h * 3600 + m * 60;
    }

    function addInterval(out, base, from, to) {
        var s = Schedule.hm(from);
        var e = Schedule.hm(to);
        if (s == null || e == null) {
            return;
        }
        var start = base + s;
        var end = base + e;
        if (end <= start) {
            end += DAY; // interval crosses midnight
        }
        out.add([start, end]);
    }

    // Sort + merge adjacent intervals (18:00-20:00 and 20:00-22:00 -> 18:00-22:00)
    function normalize(list) {
        for (var i = 1; i < list.size(); i++) {
            var x = list[i];
            var j = i - 1;
            while (j >= 0 && list[j][0] > x[0]) {
                list[j + 1] = list[j];
                j -= 1;
            }
            list[j + 1] = x;
        }
        var out = [];
        for (var k = 0; k < list.size(); k++) {
            var it = list[k];
            var n = out.size();
            if (n > 0 && it[0] <= out[n - 1][1]) {
                if (it[1] > out[n - 1][1]) {
                    out[n - 1][1] = it[1];
                }
            } else {
                out.add([it[0], it[1]]);
            }
        }
        return out;
    }

    // ---------- Storage ----------

    function load() {
        var d = null;
        try {
            d = Application.Storage.getValue(KEY);
        } catch (e) {
            d = null;
        }
        if (!(d instanceof Lang.Dictionary)) {
            return null;
        }
        // Don't show a schedule for another queue (the queue was just changed)
        var q = d["q"];
        if (q != null && !q.toString().equals(Settings.queue())) {
            return null;
        }
        return d;
    }

    // Forget the schedule and reminder (after a queue change)
    function clear() {
        try {
            Application.Storage.deleteValue(KEY);
            Application.Storage.deleteValue(BASE_KEY);
            Application.Storage.deleteValue("rem");
            Application.Storage.deleteValue(NEW_KEY);
        } catch (e) {
        }
    }

    // Whether a request result belongs to the current queue
    function isCurrent(res) {
        return res == null || res["q"] == null || res["q"].toString().equals(Settings.queue());
    }

    function store(code, res, when) {
        if (!Schedule.isCurrent(res)) {
            return; // response for the previous queue
        }
        if (when == null) {
            when = Time.now().value();
        }
        var d = Schedule.load();
        if (d == null) {
            d = {};
        }
        d["c"] = code;
        d["ct"] = when;
        if (res != null) {
            d["o"] = res["o"];
            d["d"] = res["d"];
            d["q"] = res["q"];
            d["t"] = when;
            // The user has this schedule now: don't report it as a change later
            Application.Storage.setValue(BASE_KEY, {"o" => res["o"], "d" => res["d"], "q" => res["q"]});
        }
        Application.Storage.setValue(KEY, d);
    }

    // Data returned by the background process via Background.exit()
    function ingest(bg) {
        var res = null;
        if (bg["o"] != null) {
            res = {"o" => bg["o"], "d" => bg["d"], "q" => bg["q"]};
        }
        if (!Schedule.isCurrent(res)) {
            return;
        }
        Schedule.store(bg["c"], res, bg["ct"]);
        if (bg["r"] != null) {
            Application.Storage.setValue("rem", bg["r"]);
        }
    }

    // ---------- State ----------

    // [type, start, end]; type: 0 — no upcoming outages, 1 — next outage, 2 — power is off now
    function state(list, now) {
        if (list != null) {
            for (var i = 0; i < list.size(); i++) {
                var it = list[i];
                if (now < it[0]) {
                    return [1, it[0], it[1]];
                }
                if (now < it[1]) {
                    return [2, it[0], it[1]];
                }
            }
        }
        return [0, 0, 0];
    }

    // True when the last successful update t is more than three refresh intervals old,
    // so the screens can warn that the schedule may be out of date. A null t (never updated)
    // or a clock moved back (now < t) is not treated as stale.
    function isStale(t, now, intervalMin) {
        if (t == null || now < t) {
            return false;
        }
        return now - t > 3 * intervalMin * 60;
    }

    function hasDay(d, day) {
        if (d == null || d["d"] == null) {
            return false;
        }
        var days = d["d"];
        for (var i = 0; i < days.size(); i++) {
            var diff = days[i] - day;
            if (diff > -7200 && diff < 7200) {
                return true;
            }
        }
        return false;
    }

    // ---------- Change detection ----------

    // Outages of the day starting at d0, clipped to [max(d0, from), d0 + DAY)
    function dayParts(list, d0, from) {
        var out = [];
        if (list == null) {
            return out;
        }
        var lo = (from > d0) ? from : d0;
        var hi = d0 + DAY;
        for (var i = 0; i < list.size(); i++) {
            var s = list[i][0];
            var e = list[i][1];
            if (s < lo) { s = lo; }
            if (e > hi) { e = hi; }
            if (e > s) {
                out.add([s, e]);
            }
        }
        return out;
    }

    function sameParts(a, b) {
        if (a.size() != b.size()) {
            return false;
        }
        for (var i = 0; i < a.size(); i++) {
            if (a[i][0] != b[i][0] || a[i][1] != b[i][1]) {
                return false;
            }
        }
        return true;
    }

    // First day (start epoch) that was published in both old and new schedules
    // and whose remaining outages (from now on) differ; null if none.
    // Newly published days are not counted as changes.
    function changedDay(old, res, now) {
        var days = res["d"];
        if (days == null) {
            return null;
        }
        for (var i = 0; i < days.size(); i++) {
            var d0 = days[i];
            if (d0 + DAY <= now || !Schedule.hasDay(old, d0)) {
                continue;
            }
            if (!Schedule.sameParts(Schedule.dayParts(old["o"], d0, now),
                                    Schedule.dayParts(res["o"], d0, now))) {
                return d0;
            }
        }
        return null;
    }

    // First day (start epoch) after today that is published in the new schedule
    // but was not in the old one; null if none.
    function newDay(old, res, now) {
        var days = res["d"];
        if (days == null) {
            return null;
        }
        var tomorrow = Time.today().value() + DAY;
        for (var i = 0; i < days.size(); i++) {
            var d0 = days[i];
            if (d0 < tomorrow - 7200 || Schedule.hasDay(old, d0)) {
                continue;
            }
            return d0;
        }
        return null;
    }

    // "today" / "tomorrow" / "14.12"
    function dayLabel(d0) {
        var today = Time.today().value();
        if (d0 < today + DAY - 7200) {
            return Txt.t("сьогодні", "today");
        }
        if (d0 < today + 2 * DAY - 7200) {
            return Txt.t("завтра", "tomorrow");
        }
        var i = Gregorian.info(new Time.Moment(d0 + DAY / 2), Time.FORMAT_SHORT);
        return i.day.format("%02d") + "." + i.month.format("%02d");
    }

    // "08:00-12:00, 16:00-20:00" for the day starting at d0, from `from` on
    function partsText(list, d0, from) {
        var parts = Schedule.dayParts(list, d0, from);
        if (parts.size() == 0) {
            return Txt.t("без вимкнень", "no outages");
        }
        var s = "";
        for (var k = 0; k < parts.size() && k < 4; k++) {
            if (k > 0) {
                s += ", ";
            }
            s += Schedule.hhmm(parts[k][0]) + "-" + Schedule.hhmmEnd(parts[k][1]);
        }
        if (parts.size() > 4) {
            s += "...";
        }
        return s;
    }

    // "Schedule changed (tomorrow): 08:00-12:00, 16:00-20:00"
    function changeText(list, d0, now) {
        return Txt.t("Графік змінено (", "Schedule changed (") + Schedule.dayLabel(d0) + "): " +
               Schedule.partsText(list, d0, now);
    }

    // "New schedule (tomorrow): 08:00-12:00, 16:00-20:00"
    function newText(list, d0) {
        return Txt.t("Новий графік (", "New schedule (") + Schedule.dayLabel(d0) + "): " +
               Schedule.partsText(list, d0, d0);
    }

    // ---------- Formatting ----------

    function hhmm(t) {
        var i = Gregorian.info(new Time.Moment(t), Time.FORMAT_SHORT);
        return i.hour.format("%02d") + ":" + i.min.format("%02d");
    }

    function hhmmEnd(t) {
        var s = Schedule.hhmm(t);
        return s.equals("00:00") ? "24:00" : s;
    }

    function dur(sec) {
        var m = (sec + 59) / 60;
        var h = m / 60;
        m = m % 60;
        if (h > 0 && m > 0) {
            return h.format("%d") + Txt.t(" год ", "h ") + m.format("%d") + Txt.t(" хв", "m");
        }
        if (h > 0) {
            return h.format("%d") + Txt.t(" год", "h");
        }
        return m.format("%d") + Txt.t(" хв", "m");
    }

    function durShort(sec) {
        var m = (sec + 59) / 60;
        return (m / 60).format("%d") + ":" + (m % 60).format("%02d");
    }

    function errText(code) {
        if (code == null || code == 200) {
            return "";
        }
        if (code == -104 || code == -2) {
            return Txt.t("Немає зв'язку з телефоном", "Phone not connected");
        }
        if (code == -300) {
            return Txt.t("Сервер не відповідає", "Request timed out");
        }
        if (code == -1000 || code == -400 || code == -401) {
            return Txt.t("Невідомий формат даних", "Unknown data format");
        }
        return Txt.t("Помилка ", "Error ") + code.format("%d");
    }
}
