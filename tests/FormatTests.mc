import Toybox.Lang;
import Toybox.Test;

(:test)
function testParseTime(logger as Logger) as Boolean {
    Assert.equal(Format.parseTime("2026-12-25T17:19:00+01:00"), 1798215540);
    Assert.equal(Format.parseTime("2026-12-25T16:19:00Z"), 1798215540);
    Assert.equal(Format.parseTime("2026-07-01T00:30:15+02:00"), 1782858615);
    Assert.equal(Format.parseTime("1970-01-01T00:00:00-05:30"), 19800);
    return true;
}

(:test)
function testShortName(logger as Logger) as Boolean {
    Assert.equal(Format.shortName("U Hermannplatz (Berlin)"), "U Hermannplatz");
    Assert.equal(Format.shortName("U Alexanderplatz (Berlin) [Tram]"), "U Alexanderplatz [Tram]");
    Assert.equal(Format.shortName("Frankfurt (Oder)"), "Frankfurt (Oder)");
    Assert.equal(Format.shortName("U  Naturkundemuseum (Berlin)"), "U Naturkundemuseum");
    return true;
}

(:test)
function testAge(logger as Logger) as Boolean {
    Test.assert(Format.age(300).find("5 " + Format.text(Rez.Strings.Minutes)) != null);
    Test.assert(Format.age(3 * 3600 + 59).find("3 " + Format.text(Rez.Strings.Hours)) != null);
    Test.assert(Format.age(5 * 86400).find("5 " + Format.text(Rez.Strings.Days)) != null);
    return true;
}

(:test)
function testTransport(logger as Logger) as Boolean {
    Assert.equal(Format.transport("bus"), TRANSPORT_BUS);
    Assert.equal(Format.transport("BUS"), TRANSPORT_BUS);
    Assert.equal(Format.transport("TRAM"), TRANSPORT_TRAM);
    Assert.equal(Format.transport("subway"), TRANSPORT_SUBWAY);
    Assert.equal(Format.transport("SUBURBAN"), TRANSPORT_SUBURBAN);
    Assert.equal(Format.transport("regional"), TRANSPORT_REGIONAL);
    Assert.equal(Format.transport("REGIONAL_RAIL"), TRANSPORT_REGIONAL);
    Assert.equal(Format.transport("FERRY"), TRANSPORT_FERRY);
    Assert.equal(Format.transport("express"), TRANSPORT_EXPRESS);
    Assert.equal(Format.transport("HIGHSPEED_RAIL"), TRANSPORT_EXPRESS);
    Assert.equal(Format.transport(""), TRANSPORT_OTHER);
    return true;
}
