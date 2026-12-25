import Toybox.Application;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.Test;

// Unit tests. They are only compiled in with "monkeyc -t" (see README.md).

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
function testBackupExpires(logger as Logger) as Boolean {
    Transitous.deactivate();
    Test.assert(!Transitous.isActive());
    Transitous.activate();
    Test.assert(Transitous.isActive());
    Transitous.deactivate();
    Test.assert(!Transitous.isActive());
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
function testBvgId(logger as Logger) as Boolean {
    Test.assertEqual(Transitous.bvgId("de-VBB_de:11000:900078105::1"), "900078105");
    Test.assertEqual(Transitous.bvgId("de-DELFI_de:12054:900230999"), "900230999");
    Test.assert(Transitous.bvgId("de-DELFI_de:08111:6115") == null);
    Test.assert(Transitous.bvgId("node/9051626673") == null);
    Test.assert(Transitous.bvgId(null) == null);
    return true;
}

(:test)
function testDistance(logger as Logger) as Boolean {
    // U Hermannplatz - S+U Alexanderplatz
    var meters = Transitous.distance(52.48696, 13.42472, 52.52151, 13.41127);
    Test.assert(meters > 3900 && meters < 4000);
    return true;
}

(:test)
function testTransitousStopsAreUnique(logger as Logger) as Boolean {
    var stops = Transitous.parseStops([
        {"stopId" => "de-VBB_de:11000:900078101::2", "name" => "U Hermannplatz (Berlin)", "lat" => 52.487, "lon" => 13.425},
        {"stopId" => "de-VBB_de:11000:900078101::1", "name" => "U Hermannplatz (Berlin)", "lat" => 52.487, "lon" => 13.425},
        {"id" => "de-VBB_de:11000:900016250::1", "name" => "Hasenheide (Berlin)", "lat" => 52.4874, "lon" => 13.4210}
    ], 52.487, 13.425);
    Test.assertEqual(stops.size(), 2);
    Test.assertEqual(stops[0][0], "900078101");
    Test.assertEqual(stops[0][2], "0 m");
    Test.assertEqual(stops[1][0], "900016250");
    return true;
}

(:test)
function testTransitousDepartures(logger as Logger) as Boolean {
    var data = [
        {"displayName" => "RE2 (18528)", "headsign" => "S+U Pankow (Berlin)",
            "place" => {"stopId" => "de-VBB_de:11000:900100003::2", "departure" => "2026-12-25T16:19:00Z"}},
        {"displayName" => "M6", "headsign" => "Hellersdorf", "cancelled" => true,
            "place" => {"stopId" => "de-VBB_de:11000:900100005::2", "departure" => "2026-12-25T16:20:00Z"}}
    ];
    var own = Transitous.parseDepartures(data, "900100003");
    Test.assertEqual(own.size(), 1);
    Test.assertEqual(own[0][0], "RE2");
    Test.assertEqual(own[0][1], "S+U Pankow");
    Test.assertEqual(own[0][2], 1798215540);
    // Unknown stop: keep everything found around it
    var all = Transitous.parseDepartures(data, null);
    Test.assertEqual(all.size(), 2);
    Test.assert(all[1][2] == null); // cancelled
    return true;
}

(:test)
function testFavorites(logger as Logger) as Boolean {
    var before = Favorites.load();
    Application.Storage.deleteValue(Favorites.KEY);
    var alex = ["900100003", "S+U Alexanderplatz Bhf (Berlin)", "138 m", 52.5215, 13.4113];
    var noId = [null, "Berlin Alexanderplatz", "169 m", 52.5232, 13.4145];

    Test.assertEqual(Favorites.load().size(), 0);
    Test.assert(Favorites.toggle(alex));
    Test.assert(Favorites.toggle(noId));
    Test.assert(Favorites.contains(alex));
    Test.assert(Favorites.contains(noId));
    Test.assertEqual(Favorites.load().size(), 2);
    Test.assert(Favorites.load()[0][2] == null); // the old distance is not saved
    Test.assert(!Favorites.toggle(alex));
    Test.assert(!Favorites.contains(alex));
    Test.assert(Favorites.contains(noId));

    Application.Storage.setValue(Favorites.KEY, before);
    return true;
}

(:test)
function testFavoritesMenuFollowsChanges(logger as Logger) as Boolean {
    var before = Favorites.load();
    Application.Storage.deleteValue(Favorites.KEY);
    var a = ["900000001", "A", null, 52.5, 13.4];
    var b = ["900000002", "B", null, 52.5, 13.4];
    Favorites.toggle(a);
    var menu = Favorites.createMenu();
    Favorites.toggle(b);
    Test.assertEqual(menu.getItem(0).getLabel(), "A");
    Test.assertEqual(menu.getItem(1).getLabel(), "B");
    Test.assertEqual(menu.getItem(2).getLabel(), "Nearby stops");
    Favorites.toggle(a);
    Test.assertEqual(menu.getItem(0).getLabel(), "B");
    Test.assertEqual(menu.getItem(1).getLabel(), "Nearby stops");
    Test.assert(menu.getItem(2) == null);

    Favorites._menu = null;
    Application.Storage.setValue(Favorites.KEY, before);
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
