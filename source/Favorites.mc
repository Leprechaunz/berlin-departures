import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

// Stops saved on the watch
module Favorites {
    const KEY = "favorites";

    // The start menu, if it is open below the current screen
    var menu as Menu2? = null;

    function load() as Array<Stop> {
        var saved = Application.Storage.getValue(KEY) as Array?;
        var result = [] as Array<Stop>;
        if (saved != null) {
            for (var i = 0; i < saved.size(); i++) {
                result.add(Stop.fromArray(saved[i]));
            }
        }
        return result;
    }

    function save(list as Array<Stop>) as Void {
        var data = [];
        for (var i = 0; i < list.size(); i++) {
            data.add(list[i].toArray());
        }
        Application.Storage.setValue(KEY, data);
    }

    // Position of the stop in the list, or -1
    function indexOf(list as Array<Stop>, stop as Stop) as Number {
        for (var i = 0; i < list.size(); i++) {
            if (stop.isSame(list[i])) {
                return i;
            }
        }
        return -1;
    }

    function contains(stop as Stop) as Boolean {
        return indexOf(load(), stop) >= 0;
    }

    // Saves or removes the stop. Returns true if it is a favorite now.
    function toggle(stop as Stop) as Boolean {
        var list = load();
        var index = indexOf(list, stop);
        if (index >= 0) {
            list.remove(list[index]);
            if (menu != null) {
                menu.deleteItem(index);
            }
        } else {
            list.add(stop);
            if (menu != null) {
                menu.deleteItem(list.size() - 1); // "Nearby stops" stays the last item
                menu.addItem(stopItem(Stop.fromArray(stop.toArray())));
                menu.addItem(nearbyItem());
            }
        }
        save(list);
        return index < 0;
    }

    function createMenu() as Menu2 {
        menu = new WatchUi.Menu2({:title => "Favorites"});
        var list = load();
        for (var i = 0; i < list.size(); i++) {
            menu.addItem(stopItem(list[i]));
        }
        menu.addItem(nearbyItem());
        return menu;
    }

    function stopItem(stop as Stop) as MenuItem {
        return new WatchUi.MenuItem(Format.shortName(stop.name), stop.note, stop, {});
    }

    function nearbyItem() as MenuItem {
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
            var view = new DeparturesView(stop as Stop);
            WatchUi.pushView(view, new DeparturesDelegate(view), WatchUi.SLIDE_LEFT);
        }
    }
}
