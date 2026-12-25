import Toybox.Communications;
import Toybox.Lang;
import Toybox.Test;

(:test)
function testParseTime(logger as Logger) as Boolean {
    Test.assertEqual(Bvg.parseTime("2026-12-25T17:19:00+01:00"), 1798215540);
    Test.assertEqual(Bvg.parseTime("2026-12-25T16:19:00Z"), 1798215540);
    // summer time, and a date change caused by the offset
    Test.assertEqual(Bvg.parseTime("2026-07-01T00:30:15+02:00"), 1782858615);
    Test.assertEqual(Bvg.parseTime("1970-01-01T00:00:00-05:30"), 19800);
    return true;
}

(:test)
function testShortName(logger as Logger) as Boolean {
    Test.assertEqual(Bvg.shortName("U Hermannplatz (Berlin)"), "U Hermannplatz");
    Test.assertEqual(Bvg.shortName("U Alexanderplatz (Berlin) [Tram]"), "U Alexanderplatz [Tram]");
    Test.assertEqual(Bvg.shortName("Frankfurt (Oder)"), "Frankfurt (Oder)");
    return true;
}

(:test)
function testBvgDepartures(logger as Logger) as Boolean {
    var list = Bvg.parseDepartures([
        {"when" => "2026-12-25T17:19:00+01:00", "direction" => "Pankow", "line" => {"name" => "U2"}},
        {"when" => null, "direction" => null, "line" => {"name" => "M10"}}
    ]);
    Test.assertEqual(list.size(), 2);
    Test.assertEqual(list[0][0], "U2");
    Test.assertEqual(list[0][1], "Pankow");
    Test.assertEqual(list[0][2], 1798215540);
    Test.assertEqual(list[1][1], "");
    Test.assert(list[1][2] == null); // cancelled
    return true;
}

(:test)
function testBackupIsUsedOnlyForServiceErrors(logger as Logger) as Boolean {
    Test.assert(Bvg.isServiceError(503));
    Test.assert(Bvg.isServiceError(404));
    Test.assert(Bvg.isServiceError(-400));
    Test.assert(Bvg.isServiceError(-300));
    Test.assert(!Bvg.isServiceError(-104)); // no phone
    Test.assert(!Bvg.isServiceError(-2));   // phone does not answer
    return true;
}

(:test)
function testAnswersOfClosedScreensAreIgnored(logger as Logger) as Boolean {
    Test.assert(!Bvg.isObsolete(true, 200));
    Test.assert(!Bvg.isObsolete(true, 503));
    Test.assert(Bvg.isObsolete(false, 200));
    Test.assert(Bvg.isObsolete(true, Communications.REQUEST_CANCELLED));
    return true;
}
