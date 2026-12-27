import Toybox.Lang;
import Toybox.WatchUi;

// Asks which side of the stop to save
module PlatformMenu {
    function create(departures as Array<Departure>) as Menu2 {
        var menu = new WatchUi.Menu2({:title => Format.text(Rez.Strings.Favorites)});
        menu.addItem(new WatchUi.MenuItem(Format.text(Rez.Strings.AllDirections), null, null, {}));
        var platforms = Platforms.known(departures);
        for (var i = 0; i < platforms.size(); i++) {
            var first = Platforms.on(platforms[i], departures)[0];
            menu.addItem(new WatchUi.MenuItem(first.line + " " + first.direction,
                Platforms.label(platforms[i]), platforms[i], {}));
        }
        return menu;
    }
}

class PlatformMenuDelegate extends WatchUi.Menu2InputDelegate {
    private var view as DeparturesView;

    function initialize(view as DeparturesView) {
        Menu2InputDelegate.initialize();
        self.view = view;
    }

    function onSelect(item as MenuItem) as Void {
        var platform = item.getId() as String?;
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        view.save(platform, platform != null ? item.getLabel() : null);
    }
}
