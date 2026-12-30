import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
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
    private var favorite as Stop?;
    private var showHint as Boolean;
    private var isWaiting as Boolean = false;
    private var isLoading as Boolean = false;
    private var loader as DeparturesLoader;
    private var timer as Timer.Timer;

    function initialize(stop as Stop) {
        View.initialize();
        self.stop = stop;
        stopName = Format.shortName(stop.name);
        favorite = Favorites.find(stop);
        showHint = Favorites.load().size() == 0;
        loader = new DeparturesLoader(new HttpClient(), stop);
        timer = new Timer.Timer();
    }

    function open() as Void {
        isWaiting = true;
        WatchUi.pushView(new WatchUi.ProgressBar(Format.text(Rez.Strings.Loading), null),
            new LoadingDelegate(method(:cancel)), WatchUi.SLIDE_LEFT);
        startLoading();
    }

    function cancel() as Void {
        isWaiting = false;
        isLoading = false;
        loader.cancel();
    }

    private function startLoading() as Void {
        isLoading = true;
        loader.start(method(:show), method(:fail));
    }

    private function closeProgress() as Void {
        if (isWaiting) {
            isWaiting = false;
            WatchUi.switchToView(self, new DeparturesDelegate(self), WatchUi.SLIDE_IMMEDIATE);
        }
    }

    function onShow() as Void {
        if (!isLoading) {
            startLoading();
        }
        WatchUi.requestUpdate();
        timer.start(method(:load), REFRESH_MS, true);
    }

    function onHide() as Void {
        timer.stop();
        cancel();
    }

    function load() as Void {
        WatchUi.requestUpdate();
        loader.load();
    }

    function show(departures as Array<Departure>, fromBackup as Boolean) as Void {
        self.departures = departures;
        self.fromBackup = fromBackup;
        Board.remember(stop, departures, fromBackup);
        error = null;
        closeProgress();
        WatchUi.requestUpdate();
    }

    function fail(message as String) as Void {
        error = message;
        closeProgress();
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        var center = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        var cx = dc.getWidth() / 2;
        var height = dc.getHeight();

        var titleY = height * 13 / 100;
        dc.setColor(favorite != null ? Graphics.COLOR_YELLOW : Graphics.COLOR_WHITE,
            Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, titleY, Graphics.FONT_XTINY,
            Draw.fit(dc, stopName, Graphics.FONT_XTINY, 2 * halfWidth(dc, titleY)), center);

        var now = Time.now().value();
        var shown = directions(now);
        var pages = pageCount(shown);
        if (page >= pages) {
            page = pages - 1;
        }
        for (var i = 0; i < ROWS && page * ROWS + i < shown.size(); i++) {
            drawRow(dc, height * (31 + 19 * i) / 100, shown[page * ROWS + i], now);
        }

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        if (shown.size() == 0 && error == null) {
            dc.drawText(cx, height / 2, Graphics.FONT_SMALL,
                Format.text(Rez.Strings.NoDepartures), center);
        }
        if (error != null) {
            dc.setColor(Graphics.COLOR_ORANGE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, shown.size() == 0 ? height / 2 : height * 87 / 100,
                Graphics.FONT_XTINY, error, center);
        } else {
            var footer = null as String?;
            if (showHint && page == 0) {
                footer = Format.text(Input.hasUpButton() ? Rez.Strings.SaveHint : Rez.Strings.SaveHintTouch);
            }
            if (shown.size() == 0 && Filter.isActive()) {
                footer = Format.text(Rez.Strings.FilterOn);
            }
            if (footer != null) {
                dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
                dc.drawText(cx, height * 87 / 100, Graphics.FONT_XTINY, footer, center);
            } else if (pages > 1) {
                PageDots.draw(dc, height * 87 / 100, page, pages);
            }
        }
    }

    function toggleFavorite() as Void {
        var saved = favorite;
        var loaded = departures;
        if (saved != null) {
            toggle(saved);
        } else if (loaded != null && Platforms.known(loaded).size() > 1) {
            WatchUi.pushView(PlatformMenu.create(loaded), new PlatformMenuDelegate(self), WatchUi.SLIDE_LEFT);
        } else {
            save(null, null);
        }
    }

    function save(platform as String?, note as String?) as Void {
        page = 0;
        toggle(stop.at(platform, note));
    }

    private function toggle(stop as Stop) as Void {
        var saved = Favorites.toggle(stop);
        favorite = Favorites.find(stop);
        showHint = false;
        var loaded = departures;
        if (loaded != null) {
            Board.remember(stop, loaded, fromBackup);
        }
        Toast.show(saved ? Rez.Strings.Saved : Rez.Strings.Removed);
        WatchUi.requestUpdate();
    }

    function turnPage(step as Number) as Void {
        var newPage = page + step;
        if (newPage >= 0 && newPage < pageCount(directions(Time.now().value()))) {
            page = newPage;
            WatchUi.requestUpdate();
        }
    }

    private function directions(now as Number) as Array<Direction> {
        var loaded = departures;
        var saved = favorite;
        return loaded == null ? [] as Array<Direction>
            : Directions.list(loaded, saved != null ? saved.platform : null, now);
    }

    private function pageCount(shown as Array<Direction>) as Number {
        return shown.size() == 0 ? 1 : (shown.size() + ROWS - 1) / ROWS;
    }

    private function drawRow(dc as Dc, y as Number, direction as Direction, now as Number) as Void {
        var font = Graphics.FONT_TINY;
        var left = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        var right = Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER;
        var half = halfWidth(dc, y);
        var gap = dc.getWidth() / 32;
        var x1 = dc.getWidth() / 2 - half;
        var x2 = dc.getWidth() / 2 + half;

        var badgeWidth = LineBadge.draw(dc, x1, y, direction.line, direction.transport, font);
        var times = direction.times;
        if (times.size() > 1) {
            var second = Draw.minutes(times[1], now);
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x2, y, font, second, right);
            x2 -= dc.getTextWidthInPixels(second, font) + gap;
        }
        var first = times.size() > 0 ? Draw.minutes(times[0], now) : "X";
        dc.setColor(times.size() > 0 ? Graphics.COLOR_GREEN : Graphics.COLOR_RED, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x2, y, font, first, right);

        var textX = x1 + badgeWidth + gap;
        var room = x2 - dc.getTextWidthInPixels(first, font) - gap - textX;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(textX, y, font, Draw.fit(dc, direction.name, font, room), left);
    }

    private function halfWidth(dc as Dc, y as Number) as Number {
        var r = dc.getWidth() / 2;
        if (System.getDeviceSettings().screenShape == System.SCREEN_SHAPE_RECTANGLE) {
            return r - r / 16;
        }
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
