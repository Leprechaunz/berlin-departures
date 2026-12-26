import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Time;
import Toybox.Timer;
import Toybox.WatchUi;

// The card in the glance list: the first favorite, or else the nearest stop
(:glance)
class DeparturesGlance extends WatchUi.GlanceView {
    private const REFRESH_MS = 60000;
    // A glance has only 64 KB of memory
    private const RESULTS = 6;
    private const BACKUP_RESULTS = 2;

    private var stop as Stop? = null;
    private var board as Board? = null;
    private var error as String? = null;
    private var stopsLoader as StopsLoader? = null;
    private var loader as DeparturesLoader? = null;
    private var timer as Timer.Timer;

    function initialize() {
        GlanceView.initialize();
        timer = new Timer.Timer();
        var favorites = Favorites.load();
        var saved = Board.load();
        if (favorites.size() > 0) {
            stop = favorites[0];
        }
        var favorite = stop;
        if (saved != null && (favorite == null
                || (saved.stop.isSame(favorite) && saved.stop.isSamePlatform(favorite)))) {
            board = saved;
        }
    }

    function onShow() as Void {
        load();
        timer.start(method(:load), REFRESH_MS, true);
    }

    function onHide() as Void {
        timer.stop();
        if (stopsLoader != null) {
            stopsLoader.cancel();
        }
        if (loader != null) {
            loader.cancel();
            loader = null;
        }
    }

    function load() as Void {
        WatchUi.requestUpdate();
        if (stop == null) {
            findStop();
        } else if (loader != null) {
            loader.load();
        } else {
            loadDepartures(stop as Stop);
        }
    }

    // Uses the last known position: a glance is too short to wait for GPS
    private function findStop() as Void {
        var place = new Locator().lastPlace();
        var saved = board;
        if (place == null && saved != null) {
            loadDepartures(saved.stop);
            return;
        }
        if (place == null) {
            place = Place.berlin();
        }
        var nearby = new StopsLoader(new HttpClient());
        nearby.limit(1);
        stopsLoader = nearby;
        nearby.start(place.lat, place.lon, method(:onStops), method(:onError));
    }

    function onStops(stops as Array<Stop>) as Void {
        stopsLoader = null;
        if (stops.size() == 0) {
            onError(Format.text(Rez.Strings.NoStops));
        } else {
            loadDepartures(stops[0]);
        }
    }

    private function loadDepartures(stop as Stop) as Void {
        self.stop = stop;
        var departures = new DeparturesLoader(new HttpClient(), stop);
        departures.limit(RESULTS, BACKUP_RESULTS);
        var platform = stop.platform;
        if (platform != null) {
            departures.search(platform);
        }
        loader = departures;
        departures.start(method(:onDepartures), method(:onError));
    }

    function onDepartures(departures as Array<Departure>, fromBackup as Boolean) as Void {
        var shown = stop as Stop;
        var loaded = new Board(shown, Platforms.chosen(shown.platform, departures, fromBackup),
            Time.now().value());
        loaded.save();
        board = loaded;
        error = null;
        WatchUi.requestUpdate();
    }

    function onError(message as String) as Void {
        error = message;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        var left = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        var font = Graphics.FONT_GLANCE;
        var height = dc.getHeight();
        var shownStop = board != null ? board.stop : stop;
        var title = shownStop != null ? Format.shortName(shownStop.name) : Format.text(Rez.Strings.AppName);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        // The round edge cuts the end of the upper row
        dc.drawText(0, height * 28 / 100, font, Draw.fit(dc, title, font, dc.getWidth() * 9 / 10), left);

        var y = height * 72 / 100;
        if (!drawDepartures(dc, y)) {
            var text = error;
            if (text == null) {
                text = Format.text(board != null && board.isFresh(Time.now().value())
                    ? Rez.Strings.NoDepartures : Rez.Strings.Loading);
            }
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(0, y, font, Draw.fit(dc, text, font, dc.getWidth()), left);
        }
    }

    // As many departures as fit in one row, false if there are none
    private function drawDepartures(dc as Dc, y as Number) as Boolean {
        var shown = board;
        if (shown == null) {
            return false;
        }
        var left = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        var font = Graphics.FONT_GLANCE;
        var now = Time.now().value();
        var space = dc.getTextWidthInPixels(" ", font);
        var list = Draw.catchable(shown.departures, now);
        var x = 0;
        for (var i = 0; i < list.size(); i++) {
            var time = Draw.minutes(list[i].time as Number, now);
            var lineWidth = LineBadge.width(dc, list[i].line, list[i].transport, font) + space;
            var timeWidth = dc.getTextWidthInPixels(time, font);
            if (x > 0 && x + lineWidth + timeWidth > dc.getWidth()) {
                break;
            }
            LineBadge.draw(dc, x, y, list[i].line, list[i].transport, font);
            dc.setColor(shown.isFresh(now) ? Graphics.COLOR_GREEN : Graphics.COLOR_LT_GRAY,
                Graphics.COLOR_TRANSPARENT);
            dc.drawText(x + lineWidth, y, font, time, left);
            x += lineWidth + timeWidth + 2 * space;
        }
        return x > 0;
    }
}
