import Toybox.Lang;
import Toybox.Test;

(:test)
function testBvgId(logger as Logger) as Boolean {
    Assert.equal(Transitous.bvgId("de-VBB_de:11000:900078105::1"), "900078105");
    Assert.equal(Transitous.bvgId("de-DELFI_de:12054:900230999"), "900230999");
    Test.assert(Transitous.bvgId("de-DELFI_de:08111:6115") == null);
    Test.assert(Transitous.bvgId("node/9051626673") == null);
    Test.assert(Transitous.bvgId(null) == null);
    return true;
}

(:test)
function testDistance(logger as Logger) as Boolean {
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
    Assert.equal(stops.size(), 2);
    Assert.equal(stops[0].id, "900078101");
    Assert.equal(stops[0].note, "0 " + Format.text(Rez.Strings.Meters));
    Assert.equal(stops[1].id, "900016250");
    return true;
}

(:test)
function testTransitousDepartures(logger as Logger) as Boolean {
    var data = [
        {"displayName" => "RE2 (18528)", "headsign" => "S+U Pankow (Berlin)",
            "place" => {"stopId" => "de-VBB_de:11000:900100003::2", "track" => "7 D - G",
                "departure" => "2026-12-25T16:19:00Z"}},
        {"displayName" => "M6", "mode" => "TRAM", "headsign" => "Hellersdorf", "cancelled" => true,
            "place" => {"stopId" => "de-VBB_de:11000:900100005::2", "departure" => "2026-12-25T16:20:00Z"}}
    ];
    var own = Transitous.parseDepartures(data, "900100003");
    Assert.equal(own.size(), 1);
    Assert.equal(own[0].line, "RE2");
    Assert.equal(own[0].direction, "S+U Pankow");
    Assert.equal(own[0].time, 1798215540);
    Assert.equal(own[0].platform, "7");
    var all = Transitous.parseDepartures(data, null);
    Assert.equal(all.size(), 2);
    Assert.equal(all[1].transport, TRANSPORT_TRAM);
    Test.assert(all[1].time == null);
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
