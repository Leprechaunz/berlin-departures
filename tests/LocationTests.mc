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
class QuietLocator extends Locator {
    function initialize() {
        Locator.initialize();
    }

    protected function showToast() as Void {
    }
}

(:test)
function testLocator(logger as Logger) as Boolean {
    var locator = new QuietLocator();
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
    locator.stop();
    return true;
}

(:test)
function testStopsFollowThePlace(logger as Logger) as Boolean {
    var client = new FakeClient();
    var now = Time.now().value();
    Transitous.deactivate();
    var stop = new Stop("1", "Old", null, 52.5, 13.4);
    var menu = new StopsMenu(client, new QuietLocator(), new Place(52.5, 13.4, now - 9000), [stop] as Array<Stop>);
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
    Test.assert(menu.getItem(2) == null);
    menu.onPlace(new Place(52.5216, 13.4113, now));
    Assert.equal(client.urls.size(), 2);
    return true;
}

(:test)
function testBerlinIsReplacedByTheFirstFix(logger as Logger) as Boolean {
    var client = new FakeClient();
    Transitous.deactivate();
    var stop = new Stop("1", "Old", null, 52.5, 13.4);
    var menu = new StopsMenu(client, new QuietLocator(), Place.berlin(), [stop] as Array<Stop>);
    menu.onPlace(new Place(52.4751, 13.3653, Time.now().value()));
    client.assertLast(1, "locations/nearby");
    client.answer(200, [Fakes.bvgStop()]);
    Assert.equal(Fakes.label(menu, 0), "S+U Alexanderplatz Bhf");
    return true;
}
