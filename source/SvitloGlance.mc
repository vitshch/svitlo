import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Time;
import Toybox.WatchUi;

// Row in the widget list (glance)
(:glance)
class SvitloGlance extends WatchUi.GlanceView {

    function initialize() {
        GlanceView.initialize();
    }

    function onUpdate(dc) {
        var d = Schedule.load();
        var list = (d == null) ? null : d["o"];
        var now = Time.now().value();
        var today = Time.today().value();

        var l1;
        var l2;
        var c1 = Graphics.COLOR_GREEN;
        var c2 = Graphics.COLOR_WHITE;

        if (list == null) {
            l1 = Txt.t("СВІТЛО", "POWER");
            l2 = Txt.t("відкрийте для оновлення", "open to update");
            c1 = Graphics.COLOR_WHITE;
        } else {
            var st = Schedule.state(list, now);
            if (st[0] == 2) {
                c1 = Graphics.COLOR_RED;
                l1 = Txt.t("НЕМАЄ СВІТЛА", "POWER OFF");
                l2 = Txt.t("до ", "until ") + Schedule.hhmmEnd(st[2]) +
                     Txt.t(", ще ", ", ") + Schedule.durShort(st[2] - now);
            } else if (st[0] == 1) {
                l1 = Txt.t("СВІТЛО Є", "POWER ON");
                var range = Schedule.hhmm(st[1]) + "-" + Schedule.hhmmEnd(st[2]);
                if (st[1] >= today + Schedule.DAY) {
                    l2 = Txt.t("завтра ", "tmrw ") + range;
                } else {
                    l2 = range + Txt.t(", за ", ", in ") + Schedule.durShort(st[1] - now);
                }
            } else {
                l1 = Txt.t("СВІТЛО Є", "POWER ON");
                l2 = Txt.t("без вимкнень", "no outages");
            }
            // An old schedule must not look trustworthy: keep the status, replace the detail line
            if (Schedule.isStale(d["t"], now, Settings.updateMinutes())) {
                l2 = Txt.t("дані застаріли", "data is stale");
                c2 = Graphics.COLOR_ORANGE;
            }
        }

        var f1 = Graphics.FONT_TINY;
        var f2 = Graphics.FONT_XTINY;
        var h1 = dc.getFontHeight(f1);
        var h2 = dc.getFontHeight(f2);
        var y = (dc.getHeight() - h1 - h2) / 2;
        dc.setColor(c1, Graphics.COLOR_TRANSPARENT);
        dc.drawText(0, y, f1, l1, Graphics.TEXT_JUSTIFY_LEFT);
        dc.setColor(c2, Graphics.COLOR_TRANSPARENT);
        dc.drawText(0, y + h1, f2, l2, Graphics.TEXT_JUSTIFY_LEFT);
    }
}
