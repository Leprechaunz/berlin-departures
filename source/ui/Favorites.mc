import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

(:glance)
module Favorites {
    const KEY = "favorites";

    var menu as Menu2? = null;

    function load() as Array<Stop> {
        var saved = Application.Storage.getValue(KEY) as Array<SavedStop>?;
        var result = [] as Array<Stop>;
        if (saved != null) {
            for (var i = 0; i < saved.size(); i++) {
                result.add(Stop.fromArray(saved[i]));
            }
        }
        return result;
    }

    function save(list as Array<Stop>) as Void {
        var data = [] as Array<SavedStop>;
        for (var i = 0; i < list.size(); i++) {
            data.add(list[i].toArray());
        }
        Application.Storage.setValue(KEY, data as Application.Storage.ValueType);
    }

    function indexOf(list as Array<Stop>, stop as Stop) as Number {
        for (var i = 0; i < list.size(); i++) {
            if (stop.isSame(list[i])) {
                return i;
            }
        }
        return -1;
    }

    function find(stop as Stop) as Stop? {
        var list = load();
        var index = indexOf(list, stop);
        return index >= 0 ? list[index] : null;
    }

    // Removes the stop, or moves it to another platform if that one is given
    function toggle(stop as Stop) as Boolean {
        var list = load();
        var openMenu = menu;
        var index = indexOf(list, stop);
        if (index >= 0 && !list[index].isSamePlatform(stop)) {
            list[index] = stop;
            save(list);
            if (openMenu != null) {
                openMenu.updateItem(stopItem(Stop.fromArray(stop.toArray())), index);
            }
            return true;
        }
        if (index >= 0) {
            list.remove(list[index]);
            if (openMenu != null) {
                openMenu.deleteItem(index);
            }
        } else {
            list.add(stop);
            if (openMenu != null) {
                openMenu.deleteItem(list.size());
                openMenu.deleteItem(list.size() - 1);
                openMenu.addItem(stopItem(Stop.fromArray(stop.toArray())));
                addLastItems(openMenu);
            }
        }
        save(list);
        return index < 0;
    }

    (:typecheck(disableGlanceCheck))
    function createMenu() as Menu2 {
        var newMenu = new WatchUi.Menu2({:title => Format.text(Rez.Strings.Favorites)});
        var list = load();
        for (var i = 0; i < list.size(); i++) {
            newMenu.addItem(stopItem(list[i]));
        }
        addLastItems(newMenu);
        menu = newMenu;
        return newMenu;
    }

    function stopItem(stop as Stop) as MenuItem {
        return new WatchUi.MenuItem(Format.shortName(stop.name), stop.note, stop, {});
    }

    (:typecheck(disableGlanceCheck))
    function addLastItems(menu as Menu2) as Void {
        menu.addItem(new WatchUi.MenuItem(Format.text(Rez.Strings.NearbyStops), null, "nearby", {}));
        menu.addItem(transportItem());
    }

    (:typecheck(disableGlanceCheck))
    function transportItem() as MenuItem {
        return new WatchUi.MenuItem(Format.text(Rez.Strings.Transport), TransportMenu.summary(), "transport", {});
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
        if ("transport".equals(stop)) {
            TransportMenu.open(item);
        } else if (stop instanceof Lang.String) {
            var view = new LocateView(locator);
            WatchUi.pushView(view.progress(), view.progressDelegate(), WatchUi.SLIDE_LEFT);
            view.loadStops();
        } else {
            new DeparturesView(stop as Stop).open();
        }
    }
}
