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
    private var platforms as Array<String> = [] as Array<String>;
    private var platform as String? = null;
    private var favorite as Stop?;
    private var showHint as Boolean;
    private var loader as DeparturesLoader;
    private var timer as Timer.Timer;

    function initialize(stop as Stop) {
        View.initialize();
        self.stop = stop;
        stopName = Format.shortName(stop.name);
        var saved = Favorites.find(stop);
        favorite = saved;
        if (saved != null && saved.platform != null) {
            platform = saved.platform;
            platforms = [saved.platform as String];
        }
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
        platforms = Platforms.merge(platforms, departures);
        if (platform == null && platforms.size() > 0) {
            platform = platforms[0];
        }
        Board.remember(stop, departures, fromBackup);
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
        dc.setColor(isSaved() ? Graphics.COLOR_YELLOW : Graphics.COLOR_WHITE,
            Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, titleY, Graphics.FONT_XTINY,
            Draw.fit(dc, stopName, Graphics.FONT_XTINY, 2 * halfWidth(dc, titleY)), center);

        var now = Time.now().value();
        var shown = upcoming(now);
        for (var i = 0; i < shown.size() && i < ROWS; i++) {
            drawRow(dc, height * (31 + 19 * i) / 100, shown[i], now);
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
            var page = pageIndex();
            var current = platform;
            var footer = fromBackup ? "Transitous" : (current == null ? "" : Platforms.label(current));
            if (platforms.size() > 1) {
                footer += "  " + (page + 1) + "/" + platforms.size();
            }
            if (showHint && !fromBackup && page == 0) {
                footer = Format.text(Input.hasUpButton() ? Rez.Strings.SaveHint : Rez.Strings.SaveHintTouch);
            }
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, height * 87 / 100, Graphics.FONT_XTINY, footer, center);
        }
    }

    function toggleFavorite() as Void {
        var known = platform == null || platform.length() == 0 ? null : platform;
        var saved = Favorites.toggle(stop.at(known, known != null ? direction(known) : null));
        favorite = Favorites.find(stop);
        showHint = false;
        var loaded = departures;
        if (loaded != null) {
            Board.remember(stop, loaded, fromBackup);
        }
        Toast.show(saved ? Rez.Strings.Saved : Rez.Strings.Removed);
        WatchUi.requestUpdate();
    }

    // True if holding the button on this page removes the stop
    private function isSaved() as Boolean {
        var saved = favorite;
        if (saved == null) {
            return false;
        }
        var savedPlatform = saved.platform;
        return savedPlatform == null || savedPlatform.equals(platform);
    }

    // "U2 Pankow", because "Track 2" alone says little in the list of favorites
    private function direction(platform as String) as String {
        var loaded = departures;
        var list = loaded != null ? Platforms.on(platform, loaded) : [] as Array<Departure>;
        return list.size() > 0 ? list[0].line + " " + list[0].direction : Platforms.label(platform);
    }

    function turnPage(step as Number) as Void {
        var newPage = pageIndex() + step;
        if (newPage >= 0 && newPage < platforms.size()) {
            platform = platforms[newPage];
            WatchUi.requestUpdate();
        }
    }

    private function upcoming(now as Number) as Array<Departure> {
        var loaded = departures;
        var current = platform;
        return loaded == null || current == null
            ? [] as Array<Departure> : Draw.upcoming(Platforms.chosen(current, loaded, fromBackup), now);
    }

    // Pages move when a new platform appears, so the platform is remembered, not the number
    private function pageIndex() as Number {
        var current = platform;
        var index = current == null ? 0 : platforms.indexOf(current);
        return index < 0 ? 0 : index;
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
            time = Draw.minutes(leavesAt, now);
        }

        var badgeWidth = LineBadge.draw(dc, x1, y, departure.line, departure.transport, font);
        dc.setColor(leavesAt == null ? Graphics.COLOR_RED : Graphics.COLOR_GREEN,
            Graphics.COLOR_TRANSPARENT);
        dc.drawText(x2, y, font, time, right);

        var gap = dc.getWidth() / 32;
        var textX = x1 + badgeWidth + gap;
        var room = x2 - dc.getTextWidthInPixels(time, font) - gap - textX;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(textX, y, font, Draw.fit(dc, departure.direction, font, room), left);
    }

    private function halfWidth(dc as Dc, y as Number) as Number {
        var r = dc.getWidth() / 2;
        var edge = (y > r ? y - r : r - y) + r / 13;
        return Math.sqrt(r * r - edge * edge).toNumber() - r / 32;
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
