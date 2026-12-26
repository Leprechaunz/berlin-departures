import Toybox.Lang;
import Toybox.Test;

(:test)
function testBvgDepartures(logger as Logger) as Boolean {
    var list = Bvg.parseDepartures([
        {"when" => "2026-12-25T17:19:00+01:00", "direction" => "Pankow", "platform" => "1 (U2)",
            "line" => {"name" => "U2"}},
        {"when" => null, "direction" => null, "line" => {"name" => "M10", "product" => "tram"}}
    ]);
    Assert.equal(list.size(), 2);
    Assert.equal(list[0].line, "U2");
    Assert.equal(list[0].direction, "Pankow");
    Assert.equal(list[0].time, 1798215540);
    Assert.equal(list[0].platform, "1 (U2)");
    Assert.equal(list[1].platform, "");
    Assert.equal(list[0].transport, TRANSPORT_OTHER);
    Assert.equal(list[1].transport, TRANSPORT_TRAM);
    Assert.equal(list[1].direction, "");
    Test.assert(list[1].time == null);
    return true;
}

(:test)
function testBvgDeparturesAfterGapAreDropped(logger as Logger) as Boolean {
    var list = [
        {"tripId" => "a", "when" => "2026-12-25T17:19:00+01:00"},
        {"tripId" => "b", "when" => null, "plannedWhen" => "2026-12-25T17:20:00+01:00"},
        {"tripId" => "c", "when" => "2026-12-25T17:29:00+01:00"}
    ] as JsonList;
    var until = Bvg.completeUntil(list, 3);
    Assert.equal(until, 1798215600);
    Assert.equal(Bvg.newDepartures(list, until, ["a"]).size(), 1);
    Test.assert(Bvg.completeUntil(list, 8) == null);
    Assert.equal(Bvg.newDepartures(list, null, [] as Array<String>).size(), 3);
    return true;
}
