import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

// Buttons: START — refresh, UP/DOWN — switch page, hold UP — menu
class MainDelegate extends WatchUi.BehaviorDelegate {
    var _view;

    function initialize(view) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onSelect() {
        _view.refresh();
        return true;
    }

    function onNextPage() {
        _view.flip();
        return true;
    }

    function onPreviousPage() {
        _view.flip();
        return true;
    }

    function onMenu() {
        var menu = new WatchUi.Menu2({:title => Txt.t("Налаштування", "Settings")});
        menu.addItem(new WatchUi.MenuItem(Txt.t("Черга", "Queue"), Settings.queue(), :queue, null));
        menu.addItem(new WatchUi.ToggleMenuItem(Txt.t("Нагадування", "Reminder"), null, :rem,
                                                Settings.reminderOn(), null));
        menu.addItem(new WatchUi.MenuItem(Txt.t("Нагадати за", "Remind before"),
                                          Schedule.dur(Settings.remindMinutes() * 60), :lead, null));
        menu.addItem(new WatchUi.MenuItem(Txt.t("Оновлювати кожні", "Refresh every"),
                                          Schedule.dur(Settings.updateMinutes() * 60), :upd, null));
        menu.addItem(new WatchUi.ToggleMenuItem(Txt.t("Зміна графіка", "Schedule change"), null, :chg,
                                                Settings.changeNotifyOn(), null));
        menu.addItem(new WatchUi.ToggleMenuItem(Txt.t("Новий графік", "New schedule"), null, :newd,
                                                Settings.newDayNotifyOn(), null));
        menu.addItem(new WatchUi.MenuItem(Txt.t("Оновити зараз", "Refresh now"), null, :refresh, null));
        WatchUi.pushView(menu, new SettingsMenuDelegate(_view), WatchUi.SLIDE_UP);
        return true;
    }
}

class SettingsMenuDelegate extends WatchUi.Menu2InputDelegate {
    var _view;

    function initialize(view) {
        Menu2InputDelegate.initialize();
        _view = view;
    }

    function onSelect(item) {
        var id = item.getId();
        if (id == :queue) {
            var qm = new WatchUi.Menu2({:title => Txt.t("Черга", "Queue")});
            var cur = Settings.queue();
            var focus = 0;
            for (var i = 0; i < Settings.QUEUES.size(); i++) {
                var q = Settings.QUEUES[i];
                qm.addItem(new WatchUi.MenuItem(q, null, q, null));
                if (q.equals(cur)) {
                    focus = i;
                }
            }
            qm.setFocus(focus);
            WatchUi.pushView(qm, new QueueMenuDelegate(_view, item), WatchUi.SLIDE_LEFT);
        } else if (id == :rem) {
            Settings.set("reminder", (item as WatchUi.ToggleMenuItem).isEnabled());
        } else if (id == :chg) {
            Settings.set("notifyChange", (item as WatchUi.ToggleMenuItem).isEnabled());
        } else if (id == :newd) {
            Settings.set("notifyNew", (item as WatchUi.ToggleMenuItem).isEnabled());
        } else if (id == :lead) {
            var opts = [15, 30, 60, 120];
            var cur = Settings.remindMinutes();
            var next = opts[0];
            for (var i = 0; i < opts.size(); i++) {
                if (opts[i] == cur) {
                    next = opts[(i + 1) % opts.size()];
                }
            }
            Settings.set("remindMin", next);
            item.setSubLabel(Schedule.dur(next * 60));
            WatchUi.requestUpdate();
        } else if (id == :upd) {
            var opts = [15, 30, 60];
            var cur = Settings.updateMinutes();
            var next = opts[0];
            for (var i = 0; i < opts.size(); i++) {
                if (opts[i] == cur) {
                    next = opts[(i + 1) % opts.size()];
                }
            }
            Settings.set("updateMin", next);
            // Settings changed from the watch don't trigger onSettingsChanged
            (Application.getApp() as SvitloApp).ensureBackground(true);
            item.setSubLabel(Schedule.dur(next * 60));
            WatchUi.requestUpdate();
        } else if (id == :refresh) {
            WatchUi.popView(WatchUi.SLIDE_DOWN);
            _view.refresh();
        }
    }
}

// Picking a queue from the list
class QueueMenuDelegate extends WatchUi.Menu2InputDelegate {
    var _view;
    var _parent;

    function initialize(view, parent) {
        Menu2InputDelegate.initialize();
        _view = view;
        _parent = parent;
    }

    function onSelect(item) {
        var q = item.getId() as String;
        if (!q.equals(Settings.queue())) {
            Settings.set("queue", q);
            Schedule.clear();
            _view.refresh();
        }
        _parent.setSubLabel(q);
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}
