import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

// Stops saved on the watch, as [id, name, note, lat, lon]
module Favorites {
    const KEY = "favorites";

    // The start menu, if it is open below the current screen
    var _menu = null;

    function load() {
        var list = Application.Storage.getValue(KEY);
        return list != null ? list : [];
    }

    // Position of the stop in the list, or -1
    function indexOf(list, stop) {
        for (var i = 0; i < list.size(); i++) {
            if (stop[0] != null ? stop[0].equals(list[i][0]) : stop[1].equals(list[i][1])) {
                return i;
            }
        }
        return -1;
    }

    function contains(stop) {
        return indexOf(load(), stop) >= 0;
    }

    // Saves or removes the stop. Returns true if it is a favorite now.
    function toggle(stop) {
        var list = load();
        var index = indexOf(list, stop);
        if (index >= 0) {
            list.remove(list[index]);
            if (_menu != null) {
                _menu.deleteItem(index);
            }
        } else {
            var saved = [stop[0], stop[1], null, stop[3], stop[4]]; // the distance gets outdated
            list.add(saved);
            if (_menu != null) {
                _menu.deleteItem(list.size() - 1); // "Nearby stops" stays the last item
                _menu.addItem(stopItem(saved));
                _menu.addItem(nearbyItem());
            }
        }
        Application.Storage.setValue(KEY, list);
        return index < 0;
    }

    function createMenu() {
        var menu = new WatchUi.Menu2({:title => "Favorites"});
        var list = load();
        for (var i = 0; i < list.size(); i++) {
            menu.addItem(stopItem(list[i]));
        }
        menu.addItem(nearbyItem());
        _menu = menu;
        return menu;
    }

    function stopItem(stop) {
        return new WatchUi.MenuItem(Bvg.shortName(stop[1]), stop[2], stop, {});
    }

    function nearbyItem() {
        return new WatchUi.MenuItem("Nearby stops", null, "nearby", {});
    }
}

class FavoritesDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as MenuItem) as Void {
        var stop = item.getId();
        if (stop instanceof Lang.String) { // "nearby"
            var view = new LocateView();
            WatchUi.pushView(view, new LocateDelegate(view), WatchUi.SLIDE_LEFT);
        } else {
            var view = new DeparturesView(stop);
            WatchUi.pushView(view, new DeparturesDelegate(view), WatchUi.SLIDE_LEFT);
        }
    }
}
