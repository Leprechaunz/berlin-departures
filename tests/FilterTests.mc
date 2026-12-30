import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;
import Toybox.WatchUi;

(:test)
module FilterFakes {
    function hide(list as Array<Transport>) as Array<Transport> {
        var before = Filter.excluded();
        Application.Storage.setValue(Filter.KEY, list as Application.Storage.ValueType);
        return before;
    }
}

(:test)
function testFilterKeepsOne(logger as Logger) as Boolean {
    var before = FilterFakes.hide([] as Array<Transport>);
    Test.assert(!Filter.isActive());
    Assert.equal(TransportMenu.summary(), Format.text(Rez.Strings.AllTransport));
    for (var i = 1; i < Filter.CHOICES.size(); i++) {
        Test.assert(Filter.toggle(Filter.CHOICES[i]));
    }
    Test.assert(!Filter.toggle(TRANSPORT_SUBWAY));
    Assert.equal(TransportMenu.summary(), Format.text(Rez.Strings.Subway));
    Test.assert(Filter.toggle(TRANSPORT_TRAM));
    Assert.equal(Filter.shown().size(), 2);
    FilterFakes.hide(before);
    return true;
}

(:test)
function testFilterAtBvg(logger as Logger) as Boolean {
    var before = FilterFakes.hide([TRANSPORT_BUS, TRANSPORT_REGIONAL] as Array<Transport>);
    var client = new FakeClient();
    Fakes.startDepartures(client, new FakeScreen(), "900100003");
    Assert.equal(client.params["bus"], "false");
    Assert.equal(client.params["regional"], "false");
    Test.assert(!client.params.hasKey("express"));
    Test.assert(!client.params.hasKey("tram"));
    FilterFakes.hide(before);
    return true;
}

(:test)
function testFilterAtBackup(logger as Logger) as Boolean {
    var before = FilterFakes.hide([TRANSPORT_SUBURBAN, TRANSPORT_BUS, TRANSPORT_REGIONAL, TRANSPORT_FERRY,
        TRANSPORT_EXPRESS] as Array<Transport>);
    var client = new FakeClient();
    Fakes.startDepartures(client, new FakeScreen(), null);
    Assert.equal(client.params["mode"], "SUBWAY,TRAM");
    FilterFakes.hide([TRANSPORT_SUBWAY, TRANSPORT_SUBURBAN, TRANSPORT_TRAM, TRANSPORT_BUS, TRANSPORT_REGIONAL,
        TRANSPORT_FERRY] as Array<Transport>);
    Fakes.startDepartures(client, new FakeScreen(), null);
    Assert.equal(client.params["mode"], "HIGHSPEED_RAIL,LONG_DISTANCE,NIGHT_RAIL");
    FilterFakes.hide([] as Array<Transport>);
    Fakes.startDepartures(client, new FakeScreen(), null);
    Test.assert(!client.params.hasKey("mode"));
    FilterFakes.hide(before);
    return true;
}

(:test)
function testFilterHidesSavedPlatform(logger as Logger) as Boolean {
    var before = FilterFakes.hide([TRANSPORT_SUBWAY] as Array<Transport>);
    var client = new FakeClient();
    var screen = new FakeScreen();
    var loader = new DeparturesLoader(client, new Stop("900100003", "Alexanderplatz", null, 52.5215, 13.4113));
    loader.search("1 (U2)");
    loader.start(screen.method(:onDepartures), screen.method(:onError));
    Assert.equal(client.urls.size(), 0);
    Assert.equal(screen.calls, 1);
    Assert.equal(screen.departures.size(), 0);
    FilterFakes.hide(before);
    return true;
}

(:test)
function testFilterHidesSavedBoard(logger as Logger) as Boolean {
    var before = FilterFakes.hide([] as Array<Transport>);
    var board = Application.Storage.getValue(Board.KEY);
    var stop = new Stop("900100003", "Alexanderplatz", null, 52.5215, 13.4113);
    new Board(stop, [GlanceFakes.departure("M10", GlanceFakes.NOW)] as Array<Departure>, GlanceFakes.NOW).save();
    Assert.equal((Board.load() as Board).departures.size(), 1);
    FilterFakes.hide([TRANSPORT_TRAM] as Array<Transport>);
    Assert.equal((Board.load() as Board).departures.size(), 0);
    FilterFakes.hide(before);
    Application.Storage.deleteValue(Board.KEY);
    if (board != null) {
        Application.Storage.setValue(Board.KEY, board);
    }
    return true;
}

(:test)
function testTransportMenu(logger as Logger) as Boolean {
    var before = FilterFakes.hide([TRANSPORT_BUS] as Array<Transport>);
    var parent = Favorites.transportItem();
    var menu = TransportMenu.create();
    Test.assert((menu.getItem(0) as ToggleMenuItem).isEnabled());
    var bus = menu.getItem(3) as ToggleMenuItem;
    Test.assert(!bus.isEnabled());
    new TransportMenuDelegate(parent).onSelect(bus);
    Test.assert(!Filter.isActive());
    Assert.equal(parent.getSubLabel(), Format.text(Rez.Strings.AllTransport));
    FilterFakes.hide(before);
    return true;
}
