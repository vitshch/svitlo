import Toybox.Lang;
import Toybox.Test;

// Unit tests for Schedule.isStale, the "data is stale" rule shown on the glance and the
// main screen: stale means strictly more than three refresh intervals since the last update.

(:test)
function staleNullTimeIsNotStale(logger as Logger) as Boolean {
    Test.assert(Schedule.isStale(null, 100000, 15) == false);
    return true;
}

(:test)
function staleAfterThreeIntervalsOf15(logger as Logger) as Boolean {
    var t = 100000;
    Test.assert(Schedule.isStale(t, t + 2700, 15) == false);
    Test.assert(Schedule.isStale(t, t + 2701, 15) == true);
    return true;
}

(:test)
function staleAfterThreeIntervalsOf60And30(logger as Logger) as Boolean {
    var t = 100000;
    Test.assert(Schedule.isStale(t, t + 3 * 3600, 60) == false);
    Test.assert(Schedule.isStale(t, t + 3 * 3600 + 1, 60) == true);
    Test.assert(Schedule.isStale(t, t + 5400 + 1, 30) == true);
    return true;
}

(:test)
function staleClockMovedBackIsNotStale(logger as Logger) as Boolean {
    var t = 100000;
    Test.assert(Schedule.isStale(t, t - 10000, 15) == false);
    return true;
}
