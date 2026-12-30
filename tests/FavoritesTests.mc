import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;
import Toybox.WatchUi;

(:test)
function testFavorites(logger as Logger) as Boolean {
    var before = Favorites.load();
    Application.Storage.deleteValue(Favorites.KEY);
    var alex = new Stop("900100003", "S+U Alexanderplatz Bhf (Berlin)", "138 m", 52.5215, 13.4113);
    var noId = new Stop(null, "Berlin Alexanderplatz", "169 m", 52.5232, 13.4145);

    Assert.equal(Favorites.load().size(), 0);
    Test.assert(Favorites.toggle(alex));
    Test.assert(Favorites.toggle(noId));
    Test.assert(Favorites.find(alex) != null);
    Test.assert(Favorites.find(noId) != null);
    Assert.equal(Favorites.load().size(), 2);
    Test.assert(Favorites.load()[0].note == null);
    Test.assert(!Favorites.toggle(alex));
    Test.assert(Favorites.find(alex) == null);
    Test.assert(Favorites.find(noId) != null);

    Favorites.save(before);
    return true;
}

(:test)
function testFavoritesMenuFollowsChanges(logger as Logger) as Boolean {
    var before = Favorites.load();
    Application.Storage.deleteValue(Favorites.KEY);
    var a = new Stop("900000001", "A", null, 52.5, 13.4);
    var b = new Stop("900000002", "B", null, 52.5, 13.4);
    Favorites.toggle(a);
    var menu = Favorites.createMenu();
    Favorites.toggle(b);
    Assert.equal(Fakes.label(menu, 0), "A");
    Assert.equal(Fakes.label(menu, 1), "B");
    Assert.equal(Fakes.label(menu, 2), Format.text(Rez.Strings.NearbyStops));
    Favorites.toggle(a);
    Assert.equal(Fakes.label(menu, 0), "B");
    Assert.equal(Fakes.label(menu, 1), Format.text(Rez.Strings.NearbyStops));
    Assert.equal((menu.getItem(2) as MenuItem).getId(), "transport");
    Test.assert(menu.getItem(3) == null);

    Favorites.menu = null;
    Favorites.save(before);
    return true;
}

(:test)
function testFavoriteKeepsPlatform(logger as Logger) as Boolean {
    var before = Favorites.load();
    Application.Storage.deleteValue(Favorites.KEY);
    var stop = new Stop("900110006", "U Eberswalder Str.", "138 m", 52.5, 13.4);
    var menu = Favorites.createMenu();

    Test.assert(Favorites.toggle(stop.at("1", "U2 Ruhleben")));
    Assert.equal((Favorites.find(stop) as Stop).platform, "1");
    // Another platform replaces the saved one, the same one is removed
    Test.assert(Favorites.toggle(stop.at("2", "U2 Pankow")));
    Assert.equal(Favorites.load().size(), 1);
    Assert.equal((Favorites.find(stop) as Stop).platform, "2");
    Assert.equal((menu.getItem(0) as MenuItem).getSubLabel(), "U2 Pankow");
    Test.assert(!Favorites.toggle(stop.at("2", "U2 Pankow")));
    Assert.equal(Favorites.load().size(), 0);

    Favorites.menu = null;
    Favorites.save(before);
    return true;
}

(:test)
function testFavoriteOfOldVersion(logger as Logger) as Boolean {
    var before = Favorites.load();
    var saved = [] as Array<SavedStop>;
    saved.add(["900110006", "U Eberswalder Str.", null, 52.5, 13.4]);
    Application.Storage.setValue(Favorites.KEY, saved as Application.Storage.ValueType);
    var stop = Favorites.load()[0];
    Assert.equal(stop.name, "U Eberswalder Str.");
    Test.assert(stop.platform == null);
    Test.assert(Favorites.toggle(stop.at("1", "U2 Ruhleben")));
    Assert.equal(Favorites.load().size(), 1);
    Favorites.save(before);
    return true;
}
