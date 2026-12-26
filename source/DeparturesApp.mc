import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class DeparturesApp extends Application.AppBase {
    private var locator as Locator;

    function initialize() {
        AppBase.initialize();
        locator = new Locator();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        locator.start();
        if (Favorites.load().size() > 0) {
            return [Favorites.createMenu(), new FavoritesDelegate(locator)];
        }
        var view = new LocateView(locator);
        return [view, new LocateDelegate(view)];
    }

    function onStop(state as Dictionary?) as Void {
        locator.stop();
    }
}
