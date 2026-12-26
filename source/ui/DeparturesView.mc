import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Time;
import Toybox.Timer;
import Toybox.WatchUi;

class DeparturesView extends WatchUi.View {
    private const ROWS = 3;
    private const REFRESH_MS = 30000;

    private var stop as Stop;
    private var stopName as String;
    private var departures as Array<Departure>? = null;
    private var fromBackup as Boolean = false;
    private var error as String? = null;
    private var page as Number = 0;
    private var favorite as Boolean;
    private var showHint as Boolean;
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
        WatchUi.requestUpdate();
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
        dc.setColor(favorite ? Graphics.COLOR_YELLOW : Graphics.COLOR_WHITE,
            Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, titleY, Graphics.FONT_XTINY,
            fit(dc, stopName, Graphics.FONT_XTINY, 2 * halfWidth(dc, titleY)), center);

        var now = Time.now().value();
        var shown = upcoming(now);
        var pages = pageCount(shown);
        if (page >= pages) {
            page = pages - 1;
        }
        var first = page * ROWS;
        for (var i = first; i < shown.size() && i < first + ROWS; i++) {
            drawRow(dc, height * (31 + 19 * (i - first)) / 100, shown[i], now);
        }

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        if (shown.size() == 0 && error == null) {
            dc.drawText(cx, height / 2, Graphics.FONT_SMALL,
                Format.text(departures == null ? Rez.Strings.Loading : Rez.Strings.NoDepartures), center);
        }
        if (error != null) {
            dc.setColor(Graphics.COLOR_ORANGE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, shown.size() == 0 ? height / 2 : height * 87 / 100,
                Graphics.FONT_XTINY, error, center);
        } else {
            var footer = fromBackup ? "Transitous" : "";
            if (pages > 1) {
                footer += " " + (page + 1) + "/" + pages;
            }
            if (showHint && !fromBackup && page == 0) {
                footer = Format.text(Input.hasUpButton() ? Rez.Strings.SaveHint : Rez.Strings.SaveHintTouch);
            }
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, height * 87 / 100, Graphics.FONT_XTINY, footer, center);
        }
    }

    function toggleFavorite() as Void {
        favorite = Favorites.toggle(stop);
        showHint = false;
        Toast.show(favorite ? Rez.Strings.Saved : Rez.Strings.Removed);
        WatchUi.requestUpdate();
    }

    function turnPage(step as Number) as Void {
        var newPage = page + step;
        if (newPage >= 0 && newPage < pageCount(upcoming(Time.now().value()))) {
            page = newPage;
            WatchUi.requestUpdate();
        }
    }

    private function upcoming(now as Number) as Array<Departure> {
        var result = [] as Array<Departure>;
        var loaded = departures;
        if (loaded != null) {
            for (var i = 0; i < loaded.size(); i++) {
                var time = loaded[i].time;
                if (time == null || time > now - 60) { // times are rounded to minutes
                    result.add(loaded[i]);
                }
            }
        }
        return result;
    }

    private function pageCount(list as Array<Departure>) as Number {
        return list.size() == 0 ? 1 : (list.size() + ROWS - 1) / ROWS;
    }

    private function drawRow(dc as Dc, y as Number, departure as Departure, now as Number) as Void {
        var font = Graphics.FONT_TINY;
        var left = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        var right = Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER;
        var half = halfWidth(dc, y);
        var x1 = dc.getWidth() / 2 - half;
        var x2 = dc.getWidth() / 2 + half;

        var time = "X";
        var leavesAt = departure.time;
        if (leavesAt != null) {
            var minutes = (leavesAt - now) / 60;
            time = minutes <= 0 ? Format.text(Rez.Strings.Now) : minutes + "'";
        }

        dc.setColor(lineColor(departure.transport), Graphics.COLOR_TRANSPARENT);
        dc.drawText(x1, y, font, departure.line, left);
        dc.setColor(leavesAt == null ? Graphics.COLOR_RED : Graphics.COLOR_GREEN,
            Graphics.COLOR_TRANSPARENT);
        dc.drawText(x2, y, font, time, right);

        var gap = dc.getWidth() / 32;
        var textX = x1 + dc.getTextWidthInPixels(departure.line, font) + gap;
        var room = x2 - dc.getTextWidthInPixels(time, font) - gap - textX;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(textX, y, font, fit(dc, departure.direction, font, room), left);
    }

    private function lineColor(transport as Transport) as Number {
        switch (transport) {
            case TRANSPORT_BUS:
                return 0xAA55FF;
            case TRANSPORT_TRAM:
                return Graphics.COLOR_RED;
            default:
                return Graphics.COLOR_BLUE;
        }
    }

    private function halfWidth(dc as Dc, y as Number) as Number {
        var r = dc.getWidth() / 2;
        var edge = (y > r ? y - r : r - y) + r / 13;
        return Math.sqrt(r * r - edge * edge).toNumber() - r / 32;
    }

    private function fit(dc as Dc, text as String, font as FontDefinition, width as Number) as String {
        if (dc.getTextWidthInPixels(text, font) <= width) {
            return text;
        }
        while (text.length() > 1
            && dc.getTextWidthInPixels(text + "..", font) > width) {
            text = Format.slice(text, 0, text.length() - 1);
        }
        return text + "..";
    }
}

class DeparturesDelegate extends WatchUi.BehaviorDelegate {
    private var view as DeparturesView;

    function initialize(view as DeparturesView) {
        BehaviorDelegate.initialize();
        self.view = view;
    }

    function onSelect() as Boolean {
        view.load();
        return true;
    }

    function onMenu() as Boolean {
        view.toggleFavorite();
        return true;
    }

    function onHold(event as ClickEvent) as Boolean {
        view.toggleFavorite();
        return true;
    }

    function onNextPage() as Boolean {
        view.turnPage(1);
        return true;
    }

    function onPreviousPage() as Boolean {
        view.turnPage(-1);
        return true;
    }
}
