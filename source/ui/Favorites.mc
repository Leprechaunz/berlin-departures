import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

module Favorites {
    const KEY = "favorites";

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
                menu.deleteItem(list.size() - 1);
                menu.addItem(stopItem(Stop.fromArray(stop.toArray())));
                menu.addItem(nearbyItem());
            }
        }
        save(list);
        return index < 0;
    }

    function createMenu() as Menu2 {
        menu = new WatchUi.Menu2({:title => Format.text(Rez.Strings.Favorites)});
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
        return new WatchUi.MenuItem(Format.text(Rez.Strings.NearbyStops), null, "nearby", {});
    }
}

class FavoritesDelegate extends WatchUi.Menu2InputDelegate {
    private var locator as Locator;

    function initialize(locator as Locator) {
        Menu2InputDelegate.initialize();
        self.locator = locator;
    }

    function onSelect(item as MenuItem) as Void {
        var stop = item.getId();
        if (stop instanceof Lang.String) {
            var view = new LocateView(locator);
            WatchUi.pushView(view, new LocateDelegate(view), WatchUi.SLIDE_LEFT);
        } else {
            var view = new DeparturesView(stop as Stop);
            WatchUi.pushView(view, new DeparturesDelegate(view), WatchUi.SLIDE_LEFT);
        }
    }
}
