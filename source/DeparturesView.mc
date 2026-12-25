import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Time;
import Toybox.Timer;
import Toybox.WatchUi;

// Live departures of one stop, reloaded every 30 seconds.
class DeparturesView extends WatchUi.View {
    private const ROWS = 5;
    private const REFRESH_MS = 30000;

    private var stop as Stop;
    private var stopName as String;
    private var departures as Array<Departure>? = null;
    private var fromBackup as Boolean = false;
    private var error as String? = null;
    private var page as Number = 0;
    private var favorite as Boolean;
    private var showHint as Boolean; // explain how to save, until the first favorite exists
    private var loader as DeparturesLoader;
    private var timer as Timer.Timer;

    function initialize(stop as Stop) {
        View.initialize();
        self.stop = stop;
        stopName = Format.shortName(stop.name);
        favorite = Favorites.contains(stop);
        showHint = Favorites.load().size() == 0;
        loader = new DeparturesLoader(new HttpClient(), stop);
        timer = new Timer.Timer();
    }

    function onShow() as Void {
        loader.start(method(:show), method(:fail));
        WatchUi.requestUpdate();
        timer.start(method(:load), REFRESH_MS, true);
    }

    function onHide() as Void {
        timer.stop();
        loader.cancel();
    }

    function load() as Void {
        WatchUi.requestUpdate(); // keeps the minutes correct even when offline
        loader.load();
    }

    function show(departures as Array<Departure>, fromBackup as Boolean) as Void {
        self.departures = departures;
        self.fromBackup = fromBackup;
        error = null;
        WatchUi.requestUpdate();
    }

    function fail(message as String) as Void {
        error = message;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        var center = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        var cx = dc.getWidth() / 2;
        var height = dc.getHeight();

        var titleY = height * 13 / 100;
        // Favorites have a yellow title
        dc.setColor(favorite ? Graphics.COLOR_YELLOW : Graphics.COLOR_WHITE,
            Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, titleY, Graphics.FONT_XTINY,
            fit(dc, stopName, 2 * halfWidth(dc, titleY)), center);

        var now = Time.now().value();
        var shown = upcoming(now);
        var pages = pageCount(shown);
        if (page >= pages) {
            page = pages - 1; // the list got shorter after a reload
        }
        var first = page * ROWS;
        for (var i = first; i < shown.size() && i < first + ROWS; i++) {
            drawRow(dc, height * (27 + 13 * (i - first)) / 100, shown[i], now);
        }

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        if (shown.size() == 0 && error == null) {
            dc.drawText(cx, height / 2, Graphics.FONT_SMALL,
                departures == null ? "Loading..." : "No departures", center);
        }
        if (error != null) {
            dc.setColor(Graphics.COLOR_ORANGE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, shown.size() == 0 ? height / 2 : height * 91 / 100,
                Graphics.FONT_XTINY, error, center);
        } else {
            var footer = fromBackup ? "Transitous" : "";
            if (pages > 1) {
                footer += " " + (page + 1) + "/" + pages;
            }
            if (showHint && !fromBackup && page == 0) {
                footer = "Hold UP: save";
            }
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, height * 91 / 100, Graphics.FONT_XTINY, footer, center);
        }
    }

    function toggleFavorite() {
        favorite = Favorites.toggle(stop);
        showHint = false;
        if (WatchUi has :showToast) {
            WatchUi.showToast(favorite ? "Saved" : "Removed", null);
        }
        WatchUi.requestUpdate();
    }

    // UP and DOWN buttons: step is -1 or 1
    function turnPage(step) {
        var newPage = page + step;
        if (newPage >= 0 && newPage < pageCount(upcoming(Time.now().value()))) {
            page = newPage;
            WatchUi.requestUpdate();
        }
    }

    // Loaded departures without those that have already left
    private function upcoming(now as Number) as Array<Departure> {
        var result = [] as Array<Departure>;
        if (departures != null) {
            for (var i = 0; i < departures.size(); i++) {
                var time = departures[i].time;
                if (time == null || time > now - 60) { // times are rounded to minutes
                    result.add(departures[i]);
                }
            }
        }
        return result;
    }

    private function pageCount(list) {
        return list.size() == 0 ? 1 : (list.size() + ROWS - 1) / ROWS;
    }

    private function drawRow(dc as Dc, y as Number, departure as Departure, now as Number) {
        var font = Graphics.FONT_XTINY;
        var left = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        var right = Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER;
        var half = halfWidth(dc, y);
        var x1 = dc.getWidth() / 2 - half;
        var x2 = dc.getWidth() / 2 + half;

        var time = "X"; // cancelled
        if (departure.time != null) {
            var minutes = (departure.time - now) / 60;
            time = minutes <= 0 ? "now" : minutes + "'";
        }

        dc.setColor(Graphics.COLOR_BLUE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x1, y, font, departure.line, left);
        dc.setColor(departure.time == null ? Graphics.COLOR_RED : Graphics.COLOR_GREEN,
            Graphics.COLOR_TRANSPARENT);
        dc.drawText(x2, y, font, time, right);

        var textX = x1 + dc.getTextWidthInPixels(departure.line, font) + 8;
        var room = x2 - dc.getTextWidthInPixels(time, font) - 8 - textX;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(textX, y, font, fit(dc, departure.direction, room), left);
    }

    // Half of the usable width of the round screen at height y
    private function halfWidth(dc, y) {
        var r = dc.getWidth() / 2;
        var edge = (y > r ? y - r : r - y) + 10; // about half the text height
        return Math.sqrt(r * r - edge * edge).toNumber() - 4;
    }

    private function fit(dc, text, width) {
        if (dc.getTextWidthInPixels(text, Graphics.FONT_XTINY) <= width) {
            return text;
        }
        while (text.length() > 1
            && dc.getTextWidthInPixels(text + "..", Graphics.FONT_XTINY) > width) {
            text = text.substring(0, text.length() - 1);
        }
        return text + "..";
    }
}

class DeparturesDelegate extends WatchUi.BehaviorDelegate {
    private var view;

    function initialize(view) {
        BehaviorDelegate.initialize();
        self.view = view;
    }

    // START button: reload now
    function onSelect() as Boolean {
        view.load();
        return true;
    }

    // Holding UP
    function onMenu() as Boolean {
        view.toggleFavorite();
        return true;
    }

    // DOWN button
    function onNextPage() as Boolean {
        view.turnPage(1);
        return true;
    }

    // UP button
    function onPreviousPage() as Boolean {
        view.turnPage(-1);
        return true;
    }
}
