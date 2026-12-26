import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class LocateView extends WatchUi.View {
    private var locator as Locator;
    private var loader as StopsLoader;
    private var place as Place? = null;
    private var error as String? = null;

    function initialize(locator as Locator) {
        View.initialize();
        self.locator = locator;
        loader = new StopsLoader(new HttpClient());
    }

    function onShow() as Void {
        locator.listen(method(:onPlace));
        loadStops();
    }

    function onHide() as Void {
        locator.unlisten();
        loader.cancel();
    }

    function onPlace(found as Place) as Void {
        // While loading, the list itself reacts to the new place
        if (place == null || error != null) {
            loadStops();
        }
    }

    function loadStops() as Void {
        var latest = locator.lastPlace();
        place = latest;
        error = null;
        if (latest != null) {
            loader.start(latest.lat, latest.lon, method(:showStops), method(:fail));
        }
        WatchUi.requestUpdate();
    }

    function retry() as Void {
        if (error != null) {
            locator.start();
            loadStops();
        }
    }

    function showStops(stops as Array<Stop>) as Void {
        var shown = place;
        if (shown == null || stops.size() == 0) {
            fail(Format.text(Rez.Strings.NoStops));
            return;
        }
        var menu = new StopsMenu(new HttpClient(), locator, shown, stops);
        WatchUi.switchToView(menu, new StopsDelegate(menu), WatchUi.SLIDE_LEFT);
    }

    function fail(message as String) as Void {
        error = message;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        var title = Format.text(Rez.Strings.LoadingStops);
        var hint = "";
        if (error != null) {
            title = error;
            hint = Format.text(Input.hasUpButton() ? Rez.Strings.RetryHint : Rez.Strings.RetryHintTouch);
        } else if (place == null) {
            title = Format.text(Rez.Strings.FindingGps);
            hint = Format.text(Rez.Strings.NoLastPosition);
        }

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        var x = dc.getWidth() / 2;
        var height = dc.getHeight();
        var center = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.drawText(x, height * 44 / 100, Graphics.FONT_SMALL, title, center);
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, height * 60 / 100, Graphics.FONT_XTINY, hint, center);
    }
}

class LocateDelegate extends WatchUi.BehaviorDelegate {
    private var view as LocateView;

    function initialize(view as LocateView) {
        BehaviorDelegate.initialize();
        self.view = view;
    }

    function onSelect() as Boolean {
        view.retry();
        return true;
    }
}
