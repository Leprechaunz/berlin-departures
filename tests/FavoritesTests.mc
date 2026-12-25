import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;

(:test)
function testFavorites(logger as Logger) as Boolean {
    var before = Favorites.load();
    Application.Storage.deleteValue(Favorites.KEY);
    var alex = ["900100003", "S+U Alexanderplatz Bhf (Berlin)", "138 m", 52.5215, 13.4113];
    var noId = [null, "Berlin Alexanderplatz", "169 m", 52.5232, 13.4145];

    Test.assertEqual(Favorites.load().size(), 0);
    Test.assert(Favorites.toggle(alex));
    Test.assert(Favorites.toggle(noId));
    Test.assert(Favorites.contains(alex));
    Test.assert(Favorites.contains(noId));
    Test.assertEqual(Favorites.load().size(), 2);
    Test.assert(Favorites.load()[0][2] == null); // the old distance is not saved
    Test.assert(!Favorites.toggle(alex));
    Test.assert(!Favorites.contains(alex));
    Test.assert(Favorites.contains(noId));

    Application.Storage.setValue(Favorites.KEY, before);
    return true;
}

(:test)
function testFavoritesMenuFollowsChanges(logger as Logger) as Boolean {
    var before = Favorites.load();
    Application.Storage.deleteValue(Favorites.KEY);
    var a = ["900000001", "A", null, 52.5, 13.4];
    var b = ["900000002", "B", null, 52.5, 13.4];
    Favorites.toggle(a);
    var menu = Favorites.createMenu();
    Favorites.toggle(b);
    Test.assertEqual(menu.getItem(0).getLabel(), "A");
    Test.assertEqual(menu.getItem(1).getLabel(), "B");
    Test.assertEqual(menu.getItem(2).getLabel(), "Nearby stops");
    Favorites.toggle(a);
    Test.assertEqual(menu.getItem(0).getLabel(), "B");
    Test.assertEqual(menu.getItem(1).getLabel(), "Nearby stops");
    Test.assert(menu.getItem(2) == null);

    Favorites.menu = null;
    Application.Storage.setValue(Favorites.KEY, before);
    return true;
}
