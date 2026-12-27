import Toybox.Lang;
import Toybox.Test;

(:test)
module DirectionFakes {
    function departure(line as String, direction as String, time as Number?, platform as String) as Departure {
        return new Departure(line, TRANSPORT_TRAM, direction, time, platform);
    }

    function text(list as Array<Direction>) as String {
        var result = "";
        for (var i = 0; i < list.size(); i++) {
            result += list[i].line + " " + list[i].name + " " + list[i].times + "; ";
        }
        return result;
    }

    function tram68() as Array<Departure> {
        return [
            departure("68", "Wendenschloß", 1120, ""),
            departure("68", "S Grünau", 1300, ""),
            departure("68", "Wendenschloß", 1900, ""),
            departure("68", "Alt-Schmöckwitz", 1600, "")
        ] as Array<Departure>;
    }
}

(:test)
function testDirectionsAreGrouped(logger as Logger) as Boolean {
    Assert.equal(DirectionFakes.text(Directions.list(DirectionFakes.tram68(), null, 1000)),
        "68 Wendenschloß [1120, 1900]; 68 S Grünau [1300]; 68 Alt-Schmöckwitz [1600]; ");
    // The first tram has left
    Assert.equal(DirectionFakes.text(Directions.list(DirectionFakes.tram68(), null, 1200)),
        "68 S Grünau [1300]; 68 Alt-Schmöckwitz [1600]; 68 Wendenschloß [1900]; ");
    return true;
}

(:test)
function testSavedPlatformIsFirst(logger as Logger) as Boolean {
    var list = [
        DirectionFakes.departure("U2", "Ruhleben", 1100, "1"),
        DirectionFakes.departure("M1", "Rosenthal", 1200, "Pos. 7"),
        DirectionFakes.departure("U2", "Pankow", 1300, "2")
    ] as Array<Departure>;
    Assert.equal(DirectionFakes.text(Directions.list(list, "2", 1000)),
        "U2 Pankow [1300]; U2 Ruhleben [1100]; M1 Rosenthal [1200]; ");
    return true;
}

(:test)
function testCancelledDirections(logger as Logger) as Boolean {
    var list = [
        DirectionFakes.departure("M1", "Rosenthal", null, ""),
        DirectionFakes.departure("U2", "Pankow", null, ""),
        DirectionFakes.departure("U2", "Pankow", 1300, "")
    ] as Array<Departure>;
    Assert.equal(DirectionFakes.text(Directions.list(list, null, 1000)), "U2 Pankow [1300]; M1 Rosenthal []; ");
    return true;
}
