import Toybox.Lang;
import Toybox.Test;

// Unit tests for Schedule.fromJson and Schedule.fromText. Run with factory/check.sh.
// dayStart reads the clock, so expected epochs are relative to dayStart("05.12.2026").
// Arrays are compared through toString(), because assertEqual on arrays compares references.

(:test)
function scheduleParserJsonPlainArray(logger as Logger) as Boolean {
    var b = Schedule.dayStart("05.12.2026");
    Test.assertEqual(Schedule.dayStart("06.12.2026") - b, 86400);
    // Two days: 05.12 with two outages, 06.12 with none
    var days = [
        {"eventDate" => "05.12.2026", "queues" => {"3.2" => [
            {"from" => "08:00", "to" => "12:00"},
            {"from" => "16:00", "to" => "20:00"}
        ]}},
        {"eventDate" => "06.12.2026", "queues" => {"3.2" => []}}
    ];
    var res = Schedule.fromJson(days, "3.2");
    logger.debug("plain array -> " + res);
    Test.assertEqual(res["d"].toString(), [b, b + 86400].toString());
    Test.assertEqual(res["o"].toString(),
        [[b + 8 * 3600, b + 12 * 3600], [b + 16 * 3600, b + 20 * 3600]].toString());
    return true;
}

(:test)
function scheduleParserJsonDaysWrapper(logger as Logger) as Boolean {
    var b = Schedule.dayStart("05.12.2026");
    var days = [
        {"eventDate" => "05.12.2026", "queues" => {"3.2" => [
            {"from" => "08:00", "to" => "12:00"},
            {"from" => "16:00", "to" => "20:00"}
        ]}},
        {"eventDate" => "06.12.2026", "queues" => {"3.2" => []}}
    ];
    var res = Schedule.fromJson({"days" => days}, "3.2");
    logger.debug("days wrapper -> " + res);
    Test.assertEqual(res["d"].toString(), [b, b + 86400].toString());
    Test.assertEqual(res["o"].toString(),
        [[b + 8 * 3600, b + 12 * 3600], [b + 16 * 3600, b + 20 * 3600]].toString());
    return true;
}

(:test)
function scheduleParserJsonMissingQueue(logger as Logger) as Boolean {
    var b = Schedule.dayStart("05.12.2026");
    // Several other queues: the day is published, but without outages for our queue
    var res = Schedule.fromJson([{"eventDate" => "05.12.2026", "queues" => {
        "1.1" => [{"from" => "08:00", "to" => "12:00"}],
        "2.1" => [{"from" => "14:00", "to" => "16:00"}]
    }}], "3.2");
    logger.debug("several queues -> " + res);
    Test.assertEqual(res["d"].toString(), [b].toString());
    Test.assertEqual(res["o"].size(), 0);
    // Exactly one queue under another key: that queue's list is used
    res = Schedule.fromJson([{"eventDate" => "05.12.2026", "queues" => {
        "5.1" => [{"from" => "08:00", "to" => "10:00"}]
    }}], "3.2");
    logger.debug("single queue -> " + res);
    Test.assertEqual(res["d"].toString(), [b].toString());
    Test.assertEqual(res["o"].toString(), [[b + 8 * 3600, b + 10 * 3600]].toString());
    return true;
}

(:test)
function scheduleParserJsonCrossesMidnight(logger as Logger) as Boolean {
    var b = Schedule.dayStart("05.12.2026");
    var res = Schedule.fromJson([{"eventDate" => "05.12.2026", "queues" => {
        "3.2" => [{"from" => "22:00", "to" => "02:00"}]
    }}], "3.2");
    logger.debug("22-02 -> " + res);
    Test.assertEqual(res["o"].toString(), [[b + 22 * 3600, b + 26 * 3600]].toString());
    // 22:00-24:00 today and 00:00-02:00 tomorrow merge into one interval
    res = Schedule.fromJson([
        {"eventDate" => "05.12.2026", "queues" => {"3.2" => [{"from" => "22:00", "to" => "24:00"}]}},
        {"eventDate" => "06.12.2026", "queues" => {"3.2" => [{"from" => "00:00", "to" => "02:00"}]}}
    ], "3.2");
    logger.debug("22-24 + 00-02 -> " + res);
    Test.assertEqual(res["d"].toString(), [b, b + 86400].toString());
    Test.assertEqual(res["o"].toString(), [[b + 22 * 3600, b + 26 * 3600]].toString());
    return true;
}

