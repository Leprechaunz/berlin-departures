import Toybox.Application;
import Toybox.Lang;
import Toybox.Time;

// The last departures of a stop. The glance shows them until new ones arrive
(:glance)
class Board {
    static const KEY = "board";
    static const FRESH_SECONDS = 120;
    private static const MAX_SAVED = 8;

    var stop as Stop;
    var departures as Array<Departure>;
    var time as Number; // Unix time of loading

    function initialize(stop as Stop, departures as Array<Departure>, time as Number) {
        self.stop = stop;
        self.departures = departures;
        self.time = time;
    }

    function isFresh(now as Number) as Boolean {
        return now - time <= FRESH_SECONDS;
    }

    // The glance shows the first favorite, so other stops must not replace it
    static function remember(stop as Stop, departures as Array<Departure>, fromBackup as Boolean) as Void {
        var favorites = Favorites.load();
        if (favorites.size() == 0 || favorites[0].isSame(stop)) {
            var shown = favorites.size() == 0 ? stop : favorites[0];
            var chosen = Platforms.chosen(shown.platform, departures, fromBackup);
            new Board(shown, chosen, Time.now().value()).save();
        }
    }

    function save() as Void {
        var rows = [] as Array<SavedDeparture>;
        for (var i = 0; i < departures.size() && i < MAX_SAVED; i++) {
            var item = departures[i];
            rows.add([item.line, item.transport as Number, item.time]);
        }
        var data = [time, stop.toArray(), rows] as SavedBoard;
        Application.Storage.setValue(KEY, data as Application.Storage.ValueType);
    }

    static function load() as Board? {
        var saved = Application.Storage.getValue(KEY) as SavedBoard?;
        if (saved == null) {
            return null;
        }
        var departures = [] as Array<Departure>;
        var excluded = Filter.excluded();
        for (var i = 0; i < saved[2].size(); i++) {
            var row = saved[2][i];
            if (excluded.indexOf(row[1] as Transport) < 0) {
                departures.add(new Departure(row[0], row[1] as Transport, "", row[2], ""));
            }
        }
        return new Board(Stop.fromArray(saved[1]), departures, saved[0]);
    }
}
