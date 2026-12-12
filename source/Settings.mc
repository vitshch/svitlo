import Toybox.Application;
import Toybox.Lang;
import Toybox.System;

// App settings (edited in Garmin Connect or in the on-watch menu)
(:background :glance)
module Settings {
    const DEFAULT_URL = "https://be-svitlo.oe.if.ua/schedule-by-queue";
    // Queues selectable in the on-watch menu (any other can be entered in Garmin Connect)
    const QUEUES = ["1.1", "1.2", "2.1", "2.2", "3.1", "3.2", "4.1", "4.2", "5.1", "5.2", "6.1", "6.2"];

    function get(key, def) {
        var v = null;
        try {
            v = Application.Properties.getValue(key);
        } catch (e) {
            v = null;
        }
        return (v == null) ? def : v;
    }

    function set(key, value) {
        Application.Properties.setValue(key, value);
    }

    function toNum(v, def) {
        if (v instanceof Lang.Number) {
            return v;
        }
        if (v instanceof Lang.String) {
            var n = v.toNumber();
            return (n == null) ? def : n;
        }
        return def;
    }

    function queue() {
        return Settings.get("queue", "3.2").toString();
    }

    function url() {
        var u = Settings.get("apiUrl", DEFAULT_URL).toString();
        return (u.length() < 8) ? DEFAULT_URL : u;
    }

    function reminderOn() {
        return Settings.get("reminder", true) == true;
    }

    function changeNotifyOn() {
        return Settings.get("notifyChange", true) == true;
    }

    function newDayNotifyOn() {
        return Settings.get("notifyNew", true) == true;
    }

    function remindMinutes() {
        return Settings.toNum(Settings.get("remindMin", 30), 30);
    }

    function updateMinutes() {
        var m = Settings.toNum(Settings.get("updateMin", 15), 15);
        return (m < 5) ? 5 : m;
    }
}

(:background :glance)
module Txt {
    var _uk = null;

    function uk() {
        if (_uk == null) {
            _uk = (System.getDeviceSettings().systemLanguage != System.LANGUAGE_ENG);
        }
        return _uk;
    }

    function t(ua, en) {
        return Txt.uk() ? ua : en;
    }
}