(:test)
function scheduleParserJsonRejectsBadTop(logger as Logger) as Boolean {
    Test.assert(Schedule.fromJson(null, "3.2") == null);
    Test.assert(Schedule.fromJson("text", "3.2") == null);
    Test.assert(Schedule.fromJson(5, "3.2") == null);
    Test.assert(Schedule.fromJson({}, "3.2") == null);
    Test.assert(Schedule.fromJson({"days" => "x"}, "3.2") == null);
    return true;
}

(:test)
function scheduleParserJsonSkipsBadEntries(logger as Logger) as Boolean {
    var b = Schedule.dayStart("05.12.2026");
    var q = {"3.2" => [{"from" => "10:00", "to" => "11:00"}]};
    var res = Schedule.fromJson([
        5,                                                      // day is not a dictionary
        {"queues" => q},                                        // no eventDate
        {"eventDate" => "bad", "queues" => q},
        {"eventDate" => "aa.bb.cccc", "queues" => q},
        {"eventDate" => "05.12.2026", "queues" => "x"},         // queues is not a dictionary
        {"eventDate" => "05.12.2026", "queues" => {"3.2" => [
            5,                                                  // interval is not a dictionary
            {"to" => "12:00"},                                  // no from
            {"from" => 8, "to" => "12:00"},                     // from is a number
            {"from" => "08:00", "to" => "abc"},
            {"from" => "08:00", "to" => "12:00"}                // the only valid interval
        ]}}
    ], "3.2");
    logger.debug("bad entries -> " + res);
    Test.assertEqual(res["d"].toString(), [b].toString());
    Test.assertEqual(res["o"].toString(), [[b + 8 * 3600, b + 12 * 3600]].toString());
    // A queue list that is not an array: the day still counts, without outages.
    // Checked on its own, because any such day is added to "d".
    res = Schedule.fromJson([{"eventDate" => "05.12.2026", "queues" => {"3.2" => "x"}}], "3.2");
    logger.debug("queue list not an array -> " + res);
    Test.assertEqual(res["d"].toString(), [b].toString());
    Test.assertEqual(res["o"].size(), 0);
    return true;
}

(:test)
function scheduleParserTextMatchesJson(logger as Logger) as Boolean {
    var b = Schedule.dayStart("05.12.2026");
    var text = "[{\"eventDate\":\"05.12.2026\",\"queues\":{\"3.2\":[{\"from\":\"08:00\",\"to\":\"12:00\"},"
             + "{\"from\":\"16:00\",\"to\":\"20:00\"}]}},"
             + "{\"eventDate\":\"06.12.2026\",\"queues\":{\"3.2\":[]}}]";
    var res = Schedule.fromText(text, "3.2");
    logger.debug("text -> " + res);
    Test.assertEqual(res["d"].toString(), [b, b + 86400].toString());
    Test.assertEqual(res["o"].toString(),
        [[b + 8 * 3600, b + 12 * 3600], [b + 16 * 3600, b + 20 * 3600]].toString());
    // "13.2" ends in "3.2\":[" but must not be taken for queue 3.2
    text = "[{\"eventDate\":\"05.12.2026\",\"queues\":{\"13.2\":[{\"from\":\"00:00\",\"to\":\"04:00\"}],"
         + "\"3.2\":[{\"from\":\"08:00\",\"to\":\"12:00\"}]}},"
         + "{\"eventDate\":\"06.12.2026\",\"queues\":{\"13.2\":[{\"from\":\"10:00\",\"to\":\"11:00\"}]}}]";
    res = Schedule.fromText(text, "3.2");
    logger.debug("text with 13.2 -> " + res);
    Test.assertEqual(res["d"].toString(), [b, b + 86400].toString());
    Test.assertEqual(res["o"].toString(), [[b + 8 * 3600, b + 12 * 3600]].toString());
    return true;
}

(:test)
function scheduleParserTextRejectsBadInput(logger as Logger) as Boolean {
    var b = Schedule.dayStart("05.12.2026");
    Test.assert(Schedule.fromText(null, "3.2") == null);
    Test.assert(Schedule.fromText(5, "3.2") == null);
    Test.assert(Schedule.fromText("{\"days\":[]}", "3.2") == null);
    // Cut off mid-interval: the complete interval before the cut is kept
    var res = Schedule.fromText("[{\"eventDate\":\"05.12.2026\",\"queues\":{\"3.2\":["
        + "{\"from\":\"08:00\",\"to\":\"12:00\"},{\"from\":\"16:00\",\"to\":", "3.2");
    logger.debug("cut text -> " + res);
    Test.assertEqual(res["d"].toString(), [b].toString());
    Test.assertEqual(res["o"].toString(), [[b + 8 * 3600, b + 12 * 3600]].toString());
    return true;
}
