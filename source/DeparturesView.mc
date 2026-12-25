import Toybox.Communications;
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

    private var stop; // [id, name, note, lat, lon], id may be null
    private var stopName;
    private var departures = null; // array of [line, direction, Unix time or null if cancelled]
    private var error = null;
    // Answers of 15 KB were rejected in the simulator, these sizes stay near 10 KB
    private var results = 8;
    private var backupResults = 4;
    private var firstPart = null; // first of two backup answers
    private var fromBackup = false;
    private var page = 0;
    private var favorite;
    private var showHint; // explain how to save, until the first favorite exists
    private var loading = false;
    private var visible = false;
    private var timer;

    function initialize(stop) {
        View.initialize();
        self.stop = stop;
        stopName = Bvg.shortName(stop[1]);
        favorite = Favorites.contains(stop);
        showHint = Favorites.load().size() == 0;
        timer = new Timer.Timer();
    }

    function onShow() as Void {
        visible = true;
        load();
        timer.start(method(:load), REFRESH_MS, true);
    }

    function onHide() as Void {
        visible = false;
        timer.stop();
        Communications.cancelAllRequests();
        loading = false;
    }

    function load() as Void {
        WatchUi.requestUpdate(); // keeps the minutes correct even when offline
        if (loading) {
            return;
        }
        loading = true;
        if (stop[0] == null || Transitous.isActive()) {
            firstPart = null;
            requestBackup(null);
        } else {
            Bvg.request("/stops/" + stop[0] + "/departures", {
                "duration" => "60",
                "results" => results.toString(),
                "remarks" => "false"
            }, method(:onDepartures));
        }
    }

    private function requestBackup(cursor) {
        var params = {
            "center" => stop[3].format("%.5f") + "," + stop[4].format("%.5f"),
            "radius" => "100",
            "exactRadius" => "true",
            "n" => backupResults.toString()
        };
        if (cursor != null) {
            params.put("pageCursor", cursor);
        }
        loading = true;
        Transitous.request("/v5/stoptimes", params, method(:onBackupDepartures));
    }

    function onDepartures(code, data) {
        if (Bvg.isObsolete(visible, code)) {
            return;
        }
        loading = false;
        if (code == 200 && data instanceof Lang.Dictionary && data["departures"] != null) {
            show(Bvg.parseDepartures(data["departures"]), false);
        } else if (Bvg.isTooLarge(code) && results > 1) {
            results = results / 2;
            load();
        } else if (Bvg.isServiceError(code)) {
            Transitous.activate();
            load();
        } else {
            fail(code);
        }
    }

    function onBackupDepartures(code, data) {
        if (Bvg.isObsolete(visible, code)) {
            return;
        }
        loading = false;
        if (code == 200 && data instanceof Lang.Dictionary && data["stopTimes"] != null) {
            var list = data["stopTimes"];
            if (firstPart != null) {
                firstPart.addAll(list);
                show(Transitous.parseDepartures(firstPart, stop[0]), true);
            } else {
                // One answer holds only a few departures, so load the next part too
                firstPart = list;
                if (departures == null || data["nextPageCursor"] == null) {
                    show(Transitous.parseDepartures(list, stop[0]), true);
                }
                if (data["nextPageCursor"] != null) {
                    requestBackup(data["nextPageCursor"]);
                }
            }
        } else if (firstPart != null) {
            show(Transitous.parseDepartures(firstPart, stop[0]), true);
        } else if (Bvg.isTooLarge(code) && backupResults > 1) {
            backupResults = backupResults / 2;
            load();
        } else {
            Transitous.deactivate(); // the next reload starts with BVG again
            fail(code);
        }
    }

    private function show(departures, fromBackup) {
        self.departures = departures;
        self.fromBackup = fromBackup;
        error = null;
        WatchUi.requestUpdate();
    }

    private function fail(code) {
        error = Bvg.errorText(code);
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
    private function upcoming(now) {
        var result = [];
        if (departures != null) {
            for (var i = 0; i < departures.size(); i++) {
                var time = departures[i][2];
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

    private function drawRow(dc, y, departure, now) {
        var font = Graphics.FONT_XTINY;
        var left = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        var right = Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER;
        var half = halfWidth(dc, y);
        var x1 = dc.getWidth() / 2 - half;
        var x2 = dc.getWidth() / 2 + half;

        var time = "X"; // cancelled
        if (departure[2] != null) {
            var minutes = (departure[2] - now) / 60;
            time = minutes <= 0 ? "now" : minutes + "'";
        }

        dc.setColor(Graphics.COLOR_BLUE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x1, y, font, departure[0], left);
        dc.setColor(departure[2] == null ? Graphics.COLOR_RED : Graphics.COLOR_GREEN,
            Graphics.COLOR_TRANSPARENT);
        dc.drawText(x2, y, font, time, right);

        var textX = x1 + dc.getTextWidthInPixels(departure[0], font) + 8;
        var room = x2 - dc.getTextWidthInPixels(time, font) - 8 - textX;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(textX, y, font, fit(dc, departure[1], room), left);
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
