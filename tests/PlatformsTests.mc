import Toybox.Lang;
import Toybox.Test;

(:test)
module PlatformFakes {
    function departure(line as String, platform as String) as Departure {
        return new Departure(line, TRANSPORT_TRAM, "Pankow", 0, platform);
    }
}

(:test)
function testPlatformsAreSorted(logger as Logger) as Boolean {
    var platforms = Platforms.merge([] as Array<String>, [
        PlatformFakes.departure("M4", "Pos. 14"),
        PlatformFakes.departure("U2", "2"),
        PlatformFakes.departure("M1", "Pos. 7"),
        PlatformFakes.departure("12", "Pos. 7"),
        PlatformFakes.departure("U2", "1")
    ]);
    Assert.equal(platforms.toString(), ["1", "2", "Pos. 7", "Pos. 14"].toString());
    return true;
}

(:test)
function testPlatformsStayKnown(logger as Logger) as Boolean {
    var platforms = Platforms.merge(["1", "Pos. 7"], [PlatformFakes.departure("U2", "2")]);
    Assert.equal(platforms.toString(), ["1", "2", "Pos. 7"].toString());
    return true;
}

(:test)
function testDeparturesOnPlatform(logger as Logger) as Boolean {
    var list = Platforms.on("1", [
        PlatformFakes.departure("U2", "1"),
        PlatformFakes.departure("M1", "Pos. 1"),
        PlatformFakes.departure("U8", "1")
    ]);
    Assert.equal(list.size(), 2);
    Assert.equal(list[1].line, "U8");
    return true;
}

(:test)
function testPlatformLabel(logger as Logger) as Boolean {
    var track = Format.text(Rez.Strings.Track);
    Assert.equal(Platforms.label("1 (U2)"), track + " 1");
    Assert.equal(Platforms.label("16"), track + " 16");
    Assert.equal(Platforms.label("Pos. 7"), "Pos. 7");
    Assert.equal(Platforms.label(""), "");
    return true;
}
