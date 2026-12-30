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
    private var asked as Boolean = false; // the user chose "Update position"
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
            follow(latest);
        }
    }

    function onHide() as Void {
        Menu2.onHide();
        locator.unlisten();
        asked = false;
        setStatus(sourceNote());
        forgetLoader();
    }

    function searchGps() as Void {
        asked = true;
        locator.start();
        setTitle(MenuTitle.create(Format.text(Rez.Strings.FindingGps)));
        setStatus(Format.text(Rez.Strings.FindingGps));
    }

    function onPlace(found as Place) as Void {
        if (asked) {
            setStatus(Format.text(Rez.Strings.LoadingStops));
            loadStops(found);
        } else {
            follow(found);
        }
    }

    private function follow(found as Place) as Void {
        if (Transitous.distance(place.lat, place.lon, found.lat, found.lon) < MOVED_METERS) {
            place = found;
            updateTitle();
        } else {
            loadStops(found);
        }
    }

    private function loadStops(found as Place) as Void {
        forgetLoader();
        nextPlace = found;
        loader = new StopsLoader(client);
        loader.start(found.lat, found.lon, method(:onStops), method(:onError));
    }

    function onStops(stops as Array<Stop>) as Void {
        loader = null;
        place = nextPlace;
        if (asked) {
            asked = false;
            reopen(stops);
        } else {
            fill(stops);
        }
    }

    // An open menu cannot go back to its first item, a new one starts there
    function reopen(stops as Array<Stop>) as Void {
        var menu = new StopsMenu(client, locator, place, stops);
        WatchUi.switchToView(menu, new StopsDelegate(menu), WatchUi.SLIDE_DOWN);
    }

    function onError(message as String) as Void {
        loader = null;
        asked = false;
        setTitle(MenuTitle.create(message));
        setStatus(message);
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
            sourceNote(), "refresh", {}));
        addItem(Favorites.transportItem());
        count = stops.size() + 2;
        updateTitle();
    }

    private function sourceNote() as String? {
        return Transitous.isActive() ? Format.text(Rez.Strings.DataSource) : null;
    }

    // The text under "Update position": the title is out of sight at the end of the list
    private function setStatus(text as String?) as Void {
        var item = getItem(count - 2);
        if (item != null) {
            item.setSubLabel(text);
        }
        WatchUi.requestUpdate();
    }

    private function updateTitle() as Void {
        if (place.time == 0) {
            setTitle(MenuTitle.create(Format.text(Rez.Strings.Berlin)));
        } else if (locator.isOld(place)) {
            setTitle(MenuTitle.create(Format.age(Time.now().value() - place.time)));
        } else {
            setTitle(MenuTitle.create(Format.text(Rez.Strings.Stops)));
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
        if ("transport".equals(stop)) {
            TransportMenu.open(item);
        } else if (stop instanceof Lang.String) {
            menu.searchGps();
        } else {
            new DeparturesView(stop as Stop).open();
        }
    }
}
