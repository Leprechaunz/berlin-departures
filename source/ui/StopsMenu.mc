import Toybox.Lang;
import Toybox.Time;
import Toybox.WatchUi;

class StopsMenu extends WatchUi.Menu2 {
    private const MOVED_METERS = 150;

    private var client as HttpClient;
    private var locator as Locator;
    private var place as Place;
    private var nextPlace as Place;
    private var count as Number = 0;
    private var loader as StopsLoader? = null;

    function initialize(client as HttpClient, locator as Locator, place as Place, stops as Array<Stop>) {
        Menu2.initialize({:title => ""});
        self.client = client;
        self.locator = locator;
        self.place = place;
        nextPlace = place;
        fill(stops);
    }

    function onShow() as Void {
        Menu2.onShow();
        locator.listen(method(:onPlace));
        var latest = locator.lastPlace();
        if (latest != null) {
            onPlace(latest);
        }
    }

    function onHide() as Void {
        Menu2.onHide();
        locator.unlisten();
        forgetLoader();
    }

    function searchGps() as Void {
        locator.start();
        setTitle(Format.text(Rez.Strings.FindingGps));
        WatchUi.requestUpdate();
    }

    function onPlace(found as Place) as Void {
        if (Transitous.distance(place.lat, place.lon, found.lat, found.lon) < MOVED_METERS) {
            place = found;
            updateTitle();
            return;
        }
        forgetLoader();
        nextPlace = found;
        loader = new StopsLoader(client);
        loader.start(found.lat, found.lon, method(:onStops), method(:onError));
    }

    function onStops(stops as Array<Stop>) as Void {
        loader = null;
        place = nextPlace;
        fill(stops);
    }

    function onError(message as String) as Void {
        loader = null;
        setTitle(message);
        WatchUi.requestUpdate();
    }

    private function fill(stops as Array<Stop>) as Void {
        while (count > 0) {
            count--;
            deleteItem(count);
        }
        for (var i = 0; i < stops.size(); i++) {
            addItem(Favorites.stopItem(stops[i]));
        }
        addItem(new WatchUi.MenuItem(Format.text(Rez.Strings.UpdatePosition),
            Transitous.isActive() ? Format.text(Rez.Strings.DataSource) : null, "refresh", {}));
        count = stops.size() + 1;
        updateTitle();
    }

    private function updateTitle() as Void {
        if (place.time == 0) {
            setTitle(Format.text(Rez.Strings.Berlin));
        } else if (locator.isOld(place)) {
            setTitle(Format.age(Time.now().value() - place.time));
        } else {
            setTitle(Format.text(Rez.Strings.Stops));
        }
        WatchUi.requestUpdate();
    }

    // Without cancelling requests: that would also stop those of the next screen
    private function forgetLoader() as Void {
        if (loader != null) {
            loader.forget();
            loader = null;
        }
    }
}

class StopsDelegate extends WatchUi.Menu2InputDelegate {
    private var menu as StopsMenu;

    function initialize(menu as StopsMenu) {
        Menu2InputDelegate.initialize();
        self.menu = menu;
    }

    function onSelect(item as MenuItem) as Void {
        var stop = item.getId();
        if (stop instanceof Lang.String) {
            menu.searchGps();
        } else {
            var view = new DeparturesView(stop as Stop);
            WatchUi.pushView(view, new DeparturesDelegate(view), WatchUi.SLIDE_LEFT);
        }
    }
}
