import Toybox.Lang;
import Toybox.Test;

(:test)
function testBvgDepartures(logger as Logger) as Boolean {
    var list = Bvg.parseDepartures([
        {"when" => "2026-12-25T17:19:00+01:00", "direction" => "Pankow", "line" => {"name" => "U2"}},
        {"when" => null, "direction" => null, "line" => {"name" => "M10", "product" => "tram"}}
    ]);
    Assert.equal(list.size(), 2);
    Assert.equal(list[0].line, "U2");
    Assert.equal(list[0].direction, "Pankow");
    Assert.equal(list[0].time, 1798215540);
    Assert.equal(list[0].transport, TRANSPORT_OTHER);
    Assert.equal(list[1].transport, TRANSPORT_TRAM);
    Assert.equal(list[1].direction, "");
    Test.assert(list[1].time == null);
    return true;
}
