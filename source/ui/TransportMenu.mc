import Toybox.Lang;
import Toybox.WatchUi;

module TransportMenu {
    function create() as Menu2 {
        var menu = new WatchUi.Menu2({:title => MenuTitle.create(Format.text(Rez.Strings.Transport))});
        var shown = Filter.shown();
        for (var i = 0; i < Filter.CHOICES.size(); i++) {
            var transport = Filter.CHOICES[i];
            menu.addItem(new WatchUi.ToggleMenuItem(name(transport), null, transport as Number,
                shown.indexOf(transport) >= 0, {}));
        }
        return menu;
    }

    function open(parent as MenuItem) as Void {
        WatchUi.pushView(create(), new TransportMenuDelegate(parent), WatchUi.SLIDE_LEFT);
    }

    function summary() as String {
        if (!Filter.isActive()) {
            return Format.text(Rez.Strings.AllTransport);
        }
        var shown = Filter.shown();
        var result = name(shown[0]);
        for (var i = 1; i < shown.size(); i++) {
            result += ", " + name(shown[i]);
        }
        return result;
    }

    function name(transport as Transport) as String {
        switch (transport) {
            case TRANSPORT_SUBWAY:
                return Format.text(Rez.Strings.Subway);
            case TRANSPORT_SUBURBAN:
                return Format.text(Rez.Strings.Suburban);
            case TRANSPORT_TRAM:
                return Format.text(Rez.Strings.Tram);
            case TRANSPORT_BUS:
                return Format.text(Rez.Strings.Bus);
            case TRANSPORT_FERRY:
                return Format.text(Rez.Strings.Ferry);
            case TRANSPORT_REGIONAL:
                return Format.text(Rez.Strings.Regional);
            default:
                return Format.text(Rez.Strings.Express);
        }
    }
}

class TransportMenuDelegate extends WatchUi.Menu2InputDelegate {
    private var parent as MenuItem;

    function initialize(parent as MenuItem) {
        Menu2InputDelegate.initialize();
        self.parent = parent;
    }

    function onSelect(item as MenuItem) as Void {
        if (Filter.toggle(item.getId() as Transport)) {
            parent.setSubLabel(TransportMenu.summary());
        } else {
            (item as ToggleMenuItem).setEnabled(true);
            Toast.show(Rez.Strings.KeepOne);
            WatchUi.requestUpdate();
        }
    }
}
