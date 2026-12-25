import Toybox.Communications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Position;
import Toybox.System;
import Toybox.WatchUi;

// Finds the position, loads nearby stops, then replaces itself with the stop menu.
class LocateView extends WatchUi.View {
    enum {
        LOCATING,
        LOADING,
        FAILED
    }

    private var state = LOCATING;
    private var message = "";
    private var lat = 0.0;
    private var lon = 0.0;
    private var walkMinutes = 5;
    private var requestedAt = 0;
    private var visible = false;

    function initialize() {
        View.initialize();
    }

    function onShow() as Void {
        visible = true;
        if (state == LOCATING) {
            startGps();
        } else if (state == LOADING) {
            requestStops(); // cancelled when the screen was hidden
        }
    }

    function onHide() as Void {
        visible = false;
        stopGps();
        Communications.cancelAllRequests();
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
        requestStops();
        WatchUi.requestUpdate();
        return true;
    }

    private function requestStops() {
        walkMinutes = 5;
        if (Transitous.isActive()) {
            requestBackup();
        } else {
            requestedAt = System.getTimer();
            Bvg.request("/locations/nearby", {
                "latitude" => lat.format("%.4f"),
                "longitude" => lon.format("%.4f"),
                "results" => "8",
                "poi" => "false",
                "linesOfStops" => "false"
            }, method(:onNearby));
        }
    }

    // This endpoint returns a top-level JSON array. Garmin only promises support
    // for top-level objects, so a watch may answer -400 here. In that case we ask
    // another endpoint, which wraps the stops in an object.
    function onNearby(code, data) {
        if (Bvg.isObsolete(visible, code)) {
            return;
        }
        if (code == 200 && data instanceof Lang.Array) {
            var items = [];
            for (var i = 0; i < data.size(); i++) {
                items.add(Bvg.parseStop(data[i], data[i]["distance"] + " m"));
            }
            showStops(items);
        } else if (code == 200 || Bvg.isTooLarge(code)
            || (code == -400 && System.getTimer() - requestedAt < 7000)) {
            // During an outage -400 comes only after about 10 seconds
            requestReachable();
        } else {
            useBackup(code);
        }
    }

    private function requestReachable() {
        Bvg.request("/stops/reachable-from", {
            "latitude" => lat.format("%.4f"),
            "longitude" => lon.format("%.4f"),
            "address" => "here",
            "maxDuration" => walkMinutes.toString(),
            "maxTransfers" => "0"
        }, method(:onReachable));
    }

    function onReachable(code, data) {
        if (Bvg.isObsolete(visible, code)) {
            return;
        }
        if (code == 200 && data instanceof Lang.Dictionary && data["reachable"] != null) {
            var items = [];
            var groups = data["reachable"];
            for (var i = 0; i < groups.size(); i++) {
                var stops = groups[i]["stations"];
                for (var j = 0; j < stops.size() && items.size() < 8; j++) {
                    items.add(Bvg.parseStop(stops[j], groups[i]["duration"] + " min"));
                }
            }
            showStops(items);
        } else if (code == 502 && walkMinutes == 5) {
            // The API answers 502 when nothing is reachable in that time
            walkMinutes = 10;
            requestReachable();
        } else {
            useBackup(code);
        }
    }

    private function useBackup(code) {
        if (Bvg.isServiceError(code)) {
            Transitous.activate();
            requestBackup();
        } else {
            fail(Bvg.errorText(code));
        }
    }

    private function requestBackup() {
        Transitous.request("/v1/reverse-geocode", {
            "place" => lat.format("%.4f") + "," + lon.format("%.4f"),
            "type" => "STOP"
        }, method(:onBackupStops));
    }

    // Again a top-level array. If the watch rejects it, collect the stops from
    // the departures around us, which come in an object.
    function onBackupStops(code, data) {
        if (Bvg.isObsolete(visible, code)) {
            return;
        }
        if (code == 200 && data instanceof Lang.Array) {
            showStops(Transitous.parseStops(data, lat, lon));
        } else if (code == 200 || code == -400) {
            Transitous.request("/v5/stoptimes", {
                "center" => lat.format("%.4f") + "," + lon.format("%.4f"),
                "radius" => "500",
                "n" => "4"
            }, method(:onBackupDepartures));
        } else {
            failBackup(code);
        }
    }

    function onBackupDepartures(code, data) {
        if (Bvg.isObsolete(visible, code)) {
            return;
        }
        if (code == 200 && data instanceof Lang.Dictionary && data["stopTimes"] != null) {
            var places = [];
            for (var i = 0; i < data["stopTimes"].size(); i++) {
                places.add(data["stopTimes"][i]["place"]);
            }
            showStops(Transitous.parseStops(places, lat, lon));
        } else {
            failBackup(code);
        }
    }

    private function failBackup(code) {
        Transitous.deactivate(); // the next attempt starts with BVG again
        fail(Bvg.errorText(code));
    }

    private function showStops(items) {
        if (items.size() == 0) {
            fail("No stops nearby");
            return;
        }
        var menu = new WatchUi.Menu2({:title => "Stops"});
        for (var i = 0; i < items.size(); i++) {
            menu.addItem(Favorites.stopItem(items[i]));
        }
        menu.addItem(new WatchUi.MenuItem("Search again",
            Transitous.isActive() ? "Data: transitous.org/sources" : null, "refresh", {}));
        WatchUi.switchToView(menu, new StopsDelegate(), WatchUi.SLIDE_LEFT);
    }

    private function fail(message) {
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
            var view = new DeparturesView(stop);
            WatchUi.pushView(view, new DeparturesDelegate(view), WatchUi.SLIDE_LEFT);
        }
    }
}
