import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Position;
import Toybox.WatchUi;

// Finds the position, then replaces itself with a menu of nearby stops.
class LocateView extends WatchUi.View {
    enum {
        LOCATING,
        LOADING,
        FAILED
    }

    private var state as Number = LOCATING;
    private var message as String = "";
    private var lat as Float or Double = 0.0;
    private var lon as Float or Double = 0.0;
    private var loader as StopsLoader;

    function initialize() {
        View.initialize();
        loader = new StopsLoader(new HttpClient());
    }

    function onShow() as Void {
        if (state == LOCATING) {
            startGps();
        } else if (state == LOADING) {
            loadStops(); // cancelled when the screen was hidden
        }
    }

    function onHide() as Void {
        stopGps();
        loader.cancel();
    }

    // START button
    function onStart() {
        if (state == LOCATING) {
            // Do not wait for a fresh fix (useful indoors)
            if (!usePosition(Position.getInfo().position)) {
                message = "No last position";
                WatchUi.requestUpdate();
            }
        } else if (state == FAILED) {
            state = LOCATING;
            message = "";
            startGps();
            WatchUi.requestUpdate();
        }
    }

    private function startGps() {
        Position.enableLocationEvents(Position.LOCATION_CONTINUOUS, method(:onPosition));
    }

    private function stopGps() {
        Position.enableLocationEvents(Position.LOCATION_DISABLE, method(:onPosition));
    }

    function onPosition(info as Position.Info) as Void {
        var accuracy = info.accuracy;
        if (state == LOCATING && accuracy != null && accuracy >= Position.QUALITY_POOR) {
            usePosition(info.position);
        }
    }

    private function usePosition(position) {
        if (position == null) {
            return false;
        }
        var degrees = position.toDegrees();
        // The watch reports 180/180 when it has no position at all
        if (degrees[0] > 90 || degrees[0] < -90 || degrees[1] >= 180) {
            return false;
        }
        stopGps();
        lat = degrees[0];
        lon = degrees[1];
        state = LOADING;
        loadStops();
        WatchUi.requestUpdate();
        return true;
    }

    private function loadStops() as Void {
        loader.start(lat, lon, method(:showStops), method(:fail));
    }

    function showStops(stops as Array<Stop>) as Void {
        if (stops.size() == 0) {
            fail("No stops nearby");
            return;
        }
        var menu = new WatchUi.Menu2({:title => "Stops"});
        for (var i = 0; i < stops.size(); i++) {
            menu.addItem(Favorites.stopItem(stops[i]));
        }
        menu.addItem(new WatchUi.MenuItem("Search again",
            Transitous.isActive() ? "Data: transitous.org/sources" : null, "refresh", {}));
        WatchUi.switchToView(menu, new StopsDelegate(), WatchUi.SLIDE_LEFT);
    }

    function fail(message as String) as Void {
        state = FAILED;
        self.message = message;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        var title = "Finding GPS...";
        var hint = "START: last position";
        if (state == LOADING) {
            title = "Loading stops...";
            hint = "";
        } else if (state == FAILED) {
            title = message;
            hint = "START: retry";
        } else if (!message.equals("")) {
            hint = message;
        }

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        var x = dc.getWidth() / 2;
        var y = dc.getHeight() / 2;
        var center = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.drawText(x, y - 15, Graphics.FONT_SMALL, title, center);
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y + 25, Graphics.FONT_XTINY, hint, center);
    }
}

class LocateDelegate extends WatchUi.BehaviorDelegate {
    private var view;

    function initialize(view) {
        BehaviorDelegate.initialize();
        self.view = view;
    }

    function onSelect() as Boolean {
        view.onStart();
        return true;
    }
}

class StopsDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as MenuItem) as Void {
        var stop = item.getId();
        if (stop instanceof Lang.String) { // "refresh"
            var view = new LocateView();
            WatchUi.switchToView(view, new LocateDelegate(view), WatchUi.SLIDE_RIGHT);
        } else {
            var view = new DeparturesView(stop as Stop);
            WatchUi.pushView(view, new DeparturesDelegate(view), WatchUi.SLIDE_LEFT);
        }
    }
}
