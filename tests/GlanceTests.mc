import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;

(:test)
module GlanceFakes {
    const NOW = 1798215540;

    function departure(line as String, time as Number?) as Departure {
        return new Departure(line, TRANSPORT_TRAM, "Pankow", time, "");
    }

    function lines(departures as Array<Departure>) as String {
        var result = "";
        for (var i = 0; i < departures.size(); i++) {
            result += departures[i].line + " ";
        }
        return result;
    }
}

(:test)
function testBoardIsSaved(logger as Logger) as Boolean {
    var before = Application.Storage.getValue(Board.KEY);
    var stop = new Stop("900100003", "Alexanderplatz", null, 52.5215, 13.4113);
    var list = [GlanceFakes.departure("M10", GlanceFakes.NOW), GlanceFakes.departure("M4", null)] as Array<Departure>;
    new Board(stop, list, GlanceFakes.NOW).save();

    var board = Board.load() as Board;
    Test.assert(board.stop.isSame(stop));
    Assert.equal(board.departures.size(), 2);
    Assert.equal(board.departures[0].line, "M10");
    Assert.equal(board.departures[0].transport, TRANSPORT_TRAM);
    Assert.equal(board.departures[0].time, GlanceFakes.NOW);
    Test.assert(board.departures[1].time == null);
    Test.assert(board.isFresh(GlanceFakes.NOW + Board.FRESH_SECONDS));
    Test.assert(!board.isFresh(GlanceFakes.NOW + Board.FRESH_SECONDS + 1));

    Application.Storage.deleteValue(Board.KEY);
    Test.assert(Board.load() == null);
    if (before != null) {
        Application.Storage.setValue(Board.KEY, before);
    }
    return true;
}

(:test)
function testBoardKeepsFirstFavorite(logger as Logger) as Boolean {
    var favorites = Favorites.load();
    var before = Application.Storage.getValue(Board.KEY);
    var home = new Stop("900000001", "Home", null, 52.5, 13.4);
    var other = new Stop("900000002", "Other", null, 52.5, 13.4);
    var list = [GlanceFakes.departure("M10", GlanceFakes.NOW)] as Array<Departure>;

    Favorites.save([] as Array<Stop>);
    Board.remember(other, list);
    Assert.equal((Board.load() as Board).stop.name, "Other");
    Favorites.save([home] as Array<Stop>);
    Board.remember(home, list);
    Board.remember(other, list);
    Assert.equal((Board.load() as Board).stop.name, "Home");

    Favorites.save(favorites);
    Application.Storage.deleteValue(Board.KEY);
    if (before != null) {
        Application.Storage.setValue(Board.KEY, before);
    }
    return true;
}

(:test)
function testUpcoming(logger as Logger) as Boolean {
    var now = GlanceFakes.NOW;
    var list = Draw.upcoming([GlanceFakes.departure("gone", now - 60), GlanceFakes.departure("now", now - 59),
        GlanceFakes.departure("cancelled", null), GlanceFakes.departure("later", now + 125)] as Array<Departure>, now);
    Assert.equal(list.size(), 3);
    Assert.equal(list[0].line, "now");
    Assert.equal(Draw.minutes(now - 59, now), Format.text(Rez.Strings.Now));
    Assert.equal(Draw.minutes(now + 125, now), "2'");
    return true;
}

(:test)
function testCatchable(logger as Logger) as Boolean {
    var now = GlanceFakes.NOW;
    var list = [GlanceFakes.departure("gone", now - 60), GlanceFakes.departure("now", now + 59),
        GlanceFakes.departure("cancelled", null)] as Array<Departure>;
    Assert.equal(Draw.catchable(list, now).size(), 1);
    Assert.equal(Draw.catchable(list, now)[0].line, "now");
    list.add(GlanceFakes.departure("later", now + 60));
    Assert.equal(GlanceFakes.lines(Draw.catchable(list, now)), "now later ");
    return true;
}

(:test)
function testCatchableFillsUpWithLeaving(logger as Logger) as Boolean {
    var now = GlanceFakes.NOW;
    var list = [GlanceFakes.departure("a", now), GlanceFakes.departure("b", now), GlanceFakes.departure("c", now),
        GlanceFakes.departure("late", now + 960)] as Array<Departure>;
    Assert.equal(GlanceFakes.lines(Draw.catchable(list, now)), "c late ");
    list.add(GlanceFakes.departure("later", now + 1000));
    Assert.equal(GlanceFakes.lines(Draw.catchable(list, now)), "late later ");
    return true;
}

(:test)
function testGlanceAsksForLess(logger as Logger) as Boolean {
    var client = new FakeClient();
    var screen = new FakeScreen();
    var stops = new StopsLoader(client);
    stops.limit(1);
    stops.start(52.5219, 13.4132, screen.method(:onStops), screen.method(:onError));
    Assert.equal(client.params["results"], "1");

    var loader = new DeparturesLoader(client, new Stop("900100003", "Alexanderplatz", null, 52.5215, 13.4113));
    loader.limit(6, 2);
    loader.start(screen.method(:onDepartures), screen.method(:onError));
    Assert.equal(client.params["results"], "6");
    client.answer(503, null);
    Assert.equal(client.params["n"], "2");
    Transitous.deactivate();
    return true;
}
