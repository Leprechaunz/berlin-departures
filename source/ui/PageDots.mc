import Toybox.Graphics;
import Toybox.Lang;

module PageDots {
    function draw(dc as Dc, y as Number, page as Number, pages as Number) as Void {
        var width = dc.getWidth();
        var gap = distance(width, pages);
        var radius = width / 100;
        var x = (width - gap * (pages - 1)) / 2;
        for (var i = 0; i < pages; i++) {
            var isCurrent = i == page;
            dc.setColor(isCurrent ? Graphics.COLOR_WHITE : Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x + gap * i, y, isCurrent ? radius * 2 : radius);
        }
    }

    // Many dots move closer together, the round screen is narrow at the bottom
    function distance(width as Number, pages as Number) as Number {
        var usual = width * 6 / 100;
        var available = width * 55 / 100 / pages;
        return available < usual ? available : usual;
    }
}
