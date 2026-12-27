import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

(:glance)
class DeparturesApp extends Application.AppBase {
    private var locator as Locator;

    function initialize() {
        AppBase.initialize();
        locator = new Locator();
    }

    (:typecheck(disableGlanceCheck))
    function getInitialView() as [Views] or [Views, InputDelegates] {
        locator.start();
        if (Favorites.load().size() > 0) {
            return [Favorites.createMenu(), new FavoritesDelegate(locator)];
        }
        var view = new LocateView(locator);
        view.loadStops();
        return [view.progress(), view.progressDelegate()];
    }

    function getGlanceView() as [GlanceView] or [GlanceView, GlanceViewDelegate] or Null {
        return [new DeparturesGlance()];
    }

    function onStop(state as Dictionary?) as Void {
        locator.stop();
    }
}
