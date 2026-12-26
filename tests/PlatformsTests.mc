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

(:test)
function testUnknownPlatformsOfBackup(logger as Logger) as Boolean {
    var list = [PlatformFakes.departure("S5", ""), PlatformFakes.departure("U2", "2 (U2)")] as Array<Departure>;
    Assert.equal(Platforms.chosen("3", list, false).size(), 0);
    Assert.equal(GlanceFakes.lines(Platforms.chosen("3", list, true)), "S5 ");
    Assert.equal(GlanceFakes.lines(Platforms.chosen("2 (U2)", list, true)), "U2 ");
    Assert.equal(Platforms.chosen(null, list, false).size(), 2);
    return true;
}

(:test)
function testOtherProducts(logger as Logger) as Boolean {
    Test.assert(Bvg.otherProducts("Pos. 7").indexOf("subway") >= 0);
    Test.assert(Bvg.otherProducts("Pos. 7").indexOf("tram") < 0);
    Test.assert(Bvg.otherProducts("1 (U2)").indexOf("tram") >= 0);
    Test.assert(Bvg.otherProducts("1 (U2)").indexOf("subway") < 0);
    Assert.equal(Bvg.otherProducts("2").size(), 0);
    return true;
}
