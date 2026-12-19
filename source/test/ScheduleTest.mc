import Toybox.Lang;
import Toybox.Test;

// Unit tests for the pure helpers in Schedule. Run with factory/check.sh.
// Each (:test) function gets a logger and returns true on success; (:test) code
// is left out of release builds.

(:test)
function scheduleHmParsesTimes(logger as Logger) as Boolean {
    Test.assertEqual(Schedule.hm("18:30"), 18 * 3600 + 30 * 60);
    Test.assertEqual(Schedule.hm("24:00"), 86400);
    Test.assert(Schedule.hm("1830") == null);
    Test.assert(Schedule.hm(null) == null);
    return true;
}

(:test)
function scheduleNormalizeSortsAndMerges(logger as Logger) as Boolean {
    var out = Schedule.normalize([[50, 60], [10, 20], [20, 30], [15, 25]]);
    logger.debug("normalize -> " + out);
    Test.assertEqual(out.size(), 2);
    Test.assertEqual(out[0][0], 10);
    Test.assertEqual(out[0][1], 30);
    Test.assertEqual(out[1][0], 50);
    return true;
}

(:test)
function scheduleAddIntervalCrossesMidnight(logger as Logger) as Boolean {
    var out = [] as Array<Array<Number> >;
    Schedule.addInterval(out, 0, "22:00", "02:00");
    Test.assertEqual(out.size(), 1);
    Test.assertEqual(out[0][0], 22 * 3600);
    Test.assertEqual(out[0][1], 26 * 3600);
    return true;
}

(:test)
function scheduleStateFindsCurrentAndNext(logger as Logger) as Boolean {
    var list = [[100, 200], [300, 400]];
    Test.assertEqual(Schedule.state(list, 50)[0], 1);   // next outage ahead
    Test.assertEqual(Schedule.state(list, 150)[0], 2);  // power is off now
    Test.assertEqual(Schedule.state(list, 250)[1], 300);
    Test.assertEqual(Schedule.state(list, 500)[0], 0);  // nothing left
    return true;
}
