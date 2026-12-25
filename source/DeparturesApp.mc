import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class DeparturesApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        if (Favorites.load().size() > 0) {
            return [Favorites.createMenu(), new FavoritesDelegate()];
        }
        var view = new LocateView();
        return [view, new LocateDelegate(view)];
    }
}
