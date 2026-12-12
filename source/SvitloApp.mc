import Toybox.Application;
import Toybox.Background;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

(:background :glance)
class SvitloApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    (:typecheck(disableBackgroundCheck))
    function getInitialView() {
        ensureBackground(false);
        var view = new MainView();
        return [view, new MainDelegate(view)];
    }

    (:typecheck(disableBackgroundCheck))
    function getGlanceView() {
        ensureBackground(false);
        return [new SvitloGlance()];
    }

    function getServiceDelegate() {
        return [new BgService()];
    }

    (:typecheck(disableBackgroundCheck))
    function onBackgroundData(data) {
        if (data instanceof Lang.Dictionary) {
            Schedule.ingest(data);
        }
        WatchUi.requestUpdate();
    }

    (:typecheck(disableBackgroundCheck))
    function onSettingsChanged() {
        ensureBackground(true);
        WatchUi.requestUpdate();
    }

    function ensureBackground(force) {
        if (!(Toybox.System has :ServiceDelegate)) {
            return;
        }
        if (force || Background.getTemporalEventRegisteredTime() == null) {
            Background.registerForTemporalEvent(new Time.Duration(Settings.updateMinutes() * 60));
        }
    }
}
