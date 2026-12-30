import Toybox.Lang;
import Toybox.Position;
import Toybox.Test;
import Toybox.Time;
import Toybox.WatchUi;

(:test)
class FakeListener {
    var place as Place? = null;
    var calls as Number = 0;

    function onPlace(place as Place) as Void {
        calls++;
        self.place = place;
    }
}

(:test)
function testLocator(logger as Logger) as Boolean {
    var locator = new Locator();
    var listener = new FakeListener();
    locator.listen(listener.method(:onPlace));
    locator.onPosition(Fakes.position(180.0, 180.0, Position.QUALITY_GOOD));
    locator.onPosition(Fakes.position(52.5, 13.4, Position.QUALITY_LAST_KNOWN));
    Assert.equal(listener.calls, 0);
    locator.onPosition(Fakes.position(52.5, 13.4, Position.QUALITY_POOR));
    Assert.equal(listener.calls, 1);
    locator.onPosition(Fakes.position(52.6, 13.4, Position.QUALITY_POOR));
    Assert.equal(listener.calls, 1);
    locator.onPosition(Fakes.position(52.7, 13.4, Position.QUALITY_GOOD));
    Assert.equal(listener.calls, 2);
    Test.assert((listener.place as Place).lat > 52.69);
    locator.start();
    locator.onPosition(Fakes.position(52.8, 13.4, Position.QUALITY_POOR));
    Assert.equal(listener.calls, 3);
    locator.stop();
    return true;
}

(:test)
function testStopsFollowThePlace(logger as Logger) as Boolean {
    var client = new FakeClient();
    var now = Time.now().value();
    Transitous.deactivate();
    var stop = new Stop("1", "Old", null, 52.5, 13.4);
    var menu = new StopsMenu(client, new Locator(), new Place(52.5, 13.4, now - 9000), [stop] as Array<Stop>);
    menu.onPlace(new Place(52.5005, 13.4, now));
    Assert.equal(client.urls.size(), 0);
    menu.onPlace(new Place(52.5215, 13.4113, now));
    client.assertLast(1, "locations/nearby");
    client.answer(-104, null);
    Assert.equal(Fakes.label(menu, 0), "Old");
    menu.onPlace(new Place(52.5215, 13.4113, now));
    client.answer(200, [Fakes.bvgStop()]);
    Assert.equal(Fakes.label(menu, 0), "S+U Alexanderplatz Bhf");
    Assert.equal((menu.getItem(1) as MenuItem).getId(), "refresh");
    Assert.equal((menu.getItem(2) as MenuItem).getId(), "transport");
    Test.assert(menu.getItem(3) == null);
    menu.onPlace(new Place(52.5216, 13.4113, now));
    Assert.equal(client.urls.size(), 2);
    return true;
}

(:test)
class FakeStopsMenu extends StopsMenu {
    var reopened as Array<Stop> = [] as Array<Stop>;

    function initialize(client as HttpClient, locator as Locator, place as Place, stops as Array<Stop>) {
        StopsMenu.initialize(client, locator, place, stops);
    }

    function reopen(stops as Array<Stop>) as Void {
        reopened = stops;
    }
}

(:test)
function testUpdatePositionShowsProgress(logger as Logger) as Boolean {
    var client = new FakeClient();
    Transitous.deactivate();
    var place = new Place(52.5215, 13.4113, Time.now().value());
    var stop = new Stop("1", "Old", null, 52.5, 13.4);
    var locator = new Locator();
    var menu = new FakeStopsMenu(client, locator, place, [stop] as Array<Stop>);
    var update = menu.getItem(1) as MenuItem;
    menu.searchGps();
    Assert.equal(update.getSubLabel(), Format.text(Rez.Strings.FindingGps));
    menu.onPlace(place); // loads again although the place is the same
    Assert.equal(update.getSubLabel(), Format.text(Rez.Strings.LoadingStops));
    client.answer(-104, null);
    Assert.equal(update.getSubLabel(), Format.text(Rez.Strings.NoPhone));
    menu.searchGps();
    menu.onPlace(place);
    client.answer(200, [Fakes.bvgStop()]);
    Assert.equal(menu.reopened.size(), 1);
    Assert.equal(menu.reopened[0].id, "900100003");
    menu.onPlace(place);
    Assert.equal(client.urls.size(), 2);
    locator.stop();
    return true;
}

(:test)
function testBerlinIsReplacedByTheFirstFix(logger as Logger) as Boolean {
    var client = new FakeClient();
    Transitous.deactivate();
    var stop = new Stop("1", "Old", null, 52.5, 13.4);
    var menu = new StopsMenu(client, new Locator(), Place.berlin(), [stop] as Array<Stop>);
    menu.onPlace(new Place(52.4751, 13.3653, Time.now().value()));
    client.assertLast(1, "locations/nearby");
    client.answer(200, [Fakes.bvgStop()]);
    Assert.equal(Fakes.label(menu, 0), "S+U Alexanderplatz Bhf");
    return true;
}
