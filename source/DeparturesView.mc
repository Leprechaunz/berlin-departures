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

    private var _stop; // [id, name, note, lat, lon], id may be null
    private var _stopName;
    private var _departures = null; // array of [line, direction, Unix time or null if cancelled]
    private var _error = null;
    // Answers of 15 KB were rejected in the simulator, these sizes stay near 10 KB
    private var _results = 8;
    private var _backupResults = 4;
    private var _firstPart = null; // first of two backup answers
    private var _fromBackup = false;
    private var _page = 0;
    private var _favorite;
    private var _showHint; // explain how to save, until the first favorite exists
    private var _loading = false;
    private var _visible = false;
    private var _timer;

    function initialize(stop) {
        View.initialize();
        _stop = stop;
        _stopName = Bvg.shortName(stop[1]);
        _favorite = Favorites.contains(stop);
        _showHint = Favorites.load().size() == 0;
        _timer = new Timer.Timer();
    }

    function onShow() as Void {
        _visible = true;
        load();
        _timer.start(method(:load), REFRESH_MS, true);
    }

    function onHide() as Void {
        _visible = false;
        _timer.stop();
        Communications.cancelAllRequests();
        _loading = false;
    }

    function load() as Void {
        WatchUi.requestUpdate(); // keeps the minutes correct even when offline
        if (_loading) {
            return;
        }
        _loading = true;
        if (_stop[0] == null || Transitous.isActive()) {
            _firstPart = null;
            requestBackup(null);
        } else {
            Bvg.request("/stops/" + _stop[0] + "/departures", {
                "duration" => "60",
                "results" => _results.toString(),
                "remarks" => "false"
            }, method(:onDepartures));
        }
    }

    private function requestBackup(cursor) {
        var params = {
            "center" => _stop[3].format("%.5f") + "," + _stop[4].format("%.5f"),
            "radius" => "100",
            "exactRadius" => "true",
            "n" => _backupResults.toString()
        };
        if (cursor != null) {
            params.put("pageCursor", cursor);
        }
        _loading = true;
        Transitous.request("/v5/stoptimes", params, method(:onBackupDepartures));
    }

    function onDepartures(code, data) {
        if (Bvg.isObsolete(_visible, code)) {
            return;
        }
        _loading = false;
        if (code == 200 && data instanceof Lang.Dictionary && data["departures"] != null) {
            show(Bvg.parseDepartures(data["departures"]), false);
        } else if (Bvg.isTooLarge(code) && _results > 1) {
            _results = _results / 2;
            load();
        } else if (Bvg.isServiceError(code)) {
            Transitous.activate();
            load();
        } else {
            fail(code);
        }
    }

    function onBackupDepartures(code, data) {
        if (Bvg.isObsolete(_visible, code)) {
            return;
        }
        _loading = false;
        if (code == 200 && data instanceof Lang.Dictionary && data["stopTimes"] != null) {
            var list = data["stopTimes"];
            if (_firstPart != null) {
                _firstPart.addAll(list);
                show(Transitous.parseDepartures(_firstPart, _stop[0]), true);
            } else {
                // One answer holds only a few departures, so load the next part too
                _firstPart = list;
                if (_departures == null || data["nextPageCursor"] == null) {
                    show(Transitous.parseDepartures(list, _stop[0]), true);
                }
                if (data["nextPageCursor"] != null) {
                    requestBackup(data["nextPageCursor"]);
                }
            }
        } else if (_firstPart != null) {
            show(Transitous.parseDepartures(_firstPart, _stop[0]), true);
        } else if (Bvg.isTooLarge(code) && _backupResults > 1) {
            _backupResults = _backupResults / 2;
            load();
        } else {
            Transitous.deactivate(); // the next reload starts with BVG again
            fail(code);
        }
    }

    private function show(departures, fromBackup) {
        _departures = departures;
        _fromBackup = fromBackup;
        _error = null;
        WatchUi.requestUpdate();
    }

    private function fail(code) {
        _error = Bvg.errorText(code);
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
        dc.setColor(_favorite ? Graphics.COLOR_YELLOW : Graphics.COLOR_WHITE,
            Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, titleY, Graphics.FONT_XTINY,
            fit(dc, _stopName, 2 * halfWidth(dc, titleY)), center);

        var now = Time.now().value();
        var visible = upcoming(now);
        var pages = pageCount(visible);
        if (_page >= pages) {
            _page = pages - 1; // the list got shorter after a reload
        }
        var first = _page * ROWS;
        for (var i = first; i < visible.size() && i < first + ROWS; i++) {
            drawRow(dc, height * (27 + 13 * (i - first)) / 100, visible[i], now);
        }

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        if (visible.size() == 0 && _error == null) {
            dc.drawText(cx, height / 2, Graphics.FONT_SMALL,
                _departures == null ? "Loading..." : "No departures", center);
        }
        if (_error != null) {
            dc.setColor(Graphics.COLOR_ORANGE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, visible.size() == 0 ? height / 2 : height * 91 / 100,
                Graphics.FONT_XTINY, _error, center);
        } else {
            var footer = _fromBackup ? "Transitous" : "";
            if (pages > 1) {
                footer += " " + (_page + 1) + "/" + pages;
            }
            if (_showHint && !_fromBackup && _page == 0) {
                footer = "Hold UP: save";
            }
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, height * 91 / 100, Graphics.FONT_XTINY, footer, center);
        }
    }

    function toggleFavorite() {
        _favorite = Favorites.toggle(_stop);
        _showHint = false;
        if (WatchUi has :showToast) {
            WatchUi.showToast(_favorite ? "Saved" : "Removed", null);
        }
        WatchUi.requestUpdate();
    }

    // UP and DOWN buttons: step is -1 or 1
    function turnPage(step) {
        var page = _page + step;
        if (page >= 0 && page < pageCount(upcoming(Time.now().value()))) {
            _page = page;
            WatchUi.requestUpdate();
        }
    }

    // Loaded departures without those that have already left
    private function upcoming(now) {
        var result = [];
        if (_departures != null) {
            for (var i = 0; i < _departures.size(); i++) {
                var time = _departures[i][2];
                if (time == null || time > now - 60) { // times are rounded to minutes
                    result.add(_departures[i]);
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
    private var _view;

    function initialize(view) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    // START button: reload now
    function onSelect() as Boolean {
        _view.load();
        return true;
    }

    // Holding UP
    function onMenu() as Boolean {
        _view.toggleFavorite();
        return true;
    }

    // DOWN button
    function onNextPage() as Boolean {
        _view.turnPage(1);
        return true;
    }

    // UP button
    function onPreviousPage() as Boolean {
        _view.turnPage(-1);
        return true;
    }
}
